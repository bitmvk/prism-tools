#include "shared/covered_light.wgsl"
#include "sizes.wgsl"

fn run(ctx: PassCtx, p: Params, lit: texture_2d<f32>, coverage: texture_2d<f32>) -> vec4f {
    let times = times_smaller(ctx.size);
    if (times != times_smaller_for(p.radius)) { return vec4f(0.0); }
    return shrunk_covered_light(lit, coverage, ctx.px, times);
}
