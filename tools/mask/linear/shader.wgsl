#include "core/falloff.wgsl"

const NARROWEST_RAMP_RENDER_PX = 1.0;
const DIRECTION_OF_A_COLLAPSED_GRADIENT = vec2f(0.0, 1.0);

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> f32 {
    let along = p.end - p.start;
    let len = length(along);
    let dir = select(DIRECTION_OF_A_COLLAPSED_GRADIENT, along / len, len > 0.0);
    let ramp = max(len, NARROWEST_RAMP_RENDER_PX / core_px_per_pt());
    let t = dot(ctx.pos - 0.5 * (p.start + p.end), dir) / ramp + 0.5;
    return core_fade_out(t);
}
