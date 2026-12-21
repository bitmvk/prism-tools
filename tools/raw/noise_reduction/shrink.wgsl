#include "planes.wgsl"

const WHITE_NOISE_BAND_DEVIATION: array<f32, 3> = array<f32, 3>(0.80039, 0.27288, 0.11978);
const THRESHOLD_AT_FULL_STRENGTH: f32 = 3.0;
const FULL_STRENGTH: f32 = 100.0;
const SMALLEST_ENERGY: f32 = 1e-12;

fn band_at(finer: texture_2d<f32>, smoother: texture_2d<f32>, site: vec2i) -> f32 {
    return textureLoad(finer, site, 0).r - textureLoad(smoother, site, 0).r;
}

fn kept_share(energy_over_noise: f32, strength: f32) -> f32 {
    let threshold = THRESHOLD_AT_FULL_STRENGTH * strength / FULL_STRENGTH;
    return max(1.0 - threshold / max(energy_over_noise, SMALLEST_ENERGY), 0.0);
}

fn with_noise_of_level(
    removed_so_far: vec4f, level: i32, px: vec2i, p: Params,
    finer: texture_2d<f32>, smoother: texture_2d<f32>
) -> vec4f {
    let spacing = spacing_of_level(level);
    var energy = 0.0;
    var sites = 0.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            let site = same_color_site(finer, px, vec2i(x, y) * spacing);
            if (shares_the_color(px, site)) {
                let band = band_at(finer, smoother, site);
                energy += band * band;
                sites += 1.0;
            }
        }
    }
    let deviation = WHITE_NOISE_BAND_DEVIATION[level - 1];
    let noise_variance = deviation * deviation;
    let kept = kept_share(energy / (sites * noise_variance), p.strength);
    let removed = band_at(finer, smoother, px) * (1.0 - kept);
    let removed_variance = min(energy / sites, noise_variance) * (1.0 - kept * kept);
    return removed_so_far + vec4f(removed, removed_variance, 0.0, 0.0);
}
