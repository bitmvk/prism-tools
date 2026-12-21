const SMOOTHING_WEIGHTS: array<f32, 3> = array<f32, 3>(0.375, 0.25, 0.0625);

fn smoothed_along(finer: texture_2d<f32>, px: vec2i, step: vec2i) -> vec4f {
    var sum = textureLoad(finer, px, 0).xyz * SMOOTHING_WEIGHTS[0];
    for (var i = 1; i <= 2; i++) {
        let pair = core_load(finer, px - i * step).xyz + core_load(finer, px + i * step).xyz;
        sum += pair * SMOOTHING_WEIGHTS[i];
    }
    return vec4f(sum, 1.0);
}
