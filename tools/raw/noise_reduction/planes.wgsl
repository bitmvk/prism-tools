#include "shared/mosaic.wgsl"

const SAME_COLOR_STEP: i32 = 2;
const CENTRE_WEIGHT: f32 = 0.5;
const NEIGHBOUR_WEIGHT: f32 = 0.25;

fn spacing_of_level(level: i32) -> i32 {
    return SAME_COLOR_STEP << u32(level - 1);
}

fn same_color_site(t: texture_2d<f32>, px: vec2i, offset: vec2i) -> vec2i {
    return mirrored_keeping_cfa_parity(px + offset, t);
}

fn shares_the_color(px: vec2i, site: vec2i) -> bool {
    return core_cfa(site) == core_cfa(px);
}

fn smoothed_along(finer: texture_2d<f32>, px: vec2i, level: i32, axis: vec2i) -> f32 {
    let step = axis * spacing_of_level(level);
    var sum = textureLoad(finer, px, 0).r * CENTRE_WEIGHT;
    var weight = CENTRE_WEIGHT;
    for (var side = -1; side <= 1; side += 2) {
        let site = same_color_site(finer, px, side * step);
        if (shares_the_color(px, site)) {
            sum += textureLoad(finer, site, 0).r * NEIGHBOUR_WEIGHT;
            weight += NEIGHBOUR_WEIGHT;
        }
    }
    return sum / weight;
}
