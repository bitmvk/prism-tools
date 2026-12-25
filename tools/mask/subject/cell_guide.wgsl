#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, guide: texture_2d<f32>) -> vec4f {
    let step = vec2i(vec2u(STEP_X, STEP_Y));
    return box_mean_along(guide, ctx.px, step, dot(cell_px(), vec2f(step)));
}
