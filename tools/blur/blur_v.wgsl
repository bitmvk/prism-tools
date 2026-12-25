#include "shared/covered_light.wgsl"
#include "shared/gaussian.wgsl"
#include "shrinking.wgsl"
#include "enlarge.wgsl"

const LEAST_COVERAGE_WORTH_MEASURING: f32 = 1e-5;

fn run(ctx: PassCtx, p: Params, h: texture_2d<f32>, half: texture_2d<f32>, quarter: texture_2d<f32>, eighth: texture_2d<f32>) -> vec4f {
    let original = textureLoad(core_input, ctx.px, 0);
    if (p.radius == 0.0 || p.amount == 0.0) { return original; }
    var light: vec4f;
    switch times_smaller_for(p.radius) {
        case 1: { light = gaussian_along(h, ctx.px, vec2i(0, 1), p.radius); }
        case 2: { light = enlarged_by_spline(half, ctx.px, 2); }
        case 4: { light = enlarged_by_spline(quarter, ctx.px, 4); }
        default: { light = enlarged_by_spline(eighth, ctx.px, 8); }
    }
    let blurred = light_per_coverage(light, original.rgb, LEAST_COVERAGE_WORTH_MEASURING);
    return vec4f(mix(original.rgb, blurred, p.amount / 100.0), original.a);
}
