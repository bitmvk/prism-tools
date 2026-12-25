#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, mask: texture_2d<f32>) -> f32 {
    if (!blurs_at_full_size(p)) { return 0.0; }
    return full_size_gaussian(mask, ctx.px, vec2i(1, 0), p);
}
