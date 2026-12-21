#include "smooth.wgsl"

const STEP: vec2i = vec2i(8, 0);

fn run(ctx: PassCtx, p: Params, finer: texture_2d<f32>) -> vec4f {
    return smoothed_along(finer, ctx.px, STEP);
}
