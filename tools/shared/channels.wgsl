const LARGEST_HALF_FLOAT = 65504.0;

fn lowest_channel(rgb: vec3f) -> f32 { return min(rgb.r, min(rgb.g, rgb.b)); }
fn highest_channel(rgb: vec3f) -> f32 { return max(rgb.r, max(rgb.g, rgb.b)); }

fn all_numbers_below(limit: f32, v: vec3f) -> bool {
    return all(v == v) && all(abs(v) < vec3f(limit));
}
