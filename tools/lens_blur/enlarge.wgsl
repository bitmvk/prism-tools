fn crisp_weights(t: f32) -> vec4f {
    let t2 = t * t;
    let t3 = t2 * t;
    return vec4f(-t + 2.0 * t2 - t3, 2.0 - 5.0 * t2 + 3.0 * t3, t + 4.0 * t2 - 3.0 * t3, t3 - t2) * 0.5;
}

fn enlarged_without_ringing(small: texture_2d<f32>, px: vec2i, times: i32) -> vec4f {
    let at = (vec2f(px) + 0.5) / f32(times) - 0.5;
    let first = vec2i(floor(at)) - 1;
    let across = crisp_weights(fract(at.x));
    let down = crisp_weights(fract(at.y));
    var sum = vec4f(0.0);
    var lowest = vec4f(1e30);
    var highest = vec4f(-1e30);
    for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
            let texel = gathered_light(small, first + vec2i(x, y));
            sum += texel * (across[x] * down[y]);
            if ((x == 1 || x == 2) && (y == 1 || y == 2)) {
                lowest = min(lowest, texel);
                highest = max(highest, texel);
            }
        }
    }
    return clamp(sum, lowest, highest);
}
