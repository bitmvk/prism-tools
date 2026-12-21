#include "planes.wgsl"

const WHITE_NOISE_BAND_DEVIATION: array<f32, 2> = array<f32, 2>(0.80039, 0.27288);
const THRESHOLD_AT_FULL_STRENGTH: f32 = 3.0;
const FULL_STRENGTH: f32 = 100.0;
const SMALLEST_ENERGY: f32 = 1e-12;

struct Removed {
    light: f32,
    variance: f32,
}

fn kept_share(energy_over_noise: f32, strength: f32) -> f32 {
    let threshold = THRESHOLD_AT_FULL_STRENGTH * strength / FULL_STRENGTH;
    return max(1.0 - threshold / max(energy_over_noise, SMALLEST_ENERGY), 0.0);
}

fn fine_band_at(s: Stabiliser, smooth_1: texture_2d<f32>, site: vec2i) -> f32 {
    return stabilised_light_at(s, site) - textureLoad(smooth_1, site, 0).r;
}

fn coarse_band_at(smooth_1: texture_2d<f32>, smooth_2: texture_2d<f32>, site: vec2i) -> f32 {
    return textureLoad(smooth_1, site, 0).r - textureLoad(smooth_2, site, 0).r;
}

fn shrunk(level: i32, band: f32, energy: f32, sites: f32, p: Params) -> Removed {
    let deviation = WHITE_NOISE_BAND_DEVIATION[level - 1];
    let noise_variance = deviation * deviation;
    let kept = kept_share(energy / (sites * noise_variance), p.strength);
    let removed_variance = min(energy / sites, noise_variance) * (1.0 - kept * kept);
    return Removed(band * (1.0 - kept), removed_variance);
}

fn removed_from_fine_band(
    px: vec2i, p: Params, plane: ColorPlane, s: Stabiliser, centre_light: f32, smooth_1: texture_2d<f32>
) -> Removed {
    let level = 1;
    let spacing = spacing_of_level(level);
    let centre = centre_light - textureLoad(smooth_1, px, 0).r;
    var energy = centre * centre;
    var sites = 1.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            if (x == 0 && y == 0) { continue; }
            let site = same_color_site(smooth_1, px, vec2i(x, y) * spacing);
            if (on_the_plane(plane, site)) {
                let band = fine_band_at(s, smooth_1, site);
                energy += band * band;
                sites += 1.0;
            }
        }
    }
    return shrunk(level, centre, energy, sites, p);
}

fn removed_from_coarse_band(
    px: vec2i, p: Params, plane: ColorPlane, smooth_1: texture_2d<f32>, smooth_2: texture_2d<f32>
) -> Removed {
    let level = 2;
    let spacing = spacing_of_level(level);
    let centre = coarse_band_at(smooth_1, smooth_2, px);
    var energy = centre * centre;
    var sites = 1.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            if (x == 0 && y == 0) { continue; }
            let site = same_color_site(smooth_1, px, vec2i(x, y) * spacing);
            if (on_the_plane(plane, site)) {
                let band = coarse_band_at(smooth_1, smooth_2, site);
                energy += band * band;
                sites += 1.0;
            }
        }
    }
    return shrunk(level, centre, energy, sites, p);
}
