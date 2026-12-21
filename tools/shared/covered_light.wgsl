fn is_outside(texture: texture_2d<f32>, px: vec2i) -> bool {
    return any(px < vec2i(0)) || any(px >= vec2i(textureDimensions(texture)));
}

fn covered_light(photo: texture_2d<f32>, coverage: texture_2d<f32>, px: vec2i) -> vec4f {
    if (is_outside(photo, px)) { return vec4f(0.0); }
    let texel = textureLoad(photo, px, 0);
    let share = clamp(texel.a, 0.0, 1.0) * core_load(coverage, px).r;
    return vec4f(texel.rgb * share, share);
}

fn gathered_light(gathered: texture_2d<f32>, px: vec2i) -> vec4f {
    if (is_outside(gathered, px)) { return vec4f(0.0); }
    return textureLoad(gathered, px, 0);
}

fn times_smaller(size: vec2u) -> i32 {
    return i32(textureDimensions(core_input).x / size.x);
}

fn tent_weight(k: i32, times_smaller: i32) -> f32 {
    return f32(times_smaller) - abs(f32(k) - (f32(times_smaller) - 0.5));
}

fn shrunk_covered_light(photo: texture_2d<f32>, coverage: texture_2d<f32>, px: vec2i, times_smaller: i32) -> vec4f {
    let first = px * times_smaller - times_smaller / 2;
    var sum = vec4f(0.0);
    for (var y = 0; y < 2 * times_smaller; y++) {
        for (var x = 0; x < 2 * times_smaller; x++) {
            let weight = tent_weight(x, times_smaller) * tent_weight(y, times_smaller);
            sum += covered_light(photo, coverage, first + vec2i(x, y)) * weight;
        }
    }
    let tent_weights_along_one_axis = f32(times_smaller * times_smaller);
    return sum / (tent_weights_along_one_axis * tent_weights_along_one_axis);
}

fn light_per_coverage(gathered: vec4f, where_nothing_covers: vec3f, least_share: f32) -> vec3f {
    if (gathered.a <= 0.0) { return where_nothing_covers; }
    return mix(where_nothing_covers, gathered.rgb / gathered.a, smoothstep(0.0, least_share, gathered.a));
}
