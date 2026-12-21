#include "kernel.wgsl"

const SHARPEN_GROUP_W = 16;
const SHARPEN_GROUP_H = 8;

var<workgroup> falloff_of_tap: array<f32, SHARPEN_MOST_REACH_PX + 1>;

fn share_falloffs(sigma: f32, reach: i32, invocation: vec2i) {
    let tap = invocation.y * SHARPEN_GROUP_W + invocation.x;
    if (tap <= reach) { falloff_of_tap[tap] = sharpen_falloff(sigma, tap); }
}

fn outside_the_output(id: vec3u) -> bool {
    return any(id.xy >= textureDimensions(core_out));
}
