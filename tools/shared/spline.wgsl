fn cubic_spline_weights(t: f32) -> vec4f {
    let s = 1.0 - t;
    let near = vec2f(
        4.0 - 6.0 * t * t + 3.0 * t * t * t,
        4.0 - 6.0 * s * s + 3.0 * s * s * s);
    return vec4f(s * s * s, near, t * t * t) / 6.0;
}
