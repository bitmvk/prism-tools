#include "shared/color_selection.wgsl"
#include "shared/picked_color.wgsl"
#include "shared/gamut.wgsl"
#include "band_response.wgsl"

const STOPS_OF_FULL_LUMINANCE = 2.0;
const HALF_GATED_CHROMATICITY_FOR_COLOUR = 0.03;
const HALF_GATED_CHROMATICITY_FOR_LUMINANCE = 0.06;
const STRONGEST_CHROMATICITY_OF_REAL_LIGHT = 1.0;
const COLOR_FIELD = 0u;
const TOLERANCE_FIELD = 3u;
const PICKED_HUE_FIELD = 4u;
const PICKED_SATURATION_FIELD = 5u;
const PICKED_LUMINANCE_FIELD = 6u;
const FURTHEST_TURN_OF_A_PICKED_COLOR_DEGREES = 45.0;

fn neutral_gate(chromaticity: f32, half_gated: f32) -> f32 {
    let squared = chromaticity * chromaticity;
    return squared / (squared + half_gated * half_gated);
}

fn share_of_light_over_noise(own: Selection) -> f32 {
    return 1.0 - smoothstep(STRONGEST_CHROMATICITY_OF_REAL_LIGHT, STRONGEST_CHROMATICITY, length(own.chromaticity));
}

fn turned(ab: vec2f, turn_degrees: f32) -> vec2f {
    let angle = radians(turn_degrees);
    return vec2f(ab.x * cos(angle) - ab.y * sin(angle), ab.x * sin(angle) + ab.y * cos(angle));
}

struct PickedResponse { turn_degrees: f32, saturation_gain: f32, luminance: f32 }

fn saturation_gain(saturation: f32, colour_gate: f32) -> f32 {
    return max(1.0 + saturation * select(1.0, colour_gate, saturation > 0.0), 0.0);
}

fn picked_response(picked: CoreDataRef, selected: vec2f, light_over_noise: f32) -> PickedResponse {
    var response = PickedResponse(0.0, 1.0, 0.0);
    for (var i = 0u; i < picked.count; i++) {
        let at = picked.offset + i * picked.stride;
        let color = vec3f(core_data_at(at + COLOR_FIELD), core_data_at(at + COLOR_FIELD + 1u), core_data_at(at + COLOR_FIELD + 2u));
        let share = share_of_the_picked_color(selected, color, core_data_at(at + TOLERANCE_FIELD)) / 100.0;
        response.turn_degrees += share * core_data_at(at + PICKED_HUE_FIELD) * FURTHEST_TURN_OF_A_PICKED_COLOR_DEGREES;
        response.saturation_gain *= saturation_gain(share * core_data_at(at + PICKED_SATURATION_FIELD), light_over_noise);
        response.luminance += share * core_data_at(at + PICKED_LUMINANCE_FIELD);
    }
    return response;
}

fn run(ctx: PassCtx, p: Params, guide_smooth: texture_2d<f32>) -> vec4f {
    let px = textureLoad(core_input, ctx.px, 0);
    let lab = core_to_oklab(px.rgb);
    let own = selection_of(lab);
    let selected = chromaticity_of_the_surface(guide_smooth, ctx.px, own);
    let strength = length(selected);
    if (strength == 0.0) { return px; }
    let light_over_noise = share_of_light_over_noise(own);
    let colour_gate = neutral_gate(strength, HALF_GATED_CHROMATICITY_FOR_COLOUR) * light_over_noise;
    let bands = band_response(p.bands, hue_degrees(selected));
    let picked = picked_response(p.picked, selected, light_over_noise);
    let luminance = bands.luminance * neutral_gate(strength, HALF_GATED_CHROMATICITY_FOR_LUMINANCE) + picked.luminance;
    let exposure = exp2(STOPS_OF_FULL_LUMINANCE * luminance);
    let turn_degrees = bands.turn_degrees * colour_gate + picked.turn_degrees * light_over_noise;
    let gain = saturation_gain(bands.saturation, colour_gate) * picked.saturation_gain;
    if (turn_degrees == 0.0 && gain == 1.0) { return vec4f(px.rgb * exposure, px.a); }
    let adjusted = vec3f(lab.x, turned(lab.yz, turn_degrees) * gain);
    let held = oklab_no_further_outside_the_gamut(adjusted, lab);
    return vec4f(core_from_oklab(held) * exposure, px.a);
}
