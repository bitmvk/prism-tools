#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, feathered_h: texture_2d<f32>) -> f32 {
    return feathered_along(feathered_h, ctx.px, vec2i(0, 1), p);
}
