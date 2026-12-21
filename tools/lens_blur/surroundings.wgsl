#include "shared/covered_light.wgsl"
#include "highlight.wgsl"

fn run(ctx: PassCtx, p: Params, coverage: texture_2d<f32>) -> vec4f {
    let times = times_smaller(ctx.size);
    var sum = vec4f(0.0);
    for (var y = 0; y < times; y++) {
        for (var x = 0; x < times; x++) {
            let light = covered_light(core_input, coverage, ctx.px * times + vec2i(x, y));
            sum += vec4f(vec3f(brightest_channel(light.rgb)), light.a);
        }
    }
    return sum / f32(times * times);
}
