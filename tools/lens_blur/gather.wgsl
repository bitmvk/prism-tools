#include "shared/covered_light.wgsl"
#include "sizes.wgsl"
#include "small_disc.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    let times = times_smaller(ctx.size);
    if (times != times_smaller_for(p.radius)) { return vec4f(0.0); }
    let radius = p.radius / f32(times);
    let reach = taps_across_small_disc(radius);
    var sum = vec4f(0.0);
    var weights = 0.0;
    for (var y = -reach; y <= reach; y++) {
        for (var x = -reach; x <= reach; x++) {
            let share = share_inside_disc(vec2i(x, y), radius);
            sum += gathered_light(light, ctx.px + vec2i(x, y)) * share;
            weights += share;
        }
    }
    return sum / weights;
}
