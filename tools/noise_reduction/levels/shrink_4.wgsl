#include "shrink.wgsl"

const LEVEL: i32 = 4;

fn run(
    ctx: PassCtx, p: Params, finer: texture_2d<f32>, smoother: texture_2d<f32>, energy: texture_2d<f32>,
    pixel_noise: texture_2d<f32>, removed: texture_2d<f32>
) -> vec4f {
    let so_far = textureLoad(removed, ctx.px, 0);
    return with_noise_of_level(so_far, LEVEL, ctx.px, p, finer, smoother, energy, pixel_noise);
}
