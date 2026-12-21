#include "shrink.wgsl"

const LEVEL: i32 = 3;

fn run(ctx: PassCtx, p: Params, finer: texture_2d<f32>, smoother: texture_2d<f32>, removed: texture_2d<f32>) -> vec4f {
    return with_noise_of_level(textureLoad(removed, ctx.px, 0), LEVEL, ctx.px, p, finer, smoother);
}
