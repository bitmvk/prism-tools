#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, shifted_h: texture_2d<f32>) -> f32 {
    return shifted_along(shifted_h, ctx.px, vec2i(0, 1), p);
}
