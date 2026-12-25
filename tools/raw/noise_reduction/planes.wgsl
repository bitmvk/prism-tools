#include "shared/mosaic.wgsl"
#include "sensor_noise.wgsl"

const SAME_COLOR_STEP: i32 = 2;
const CENTRE_WEIGHT: f32 = 0.5;
const NEIGHBOUR_WEIGHT: f32 = 0.25;

struct ColorPlane {
    color: u32,
    every_same_color_step_keeps_it: bool,
}

fn spacing_of_level(level: i32) -> i32 {
    return SAME_COLOR_STEP << u32(level - 1);
}

fn cfa_repeats_within_a_same_color_step() -> bool {
    return all(vec2u(u32(SAME_COLOR_STEP)) % core_cfa_size() == vec2u(0u));
}

fn color_plane_of(px: vec2i) -> ColorPlane {
    return ColorPlane(core_cfa(px), cfa_repeats_within_a_same_color_step());
}

fn same_color_site(t: texture_2d<f32>, px: vec2i, offset: vec2i) -> vec2i {
    return mirrored_keeping_cfa_parity(px + offset, t);
}

fn on_the_plane(plane: ColorPlane, site: vec2i) -> bool {
    return plane.every_same_color_step_keeps_it || core_cfa(site) == plane.color;
}

fn tap_weight(offset: i32) -> f32 {
    return select(NEIGHBOUR_WEIGHT, CENTRE_WEIGHT, offset == 0);
}

fn light_smoothed_up_to(level: i32, s: Stabiliser, light: texture_2d<f32>, site: vec2i) -> f32 {
    let value = textureLoad(light, site, 0).r;
    if (level == 0) { return stabilised(s, value); }
    return value;
}

fn smoothed(finer: texture_2d<f32>, px: vec2i, level: i32) -> f32 {
    let spacing = spacing_of_level(level);
    let plane = color_plane_of(px);
    let s = stabiliser_of_color(plane.color);
    var sum = 0.0;
    var weight = 0.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            let site = same_color_site(finer, px, vec2i(x, y) * spacing);
            if (on_the_plane(plane, site)) {
                let w = tap_weight(x) * tap_weight(y);
                sum += light_smoothed_up_to(level - 1, s, finer, site) * w;
                weight += w;
            }
        }
    }
    return sum / weight;
}
