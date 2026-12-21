#include "shared/edge_aware_base.wgsl"

const ZONE_FLAT_VARIANCE = 0.25;

fn run(ctx: PassCtx, p: Params, moments: texture_2d<f32>) -> vec4f {
    return base_line_through_window(base_window_mean(moments, ctx.px, vec2i(0, 1)).xy, ZONE_FLAT_VARIANCE);
}
