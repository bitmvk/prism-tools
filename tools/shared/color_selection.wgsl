#include "core/oklab.wgsl"

const PI = 3.14159265;

const GUIDE_PX_PER_TEXEL = 4;
const GUIDE_WINDOW_HALF_WIDTH_SOURCE_PX = 12.0;
const DARKEST_LIGHTNESS_WITH_A_HUE = 0.001;
const STRONGEST_CHROMATICITY = 2.0;
const LARGEST_FINITE_LIGHT = 1e6;
const STOPS_PER_LIGHTNESS_OCTAVE = 3.0;
const STOPS_APART_ON_ONE_SURFACE = 0.75;
const CHROMATICITY_APART_ON_ONE_SURFACE = 0.12;
const SHARE_OF_THE_PIXEL_ITSELF = 0.02;

struct Selection { chromaticity: vec2f, stops: f32 }

fn bounded_light(rgb: vec3f) -> vec3f {
    return clamp(rgb, vec3f(-LARGEST_FINITE_LIGHT), vec3f(LARGEST_FINITE_LIGHT));
}

fn selection_of(lab: vec3f) -> Selection {
    let lightness = max(lab.x, DARKEST_LIGHTNESS_WITH_A_HUE);
    let chromaticity = lab.yz / lightness;
    let strength = max(length(chromaticity), STRONGEST_CHROMATICITY);
    return Selection(chromaticity * (STRONGEST_CHROMATICITY / strength), STOPS_PER_LIGHTNESS_OCTAVE * log2(lightness));
}

fn selection_in(texel: vec4f) -> Selection { return Selection(texel.xy, texel.z); }
fn texel_holding(s: Selection) -> vec4f { return vec4f(s.chromaticity, s.stops, 1.0); }

fn share_of_one_surface(a: Selection, b: Selection) -> f32 {
    let stops = (a.stops - b.stops) / STOPS_APART_ON_ONE_SURFACE;
    let chromaticity = (a.chromaticity - b.chromaticity) / CHROMATICITY_APART_ON_ONE_SURFACE;
    return exp(-stops * stops - dot(chromaticity, chromaticity));
}

fn smoothed_along_one_surface(guide: texture_2d<f32>, texel: vec2i, along: vec2i) -> vec4f {
    let half_width = core_source_px(GUIDE_WINDOW_HALF_WIDTH_SOURCE_PX) / f32(GUIDE_PX_PER_TEXEL);
    let here = core_load(guide, texel);
    var sum = here;
    var weights = 1.0;
    for (var i = 1; f32(i) < half_width + 0.5; i++) {
        let nearness = clamp(half_width + 0.5 - f32(i), 0.0, 1.0);
        for (var side = -1; side <= 1; side += 2) {
            let there = core_load(guide, texel + along * (i * side));
            let weight = nearness * share_of_one_surface(selection_in(here), selection_in(there));
            sum += there * weight;
            weights += weight;
        }
    }
    return sum / weights;
}

fn guide_texel(texel: vec2i) -> vec4f {
    let corner = texel * GUIDE_PX_PER_TEXEL;
    var light = vec3f(0.0);
    for (var y = 0; y < GUIDE_PX_PER_TEXEL; y++) {
        for (var x = 0; x < GUIDE_PX_PER_TEXEL; x++) {
            light += bounded_light(core_load(core_input, corner + vec2i(x, y)).rgb);
        }
    }
    return texel_holding(selection_of(core_to_oklab(light / f32(GUIDE_PX_PER_TEXEL * GUIDE_PX_PER_TEXEL))));
}

fn chromaticity_of_the_surface(guide: texture_2d<f32>, px: vec2i, own: Selection) -> vec2f {
    let at = (vec2f(px) + 0.5) / f32(GUIDE_PX_PER_TEXEL) - 0.5;
    let corner = vec2i(floor(at));
    let within = at - floor(at);
    var sum = own.chromaticity * SHARE_OF_THE_PIXEL_ITSELF;
    var weights = SHARE_OF_THE_PIXEL_ITSELF;
    for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
            let there = selection_in(core_load(guide, corner + vec2i(x, y)));
            let nearness = mix(1.0 - within, within, vec2f(f32(x), f32(y)));
            let weight = nearness.x * nearness.y * share_of_one_surface(own, there);
            sum += there.chromaticity * weight;
            weights += weight;
        }
    }
    return sum / weights;
}

fn hue_degrees(chromaticity: vec2f) -> f32 {
    return fract(atan2(chromaticity.y, chromaticity.x) / (2.0 * PI)) * 360.0;
}

fn hue_degrees_apart(a: f32, b: f32) -> f32 {
    let apart = abs(a - b);
    return min(apart, 360.0 - apart);
}
