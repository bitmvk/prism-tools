#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, moments_h: texture_2d<f32>) -> vec4f {
    let mean = coarse_gaussian(moments_h, coarse_grid(guided_step(p)), ctx.px, vec2i(0, 1), p);
    let guide_variance = max(mean.z - mean.x * mean.x, 0.0);
    let together = mean.w - mean.x * mean.y;
    let slope = together / (guide_variance + GUIDED_EPS);
    return vec4f(slope, mean.y - slope * mean.x, 0.0, 1.0);
}
