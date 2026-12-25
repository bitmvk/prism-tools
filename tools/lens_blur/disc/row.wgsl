#include "shared/covered_light.wgsl"
#include "sizes.wgsl"
#include "disc/kernel.wgsl"

fn row_of_waves(light: texture_2d<f32>, px: vec2i, p: Params, which: i32, part: i32) -> vec4f {
    if (times_smaller_for(p.radius) != MOST_TIMES_SMALLER) { return vec4f(0.0); }
    let radius = p.radius / f32(MOST_TIMES_SMALLER);
    let component = disc_component(which);
    let reach = disc_taps_each_side(radius);
    var sum = vec4f(0.0);
    for (var x = -reach; x <= reach; x++) {
        sum += gathered_light(light, px + vec2i(x, 0)) * disc_wave(component, x, radius)[part];
    }
    return sum;
}
