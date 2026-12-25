#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, moments: texture_2d<f32>) -> vec4f {
    return coarse_gaussian(moments, coarse_grid(guided_step(p)), ctx.px, vec2i(1, 0), p);
}
