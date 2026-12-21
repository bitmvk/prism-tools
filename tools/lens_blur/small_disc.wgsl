fn taps_across_small_disc(radius: f32) -> i32 {
    return i32(ceil(radius));
}

fn share_inside_disc(offset: vec2i, radius: f32) -> f32 {
    return clamp(radius + 0.5 - length(vec2f(offset)), 0.0, 1.0);
}
