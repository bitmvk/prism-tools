#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, coarse: texture_2d<f32>) -> vec4f {
    return coarse_gaussian(coarse, coarse_grid(guided_step(p)), ctx.px, vec2i(vec2u(STEP_X, STEP_Y)), p);
}
