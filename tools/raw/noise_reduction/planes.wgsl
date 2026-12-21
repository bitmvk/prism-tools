#include "shared/mosaic.wgsl"
#include "sensor_noise.wgsl"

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

fn tap_weight(offset: i32) -> f32 {
    return select(NEIGHBOUR_WEIGHT, CENTRE_WEIGHT, offset == 0);
}

fn stabilised_light_at(site: vec2i) -> f32 {
    return stabilised(stabiliser_of_site(site), textureLoad(core_input, site, 0).r);
}

fn smoothed_light(px: vec2i) -> f32 {
    let spacing = spacing_of_level(1);
    var sum = 0.0;
    var weight = 0.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            let site = same_color_site(core_input, px, vec2i(x, y) * spacing);
            if (shares_the_color(px, site)) {
                let w = tap_weight(x) * tap_weight(y);
                sum += stabilised_light_at(site) * w;
                weight += w;
            }
        }
    }
    return sum / weight;
}

fn smoothed_plane(finer: texture_2d<f32>, px: vec2i, level: i32) -> f32 {
    let spacing = spacing_of_level(level);
    var sum = 0.0;
    var weight = 0.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            let site = same_color_site(finer, px, vec2i(x, y) * spacing);
            if (shares_the_color(px, site)) {
                let w = tap_weight(x) * tap_weight(y);
                sum += textureLoad(finer, site, 0).r * w;
                weight += w;
            }
        }
    }
    return sum / weight;
}
