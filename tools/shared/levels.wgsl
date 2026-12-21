#include "core/srgb.wgsl"
#include "shared/light.wgsl"

const LEVELS_NARROWEST_RANGE = 0.01;

fn apply_levels(px: vec4f, black_point: f32, white_point: f32) -> vec4f {
    if (black_point == 0.0 && white_point == 100.0) { return px; }
    let light = light_dominated_by_the_brightest_channel(px.rgb);
    if (light <= 0.0) { return px; }
    let black = black_point / 100.0;
    let white = max(white_point / 100.0, black + LEVELS_NARROWEST_RANGE);
    let remapped = max((core_encode_srgb_f32(light) - black) / (white - black), 0.0);
    return vec4f(px.rgb * (core_decode_srgb_f32(remapped) / light), px.a);
}
