#include "shared/edge_aware_base.wgsl"

fn run(ctx: PassCtx, p: Params, lines: texture_2d<f32>) -> vec4f {
    return base_window_mean(lines, ctx.px, vec2i(vec2u(STEP_X, STEP_Y)));
}
