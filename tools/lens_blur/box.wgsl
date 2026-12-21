fn mean_along(light: texture_2d<f32>, px: vec2i, step: vec2i, half_width: f32) -> vec4f {
    let reach = half_width + 0.5;
    var sum = gathered_light(light, px);
    var weights = 1.0;
    for (var i = 1; f32(i) < reach + 0.5; i++) {
        let share = clamp(reach + 0.5 - f32(i), 0.0, 1.0);
        sum += (gathered_light(light, px + step * i) + gathered_light(light, px - step * i)) * share;
        weights += 2.0 * share;
    }
    return sum / weights;
}
