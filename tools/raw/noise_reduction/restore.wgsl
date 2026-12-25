#include "shrink.wgsl"

fn run(ctx: PassCtx, p: Params, smooth_1: texture_2d<f32>, smooth_2: texture_2d<f32>) -> f32 {
    let light = textureLoad(core_input, ctx.px, 0).r;
    let plane = color_plane_of(ctx.px);
    let s = stabiliser_of_color(plane.color);
    let fine = removed_from_band(1, ctx.px, p, plane, s, core_input, smooth_1);
    let coarse = removed_from_band(2, ctx.px, p, plane, s, smooth_1, smooth_2);
    let removed_light = fine.light + coarse.light;
    let removed_variance = fine.variance + coarse.variance;
    if (removed_light == 0.0 && removed_variance == 0.0) { return light; }
    let clean = stabilised(s, light) - removed_light;
    let local_mean = textureLoad(smooth_2, ctx.px, 0).r;
    return destabilised(s, clean) + light_lost_by_averaging_roots(s, removed_variance, local_mean);
}
