#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, refined: texture_2d<f32>) -> f32 {
    return shifted_along(refined, ctx.px, vec2i(vec2u(STEP_X, STEP_Y)), p);
}
