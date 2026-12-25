#include "shared/covered_light.wgsl"
#include "shared/gaussian.wgsl"
#include "shrinking.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    let times = times_smaller(ctx.size);
    if (times != times_smaller_for(p.radius)) { return vec4f(0.0); }
    return gaussian_along(light, ctx.px, vec2i(vec2u(STEP_X, STEP_Y)), sigma_left_once_smaller(p.radius, times));
}
