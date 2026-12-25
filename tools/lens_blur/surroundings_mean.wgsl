#include "shared/covered_light.wgsl"
#include "box.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    return mean_along(light, ctx.px, vec2i(vec2u(STEP_X, STEP_Y)), p.radius / f32(times_smaller(ctx.size)));
}
