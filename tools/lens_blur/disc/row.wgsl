#include "shared/covered_light.wgsl"
#include "disc/kernel.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    let radius = p.radius / f32(MOST_TIMES_SMALLER);
    let component = disc_component(COMPONENT);
    let reach = disc_taps_each_side(radius);
    var sum = vec4f(0.0);
    for (var x = -reach; x <= reach; x++) {
        sum += gathered_light(light, ctx.px + vec2i(x, 0)) * disc_wave(component, x, radius)[PART];
    }
    return sum;
}
