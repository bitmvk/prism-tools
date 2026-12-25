const RED: u32 = 0u;
const GREEN: u32 = 1u;

fn mirrored_index(i: i32, count: i32) -> i32 {
    let period = max(2 * (count - 1), 1);
    let within = ((i % period) + period) % period;
    return min(within, period - within) % count;
}

fn mirrored_keeping_cfa_parity(px: vec2i, t: texture_2d<f32>) -> vec2i {
    let size = vec2i(textureDimensions(t));
    if (all(px >= vec2i(0)) && all(px < size)) { return px; }
    return vec2i(mirrored_index(px.x, size.x), mirrored_index(px.y, size.y));
}

fn mirrored_load(t: texture_2d<f32>, px: vec2i) -> vec4f {
    return textureLoad(t, mirrored_keeping_cfa_parity(px, t), 0);
}

fn signed_sqrt(v: f32) -> f32 {
    return sign(v) * sqrt(abs(v));
}

fn signed_square(v: vec3f) -> vec3f {
    return v * abs(v);
}

fn stabilised_site(px: vec2i) -> f32 {
    return signed_sqrt(mirrored_load(core_input, px).r);
}

fn with_the_measured_sample(rgb: vec3f, px: vec2i, color: u32) -> vec4f {
    var kept = rgb;
    kept[color] = textureLoad(core_input, px, 0).r;
    return vec4f(kept, 1.0);
}
