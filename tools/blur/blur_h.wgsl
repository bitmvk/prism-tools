#include "gaussian.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f {
    if (!blurs_at_full_size(p)) { return vec4f(0.0); }
    return vec4f(gaussian_1d(core_input, ctx.px, vec2i(1, 0), sigma_of(p)), 1.0);
}
