const OPPONENT_AXES: mat3x3f = mat3x3f(
    vec3f(0.57735027, 0.57735027, 0.57735027),
    vec3f(0.70710678, 0.0, -0.70710678),
    vec3f(0.40824829, -0.81649658, 0.40824829));
const LIGHT_WHERE_READ_NOISE_TYPICALLY_MATCHES_SHOT_NOISE: f32 = 1e-2;

fn to_opponent(rgb: vec3f) -> vec3f { return rgb * OPPONENT_AXES; }
fn from_opponent(opponent: vec3f) -> vec3f { return OPPONENT_AXES * opponent; }

fn toe_deviation() -> f32 {
    return sqrt(LIGHT_WHERE_READ_NOISE_TYPICALLY_MATCHES_SHOT_NOISE);
}

fn rooted(light: vec3f) -> vec3f {
    let toe = toe_deviation();
    let magnitude = abs(light);
    return sign(light) * 2.0 * magnitude / (sqrt(magnitude + toe * toe) + toe);
}

fn squared(units: vec3f) -> vec3f {
    let magnitude = abs(units);
    return sign(units) * (toe_deviation() * magnitude + 0.25 * magnitude * magnitude);
}
