#include "shared/covered_light.wgsl"
#include "shared/gaussian.wgsl"
#include "shrinking.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    let times = times_smaller(ctx.size);
    return gaussian_along(light, ctx.px, vec2i(vec2u(STEP_X, STEP_Y)), sigma_left_once_smaller(p.radius, times));
}
