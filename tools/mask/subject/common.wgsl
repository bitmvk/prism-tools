#include "shared/clamped_gaussian.wgsl"

const LARGEST_CELL_PX = 12.0;
const NARROWEST_FEATHER_SIGMA = 0.01;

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

fn feathered_along(src: texture_2d<f32>, px: vec2i, along: vec2i, p: Params) -> f32 {
    let sigma = max(p.feather * FEATHER_SIGMA_PER_RADIUS, NARROWEST_FEATHER_SIGMA);
    return clamped_gaussian(src, px, along, sigma, FEATHER_CUTOFF_SIGMAS).r;
}

fn shift_px(p: Params) -> f32 {
    return abs(p.shift) / FULL_STRENGTH * SHIFT_LONG_EDGE_SHARE_AT_FULL_STRENGTH * core_px_per_pt();
}

fn shifted_along(src: texture_2d<f32>, px: vec2i, along: vec2i, p: Params) -> f32 {
    let grows = p.shift > 0.0;
    let reach = shift_px(p);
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
