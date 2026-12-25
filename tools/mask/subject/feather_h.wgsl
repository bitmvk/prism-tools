#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, shifted: texture_2d<f32>) -> f32 {
    return feathered_along(shifted, ctx.px, vec2i(1, 0), p);
}
