#include "common.wgsl"

fn blurred(px: vec2i, p: Params, blurred_h: texture_2d<f32>, coarse: texture_2d<f32>) -> f32 {
    if (blurs_at_full_size(p)) { return full_size_gaussian(blurred_h, px, vec2i(0, 1), p); }
    return upsampled(coarse, coarse_grid(plain_step(p)), px).r;
}

fn run(ctx: PassCtx, p: Params, blurred_h: texture_2d<f32>, coarse: texture_2d<f32>) -> f32 {
    if (edge_aware(p)) { return 0.0; }
    return clamp(blurred(ctx.px, p, blurred_h, coarse), 0.0, 1.0);
}
