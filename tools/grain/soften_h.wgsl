#include "shared/covered_light.wgsl"
#include "shared/gaussian.wgsl"
#include "softening.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    return gaussian_along(light, ctx.px, vec2i(1, 0), softening_sigma(p));
}
