#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, refined: texture_2d<f32>) -> f32 {
    return shifted_along(refined, ctx.px, vec2i(1, 0), p);
}
