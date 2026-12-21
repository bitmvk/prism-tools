#include "shared/edge_aware_base.wgsl"

const CLARITY_FLAT_VARIANCE = 0.15;

fn run(ctx: PassCtx, p: Params, moments: texture_2d<f32>) -> vec4f {
    return base_line_through_window(base_window_mean(moments, ctx.px, vec2i(0, 1)).xy, CLARITY_FLAT_VARIANCE);
}
