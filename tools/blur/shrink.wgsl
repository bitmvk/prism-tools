#include "shared/covered_light.wgsl"

fn run(ctx: PassCtx, p: Params, coverage: texture_2d<f32>) -> vec4f {
    return shrunk_covered_light(core_input, coverage, ctx.px, times_smaller(ctx.size));
}
