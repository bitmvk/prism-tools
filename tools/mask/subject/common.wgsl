const BRIGHTER_THAN_ANY_SCENE = 65504.0;
const LARGEST_CELL_PX = 12.0;
const LARGEST_FOOTPRINT_TAPS = 8;

fn linear_guide(px: vec2i) -> vec3f {
    let rgb = core_load(core_input, px).rgb;
    let finite = all(rgb == rgb) && all(abs(rgb) < vec3f(BRIGHTER_THAN_ANY_SCENE));
    return select(vec3f(0.0), max(rgb, vec3f(0.0)), finite);
}

fn mask_texels() -> vec2f { return vec2f(blob_bitmap_size()); }

fn render_px_per_texel() -> vec2f {
    return core_frame_size() / mask_texels() * core_px_per_pt();
}

fn cells_are_texels() -> bool { return all(render_px_per_texel() >= vec2f(1.0)); }

fn cell_px() -> vec2f {
    return select(vec2f(1.0), min(render_px_per_texel(), vec2f(LARGEST_CELL_PX)), cells_are_texels());
}

fn box_mean_along(src: texture_2d<f32>, px: vec2i, along: vec2i, width_px: f32) -> vec4f {
    let half_width = 0.5 * width_px;
    let whole_taps = i32(floor(half_width + 0.5));
    var sum = vec4f(0.0);
    var weight = 0.0;
    for (var i = -whole_taps; i <= whole_taps; i++) {
        let w = clamp(half_width + 0.5 - f32(abs(i)), 0.0, 1.0);
        sum += w * core_load(src, px + along * i);
        weight += w;
    }
    return sum / weight;
}

const FEATHER_SIGMA_PER_RADIUS = 0.5;
const FEATHER_CUTOFF_SIGMAS = 3.0;
fn feather_sigma() -> f32 { return max(params.feather * FEATHER_SIGMA_PER_RADIUS, 0.01); }
fn feather_taps() -> i32 { return i32(ceil(feather_sigma() * FEATHER_CUTOFF_SIGMAS)); }

fn feather_1d(src: texture_2d<f32>, px: vec2i, dir: vec2i) -> f32 {
    let s = feather_sigma();
    let r = feather_taps();
    let inv_two_sigma2 = 1.0 / (2.0 * s * s);
    var acc = core_load(src, px).r;
    var ws = 1.0;
    for (var i = 1; i <= r; i++) {
        let w = exp(-f32(i * i) * inv_two_sigma2);
        acc += (core_load(src, px + dir * i).r + core_load(src, px - dir * i).r) * w;
        ws += 2.0 * w;
    }
    return acc / ws;
}

const SHIFT_LONG_EDGE_SHARE_AT_FULL_STRENGTH = 0.01;
const FULL_STRENGTH = 100.0;

fn shift_px() -> f32 {
    return abs(params.shift) / FULL_STRENGTH * SHIFT_LONG_EDGE_SHARE_AT_FULL_STRENGTH * core_px_per_pt();
}

fn shifted_along(src: texture_2d<f32>, px: vec2i, along: vec2i) -> f32 {
    let grows = params.shift > 0.0;
    let reach = shift_px();
    let whole = i32(floor(reach));
    let part = reach - f32(whole);
    var m = core_load(src, px).r;
    for (var i = 1; i <= whole; i++) {
        let pair = vec2f(core_load(src, px + along * i).r, core_load(src, px - along * i).r);
        m = select(min(m, min(pair.x, pair.y)), max(m, max(pair.x, pair.y)), grows);
    }
    if (part > 0.0) {
        let last = vec2f(core_load(src, px + along * whole).r, core_load(src, px - along * whole).r);
        let beyond = vec2f(core_load(src, px + along * (whole + 1)).r, core_load(src, px - along * (whole + 1)).r);
        let edge = mix(last, beyond, part);
        m = select(min(m, min(edge.x, edge.y)), max(m, max(edge.x, edge.y)), grows);
    }
    return m;
}

const MOST_CONTRAST_HALF_BAND = 0.49;

fn with_contrast(soft: f32) -> f32 {
    let lo = MOST_CONTRAST_HALF_BAND * params.contrast / FULL_STRENGTH;
    return clamp((soft - lo) / (1.0 - 2.0 * lo), 0.0, 1.0);
}
