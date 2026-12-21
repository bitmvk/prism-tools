#include "shrink.wgsl"

const LEVEL: i32 = 1;

fn run(
    ctx: PassCtx, p: Params, finer: texture_2d<f32>, smoother: texture_2d<f32>, energy: texture_2d<f32>,
    pixel_noise: texture_2d<f32>
) -> vec4f {
    return with_noise_of_level(vec4f(0.0), LEVEL, ctx.px, p, finer, smoother, energy, pixel_noise);
}
