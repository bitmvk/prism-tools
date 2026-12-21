#include "planes.wgsl"

const LEVEL: i32 = 2;

fn run(ctx: PassCtx, p: Params, finer: texture_2d<f32>) -> f32 {
    return smoothed_along(finer, ctx.px, LEVEL, vec2i(1, 0));
}
