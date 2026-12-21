#include "core/srgb.wgsl"

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    let luminance = core_luminance(px.rgb);
    let tone = core_encode_srgb_f32(clamp(luminance, 0.0, 1.0));
    let light_above_white = select(1.0, max(luminance, 1.0), p.extend_highlights != 0u);
    let mapped = core_gradient(p.ramp, tone) * light_above_white;
    return vec4f(mix(px.rgb, mapped, p.amount / 100.0), px.a);
}
