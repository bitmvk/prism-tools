#include "shared/covered_light.wgsl"
#include "enlarge.wgsl"
#include "sizes.wgsl"
#include "small_disc.wgsl"

const LEAST_COVERAGE_WORTH_MEASURING: f32 = 0.02;

fn full_size_disc(lit: texture_2d<f32>, coverage: texture_2d<f32>, px: vec2i, radius: f32) -> vec4f {
    let reach = taps_across_small_disc(radius);
    var sum = vec4f(0.0);
    var weights = 0.0;
    for (var y = -reach; y <= reach; y++) {
        for (var x = -reach; x <= reach; x++) {
            let share = share_inside_disc(vec2i(x, y), radius);
            sum += covered_light(lit, coverage, px + vec2i(x, y)) * share;
            weights += share;
        }
    }
    return sum / weights;
}

fn run(
    ctx: PassCtx,
    p: Params,
    lit: texture_2d<f32>,
    coverage: texture_2d<f32>,
    half: texture_2d<f32>,
    quarter: texture_2d<f32>,
    eighth: texture_2d<f32>,
) -> vec4f {
    let original = textureLoad(core_input, ctx.px, 0);
    if (p.radius == 0.0) { return original; }
    var light: vec4f;
    switch times_smaller_for(p.radius) {
        case 1: { light = full_size_disc(lit, coverage, ctx.px, p.radius); }
        case 2: { light = enlarged_without_ringing(half, ctx.px, 2); }
        case 4: { light = enlarged_without_ringing(quarter, ctx.px, 4); }
        default: { light = enlarged_without_ringing(eighth, ctx.px, 8); }
    }
    let blurred = light_per_coverage(light, original.rgb, LEAST_COVERAGE_WORTH_MEASURING);
    let no_darker_than_black = min(original.rgb, vec3f(0.0));
    return vec4f(max(blurred, no_darker_than_black), original.a);
}
