#include "shared/spline.wgsl"

fn enlarged_by_spline(small: texture_2d<f32>, px: vec2i, times: i32) -> vec4f {
    let at = (vec2f(px) + 0.5) / f32(times) - 0.5;
    let first = vec2i(floor(at)) - 1;
    let across = cubic_spline_weights(fract(at.x));
    let down = cubic_spline_weights(fract(at.y));
    var sum = vec4f(0.0);
    for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
            sum += gathered_light(small, first + vec2i(x, y)) * (across[x] * down[y]);
        }
    }
    return sum;
}
