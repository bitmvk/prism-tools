#include "shared/covered_light.wgsl"
#include "shrinking.wgsl"

fn run(ctx: PassCtx, p: Params, coverage: texture_2d<f32>) -> vec4f {
    if (times_smaller_for(p.radius) != 1) { return vec4f(0.0); }
    return covered_light(core_input, coverage, ctx.px);
}
