#include "shared/covered_light.wgsl"

fn run(ctx: PassCtx, p: Params, lit: texture_2d<f32>, coverage: texture_2d<f32>) -> vec4f {
    return shrunk_covered_light(lit, coverage, ctx.px, times_smaller(ctx.size));
}
