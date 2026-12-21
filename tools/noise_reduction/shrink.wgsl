#include "band.wgsl"

const WHITE_NOISE_BAND_DEVIATION: array<f32, 4> = array<f32, 4>(0.89080, 0.20066, 0.08551, 0.04122);
const CORRELATED_NOISE_VARIANCE_ALLOWANCE: f32 = 1.5;
const COLOR_EVIDENCE_PER_LUMA_EDGE_ENERGY: f32 = 0.06;
const FULL_STRENGTH_THRESHOLD: f32 = 4.0;
const FULL_STRENGTH: f32 = 100.0;
const DETAIL_PER_HALVED_EXPONENT: f32 = 50.0;
const SMALLEST_ENERGY: f32 = 1e-14;

fn share_of_white_noise_in_level(level: i32) -> f32 {
    let deviation = WHITE_NOISE_BAND_DEVIATION[level - 1];
    return deviation * deviation;
}

fn noise_variance(pixel_noise: vec3f, level: i32) -> vec3f {
    let white = pixel_noise * share_of_white_noise_in_level(level);
    if (level == 1) { return max(white, vec3f(SMALLEST_ENERGY)); }
    let at_least_the_luma = max(pixel_noise, vec3f(pixel_noise.x)) * share_of_white_noise_in_level(level);
    return max(at_least_the_luma * CORRELATED_NOISE_VARIANCE_ALLOWANCE, vec3f(SMALLEST_ENERGY));
}

fn detail_exponent(p: Params) -> f32 {
    return exp2(1.0 - p.detail / DETAIL_PER_HALVED_EXPONENT);
}

fn kept_share(energy_over_noise: f32, strength: f32, detail_exponent: f32) -> f32 {
    let threshold = FULL_STRENGTH_THRESHOLD * strength / FULL_STRENGTH;
    let wiener = max(1.0 - threshold / max(energy_over_noise, SMALLEST_ENERGY), 0.0);
    return pow(wiener, detail_exponent);
}

fn with_noise_of_level(
    removed_so_far: vec4f, level: i32, px: vec2i, p: Params, detail_exponent: f32,
    finer: texture_2d<f32>, smoother: texture_2d<f32>, local_energy: vec3f, pixel_noise: vec3f
) -> vec4f {
    let variance = noise_variance(pixel_noise, level);
    let over_noise = local_energy / variance;
    let color_evidence = (over_noise.y + over_noise.z) * 0.5
        + COLOR_EVIDENCE_PER_LUMA_EDGE_ENERGY * max(over_noise.x - 1.0, 0.0);
    let kept = vec3f(
        kept_share(over_noise.x, p.luminance, detail_exponent),
        vec2f(kept_share(color_evidence, p.color, detail_exponent)));
    let removed = band_at(finer, smoother, px) * (1.0 - kept);
    let removed_variance = dot(min(local_energy, variance), 1.0 - kept * kept) / 3.0;
    return removed_so_far + vec4f(removed, removed_variance);
}
