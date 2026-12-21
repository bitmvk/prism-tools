#include "shared/covered_light.wgsl"
#include "shared/gaussian.wgsl"
#include "shrinking.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    if (times_smaller_for(p.radius) != 1) { return vec4f(0.0); }
    return gaussian_along(light, ctx.px, vec2i(1, 0), p.radius);
}
