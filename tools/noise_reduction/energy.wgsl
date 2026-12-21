#include "band.wgsl"

const NEIGHBOURS: f32 = 9.0;

fn local_energy(finer: texture_2d<f32>, smoother: texture_2d<f32>, px: vec2i, level: i32) -> vec4f {
    let spacing = spacing_of_level(level);
    var energy = vec3f(0.0);
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            let band = band_at(finer, smoother, px + vec2i(x, y) * spacing);
            energy += band * band;
        }
    }
    return vec4f(energy / NEIGHBOURS, 1.0);
}
