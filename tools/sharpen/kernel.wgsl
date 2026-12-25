const SHARPEN_SMALLEST_SIGMA = 0.3;
const SHARPEN_DARKEST_LIGHT_TOLD_APART = 0.0009765625;
const SHARPEN_MOST_REACH_PX = 32;

fn sharpen_sigma(radius: f32) -> f32 { return max(radius, SHARPEN_SMALLEST_SIGMA); }

fn sharpen_reach(sigma: f32) -> i32 { return min(i32(ceil(sigma * 3.0)), SHARPEN_MOST_REACH_PX); }

fn sharpen_falloff(sigma: f32, offset: i32) -> f32 {
    return exp(-f32(offset * offset) / (2.0 * sigma * sigma));
}

fn light_stops(rgb: vec3f) -> f32 {
    return log2(max(core_luminance(rgb), 0.0) + SHARPEN_DARKEST_LIGHT_TOLD_APART);
}
