#include "selection_guide.wgsl"
#include "band_response.wgsl"
#include "shared/gamut.wgsl"

const SHARE_OF_THE_PIXEL_ITSELF = 0.02;
const STOPS_OF_FULL_LUMINANCE = 2.0;
const HALF_GATED_CHROMATICITY_FOR_COLOUR = 0.03;
const HALF_GATED_CHROMATICITY_FOR_LUMINANCE = 0.06;
const STRONGEST_CHROMATICITY_OF_REAL_LIGHT = 1.0;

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

fn run(ctx: PassCtx, p: Params, guide_smooth: texture_2d<f32>) -> vec4f {
    let px = textureLoad(core_input, ctx.px, 0);
    let lab = core_to_oklab(px.rgb);
    let own = selection_of(lab);
    let selected = chromaticity_of_the_surface(guide_smooth, ctx.px, own);
    let strength = length(selected);
    if (strength == 0.0) { return px; }
    let response = band_response(p.bands, hue_degrees(selected));
    let exposure = exp2(STOPS_OF_FULL_LUMINANCE * response.luminance * neutral_gate(strength, HALF_GATED_CHROMATICITY_FOR_LUMINANCE));
    if (response.turn_degrees == 0.0 && response.saturation == 0.0) { return vec4f(px.rgb * exposure, px.a); }
    let colour_gate = neutral_gate(strength, HALF_GATED_CHROMATICITY_FOR_COLOUR) * share_of_light_over_noise(own);
    let saturation_gain = max(1.0 + response.saturation * select(1.0, colour_gate, response.saturation > 0.0), 0.0);
    let adjusted = vec3f(lab.x, turned(lab.yz, response.turn_degrees * colour_gate) * saturation_gain);
    let held = oklab_no_further_outside_the_gamut(adjusted, lab);
    return vec4f(core_from_oklab(held) * exposure, px.a);
}
