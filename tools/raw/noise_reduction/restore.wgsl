#include "shrink.wgsl"

fn run(ctx: PassCtx, p: Params, smooth_1: texture_2d<f32>, smooth_2: texture_2d<f32>) -> f32 {
    let light = textureLoad(core_input, ctx.px, 0).r;
    let fine = removed_from_fine_band(ctx.px, p, smooth_1);
    let coarse = removed_from_coarse_band(ctx.px, p, smooth_1, smooth_2);
    let removed_light = fine.light + coarse.light;
    let removed_variance = fine.variance + coarse.variance;
    if (removed_light == 0.0 && removed_variance == 0.0) { return light; }
    let s = stabiliser_of_site(ctx.px);
    let clean = stabilised(s, light) - removed_light;
    let local_mean = textureLoad(smooth_2, ctx.px, 0).r;
    return destabilised(s, clean) + light_lost_by_averaging_roots(s, removed_variance, local_mean);
}
