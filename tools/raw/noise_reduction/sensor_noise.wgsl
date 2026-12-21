#include "core/raw_noise.wgsl"
#include "shared/mosaic.wgsl"

const SHADOW_LIGHT_BELOW_WHICH_SHOT_NOISE_STOPS_FALLING: f32 = 1e-4;
const SMALLEST_VARIANCE: f32 = 1e-12;

struct Stabiliser {
    shot_gain: f32,
    read_deviation: f32,
}

fn stabiliser_of_site(px: vec2i) -> Stabiliser {
    let noise = core_raw_noise(core_cfa(px));
    let shadow_floor = noise.shot_gain * SHADOW_LIGHT_BELOW_WHICH_SHOT_NOISE_STOPS_FALLING;
    let read_variance = max(noise.read_variance, max(shadow_floor, SMALLEST_VARIANCE));
    return Stabiliser(max(noise.shot_gain, 0.0), sqrt(read_variance));
}

fn stabilised(s: Stabiliser, light: f32) -> f32 {
    let magnitude = abs(light);
    let deviation_at_light = sqrt(s.shot_gain * magnitude + s.read_deviation * s.read_deviation);
    return sign(light) * 2.0 * magnitude / (deviation_at_light + s.read_deviation);
}

fn destabilised(s: Stabiliser, units: f32) -> f32 {
    let magnitude = abs(units);
    return sign(units) * (s.read_deviation * magnitude + s.shot_gain * 0.25 * magnitude * magnitude);
}

fn light_lost_by_averaging_roots(s: Stabiliser, removed_variance: f32, local_mean: f32) -> f32 {
    let spread = sqrt(max(removed_variance, SMALLEST_VARIANCE));
    let side_of_black = 2.0 * smoothstep(-spread, spread, local_mean) - 1.0;
    return s.shot_gain * 0.25 * removed_variance * side_of_black;
}
