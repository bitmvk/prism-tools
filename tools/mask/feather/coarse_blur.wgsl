#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, coarse: texture_2d<f32>) -> f32 {
    if (!blurs_coarsely(p)) { return 0.0; }
    return coarse_gaussian(coarse, coarse_grid(plain_step(p)), ctx.px, vec2i(vec2u(STEP_X, STEP_Y)), p).r;
}
