#include "gaussian.wgsl"

fn run(ctx: PassCtx, p: Params, small_h: texture_2d<f32>) -> vec4f {
    if (blurs_at_full_size(p)) { return vec4f(0.0); }
    return vec4f(gaussian_1d(small_h, ctx.px, vec2i(0, 1), small_sigma_of(p)), 1.0);
}
