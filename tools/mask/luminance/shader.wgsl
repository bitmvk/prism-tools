#include "core/srgb.wgsl"

const DIFFUSE_WHITE = 1.0;
const INDEX_AT_DIFFUSE_WHITE = 1.0;
const SRGB_SLOPE_PER_STOP_AT_WHITE = 0.304696;
const STOPS_ABOVE_WHITE_ON_THE_SLIDER = 4.0;
const SLIDER_TOP = INDEX_AT_DIFFUSE_WHITE + SRGB_SLOPE_PER_STOP_AT_WHITE * STOPS_ABOVE_WHITE_ON_THE_SLIDER;

fn luminance_index(y: f32) -> f32 {
    let light = max(y, 0.0);
    if (light <= DIFFUSE_WHITE) { return core_encode_srgb_f32(light); }
    return min(INDEX_AT_DIFFUSE_WHITE + SRGB_SLOPE_PER_STOP_AT_WHITE * log2(light), SLIDER_TOP);
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> f32 {
    return core_smoothstep_range(luminance_index(core_luminance(px.rgb)), p.range);
}
