#include "gaussian.wgsl"

fn run(ctx: PassCtx, p: Params, small: texture_2d<f32>) -> vec4f {
    if (blurs_at_full_size(p)) { return vec4f(0.0); }
    return vec4f(gaussian_1d(small, ctx.px, vec2i(1, 0), small_sigma_of(p)), 1.0);
}
