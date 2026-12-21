#include "shared/covered_light.wgsl"
#include "shrinking.wgsl"

fn run(ctx: PassCtx, p: Params, coverage: texture_2d<f32>) -> vec4f {
    let times = times_smaller(ctx.size);
    if (times != times_smaller_for(p.radius)) { return vec4f(0.0); }
    return shrunk_covered_light(core_input, coverage, ctx.px, times);
}
