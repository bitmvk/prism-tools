#include "selection_guide.wgsl"
#include "band_response.wgsl"
#include "shared/gamut.wgsl"
#include "shared/share_selected.wgsl"

const SHARE_OF_THE_PIXEL_ITSELF = 0.02;
const STOPS_OF_FULL_LUMINANCE = 2.0;
const HALF_GATED_CHROMATICITY_FOR_COLOUR = 0.03;
const HALF_GATED_CHROMATICITY_FOR_LUMINANCE = 0.06;
const STRONGEST_CHROMATICITY_OF_REAL_LIGHT = 1.0;
const CHROMATICITY_PER_TOLERANCE_PERCENT = 0.0053131;

fn chromaticity_of_the_surface(guide: texture_2d<f32>, px: vec2i, own: Selection) -> vec2f {
    let at = (vec2f(px) + 0.5) / f32(GUIDE_PX_PER_TEXEL) - 0.5;
    let corner = vec2i(floor(at));
    let within = at - floor(at);
    var sum = own.chromaticity * SHARE_OF_THE_PIXEL_ITSELF;
    var weights = SHARE_OF_THE_PIXEL_ITSELF;
    for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
            let there = selection_in(core_load(guide, corner + vec2i(x, y)));
            let nearness = mix(1.0 - within, within, vec2f(f32(x), f32(y)));
            let weight = nearness.x * nearness.y * share_of_one_surface(own, there);
            sum += there.chromaticity * weight;
            weights += weight;
        }
    }
    return sum / weights;
}

fn neutral_gate(chromaticity: f32, half_gated: f32) -> f32 {
    let squared = chromaticity * chromaticity;
    return squared / (squared + half_gated * half_gated);
}

fn share_of_light_over_noise(own: Selection) -> f32 {
    return 1.0 - smoothstep(STRONGEST_CHROMATICITY_OF_REAL_LIGHT, STRONGEST_CHROMATICITY, length(own.chromaticity));
}

fn hue_degrees(chromaticity: vec2f) -> f32 {
    return fract(atan2(chromaticity.y, chromaticity.x) / (2.0 * PI)) * 360.0;
}

fn turned(ab: vec2f, turn_degrees: f32) -> vec2f {
    let angle = radians(turn_degrees);
    return vec2f(ab.x * cos(angle) - ab.y * sin(angle), ab.x * sin(angle) + ab.y * cos(angle));
}

fn response_of_the_bands(bands: CoreDataRef, selected: vec2f) -> BandResponse {
    if (length(selected) == 0.0) { return BandResponse(0.0, 0.0, 0.0); }
    return band_response(bands, hue_degrees(selected));
}

fn share_of_the_picked_color(p: Params, selected: vec2f) -> f32 {
    let picked = selection_of(core_to_oklab(p.picked.color)).chromaticity;
    return share_selected(distance(selected, picked), p.picked.tolerance * CHROMATICITY_PER_TOLERANCE_PERCENT, p.picked.feather);
}

fn saturation_gain(saturation: f32, colour_gate: f32) -> f32 {
    return max(1.0 + saturation * select(1.0, colour_gate, saturation > 0.0), 0.0);
}

fn run(ctx: PassCtx, p: Params, guide_smooth: texture_2d<f32>) -> vec4f {
    let px = textureLoad(core_input, ctx.px, 0);
    let lab = core_to_oklab(px.rgb);
    let own = selection_of(lab);
    let selected = chromaticity_of_the_surface(guide_smooth, ctx.px, own);
    let strength = length(selected);
    let bands = response_of_the_bands(p.bands, selected);
    let picked = share_of_the_picked_color(p, selected);
    let picked_saturation = picked * p.picked.sat / 100.0;
    let luminance = bands.luminance * neutral_gate(strength, HALF_GATED_CHROMATICITY_FOR_LUMINANCE) + picked * p.picked.lum / 100.0;
    let exposure = exp2(STOPS_OF_FULL_LUMINANCE * luminance);
    let turns_the_picked_color = picked > 0.0 && p.picked.hue != 0.0;
    if (bands.turn_degrees == 0.0 && bands.saturation == 0.0 && picked_saturation == 0.0 && !turns_the_picked_color) {
        return vec4f(px.rgb * exposure, px.a);
    }
    let colour_gate = neutral_gate(strength, HALF_GATED_CHROMATICITY_FOR_COLOUR) * share_of_light_over_noise(own);
    let by_the_bands = turned(lab.yz, bands.turn_degrees * colour_gate) * saturation_gain(bands.saturation, colour_gate);
    let by_the_picked_color = mix(by_the_bands, turned(by_the_bands, p.picked.hue), picked * colour_gate)
        * saturation_gain(picked_saturation, colour_gate);
    let held = oklab_no_further_outside_the_gamut(vec3f(lab.x, by_the_picked_color), lab);
    return vec4f(core_from_oklab(held) * exposure, px.a);
}
