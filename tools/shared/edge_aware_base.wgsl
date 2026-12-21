#include "shared/light.wgsl"

const BASE_PX_PER_TEXEL = 4;
const BASE_WINDOW_HALF_WIDTH_SOURCE_PX = 28.0;

fn base_window_half_width_texels() -> f32 {
    return core_source_px(BASE_WINDOW_HALF_WIDTH_SOURCE_PX) / f32(BASE_PX_PER_TEXEL);
}

fn base_mean_light_ev(src: texture_2d<f32>, texel: vec2i) -> f32 {
    let corner = texel * BASE_PX_PER_TEXEL;
    var sum = 0.0;
    for (var y = 0; y < BASE_PX_PER_TEXEL; y++) {
        for (var x = 0; x < BASE_PX_PER_TEXEL; x++) {
            sum += light_ev(core_load(src, corner + vec2i(x, y)).rgb);
        }
    }
    return sum / f32(BASE_PX_PER_TEXEL * BASE_PX_PER_TEXEL);
}

fn base_window_weight(half_width: f32, offset: i32) -> f32 {
    return clamp(half_width + 0.5 - f32(offset), 0.0, 1.0);
}

fn base_window_mean(src: texture_2d<f32>, texel: vec2i, along: vec2i) -> vec4f {
    let half_width = base_window_half_width_texels();
    let here = base_window_weight(half_width, 0);
    var sum = core_load(src, texel) * here;
    var weights = here;
    for (var i = 1; f32(i) < half_width + 0.5; i++) {
        let weight = base_window_weight(half_width, i);
        sum += (core_load(src, texel + along * i) + core_load(src, texel - along * i)) * weight;
        weights += 2.0 * weight;
    }
    return sum / weights;
}

fn base_window_mean_and_mean_square(src: texture_2d<f32>, texel: vec2i, along: vec2i) -> vec4f {
    let half_width = base_window_half_width_texels();
    let here = base_window_weight(half_width, 0);
    let ev = core_load(src, texel).r;
    var sum = vec2f(ev, ev * ev) * here;
    var weights = here;
    for (var i = 1; f32(i) < half_width + 0.5; i++) {
        let weight = base_window_weight(half_width, i);
        let ahead = core_load(src, texel + along * i).r;
        let behind = core_load(src, texel - along * i).r;
        sum += vec2f(ahead + behind, ahead * ahead + behind * behind) * weight;
        weights += 2.0 * weight;
    }
    return vec4f(sum / weights, 0.0, 1.0);
}

fn base_line_through_window(mean_and_mean_square: vec2f, flat_variance: f32) -> vec4f {
    let mean = mean_and_mean_square.x;
    let variance = max(mean_and_mean_square.y - mean * mean, 0.0);
    let slope = variance / (variance + flat_variance);
    return vec4f(slope, (1.0 - slope) * mean, 0.0, 1.0);
}

fn base_bilinear(lines: texture_2d<f32>, px: vec2i) -> vec2f {
    let at = (vec2f(px) + 0.5) / f32(BASE_PX_PER_TEXEL) - 0.5;
    let corner = vec2i(floor(at));
    let within = at - floor(at);
    let above = mix(core_load(lines, corner), core_load(lines, corner + vec2i(1, 0)), within.x);
    let below = mix(core_load(lines, corner + vec2i(0, 1)), core_load(lines, corner + vec2i(1, 1)), within.x);
    return mix(above, below, within.y).xy;
}

fn base_ev(lines: texture_2d<f32>, px: vec2i, ev: f32) -> f32 {
    let line = base_bilinear(lines, px);
    let window_is_resolved = clamp(base_window_half_width_texels(), 0.0, 1.0);
    return mix(ev, line.x * ev + line.y, window_is_resolved);
}
