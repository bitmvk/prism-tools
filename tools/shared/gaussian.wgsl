const GAUSSIAN_REACH_IN_SIGMAS: f32 = 3.0;
const GAUSSIAN_WIDENING_THAT_MAKES_UP_FOR_ITS_CUT: f32 = 1.0647529906945623;
const GAUSSIAN_HEIGHT_AT_ITS_CUT: f32 = 0.0188865;

fn gaussian_along(light: texture_2d<f32>, px: vec2i, step: vec2i, sigma: f32) -> vec4f {
    let reach = sigma * GAUSSIAN_REACH_IN_SIGMAS;
    let widened = sigma * GAUSSIAN_WIDENING_THAT_MAKES_UP_FOR_ITS_CUT;
    var weights = 1.0 - GAUSSIAN_HEIGHT_AT_ITS_CUT;
    var sum = gathered_light(light, px) * weights;
    for (var i = 1; f32(i) < reach; i++) {
        let at = f32(i) / widened;
        let weight = max(exp(-0.5 * at * at) - GAUSSIAN_HEIGHT_AT_ITS_CUT, 0.0);
        sum += (gathered_light(light, px + step * i) + gathered_light(light, px - step * i)) * weight;
        weights += 2.0 * weight;
    }
    return sum / weights;
}
