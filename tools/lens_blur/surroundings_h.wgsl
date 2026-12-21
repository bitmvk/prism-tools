#include "shared/covered_light.wgsl"
#include "box.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    return mean_along(light, ctx.px, vec2i(1, 0), p.radius / f32(times_smaller(ctx.size)));
}
