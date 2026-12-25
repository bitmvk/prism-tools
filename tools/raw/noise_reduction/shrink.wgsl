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

fn shrunk(level: i32, band: f32, energy: f32, sites: f32, p: Params) -> Removed {
    let deviation = WHITE_NOISE_BAND_DEVIATION[level - 1];
    let noise_variance = deviation * deviation;
    let kept = kept_share(energy / (sites * noise_variance), p.strength);
    let removed_variance = min(energy / sites, noise_variance) * (1.0 - kept * kept);
    return Removed(band * (1.0 - kept), removed_variance);
}

fn removed_from_band(
    level: i32, px: vec2i, p: Params, plane: ColorPlane, s: Stabiliser, finer: texture_2d<f32>, smoother: texture_2d<f32>
) -> Removed {
    let spacing = spacing_of_level(level);
    var centre = 0.0;
    var energy = 0.0;
    var sites = 0.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            let site = same_color_site(smoother, px, vec2i(x, y) * spacing);
            if (on_the_plane(plane, site)) {
                let band = light_smoothed_up_to(level - 1, s, finer, site) - textureLoad(smoother, site, 0).r;
                if (x == 0 && y == 0) { centre = band; }
                energy += band * band;
                sites += 1.0;
            }
        }
    }
    return shrunk(level, centre, energy, sites, p);
}
