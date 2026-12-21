#include "planes.wgsl"

const LEVEL: i32 = 2;

fn run(ctx: PassCtx, p: Params, smooth_1: texture_2d<f32>) -> f32 {
    return smoothed_plane(smooth_1, ctx.px, LEVEL);
}
