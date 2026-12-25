#include "common.wgsl"
#include "shared/channels.wgsl"

const CELLS_EACH_SIDE = 2;
const SIGMA_CELLS = 1.0;
const FARTHEST_CELL_PX = 48.0;
const RIDGE_PER_SQUARED_MEAN_LUMINANCE = 1e-3;
const RIDGE_IN_THE_DARK = 1e-8;
const SMALLEST_PIVOT_PER_RIDGE = 1e-3;

struct Cell { centre_px: vec2f, guide: vec3f, mask: f32 }

fn tile_px_of(global_px: vec2i) -> vec2i { return global_px - core_origin(); }

fn bilinear_cell_guide(cell_guide: texture_2d<f32>, at_global_px: vec2f) -> vec3f {
    let p = at_global_px - 0.5;
    let i = tile_px_of(vec2i(floor(p)));
    let f = p - floor(p);
    let a = mix(core_load(cell_guide, i).rgb, core_load(cell_guide, i + vec2i(1, 0)).rgb, f.x);
    let b = mix(core_load(cell_guide, i + vec2i(0, 1)).rgb, core_load(cell_guide, i + vec2i(1, 1)).rgb, f.x);
    return mix(a, b, f.y);
}

fn texel_cell(cell_guide: texture_2d<f32>, texel: vec2i) -> Cell {
    let centre = (vec2f(texel) + 0.5) / mask_texels() * core_frame_size() * core_px_per_pt();
    return Cell(centre, bilinear_cell_guide(cell_guide, centre), blob_bitmap_load(texel).r);
}

fn pixel_cell(guide: texture_2d<f32>, cell_mask: texture_2d<f32>, global_px: vec2i) -> Cell {
    let px = tile_px_of(global_px);
    return Cell(vec2f(global_px) + 0.5, core_load(guide, px).rgb, core_load(cell_mask, px).r);
}

struct Moments { weight: f32, guide: vec3f, mask: f32, guide_mask: vec3f, square: vec3f, cross: vec3f }

fn with_cell(m: Moments, c: Cell, w: f32, origin: vec3f) -> Moments {
    let g = c.guide - origin;
    return Moments(
        m.weight + w,
        m.guide + w * g,
        m.mask + w * c.mask,
        m.guide_mask + w * c.mask * g,
        m.square + w * g * g,
        m.cross + w * vec3f(g.x * g.y, g.x * g.z, g.y * g.z),
    );
}

fn moments_around(guide: texture_2d<f32>, cell_guide: texture_2d<f32>, cell_mask: texture_2d<f32>, px: vec2i, origin: vec3f) -> Moments {
    let here = vec2f(px + core_origin()) + 0.5;
    let texels = cells_are_texels();
    let at_cell = select(here - 0.5, here / core_px_per_pt() / core_frame_size() * mask_texels() - 0.5, texels);
    let nearest = vec2i(round(at_cell));
    let inv_two_sigma2 = 1.0 / (2.0 * SIGMA_CELLS * SIGMA_CELLS);
    var m = Moments(0.0, vec3f(0.0), 0.0, vec3f(0.0), vec3f(0.0), vec3f(0.0));
    for (var j = -CELLS_EACH_SIDE; j <= CELLS_EACH_SIDE; j++) {
        for (var i = -CELLS_EACH_SIDE; i <= CELLS_EACH_SIDE; i++) {
            let at = nearest + vec2i(i, j);
            var c: Cell;
            if (texels) { c = texel_cell(cell_guide, at); } else { c = pixel_cell(guide, cell_mask, at); }
            if (any(abs(c.centre_px - here) > vec2f(FARTHEST_CELL_PX))) { continue; }
            let away = vec2f(at) - at_cell;
            m = with_cell(m, c, exp(-dot(away, away) * inv_two_sigma2), origin);
        }
    }
    return m;
}

struct Spd { diagonal: vec3f, off: vec3f }

fn cholesky_solve(a: Spd, rhs: vec3f, smallest_pivot: f32) -> vec3f {
    let l00 = a.diagonal.x;
    if (!(l00 > smallest_pivot)) { return vec3f(0.0); }
    let r0 = sqrt(l00);
    let l10 = a.off.x / r0;
    let l20 = a.off.y / r0;
    let p1 = a.diagonal.y - l10 * l10;
    if (!(p1 > smallest_pivot)) { return vec3f(0.0); }
    let r1 = sqrt(p1);
    let l21 = (a.off.z - l20 * l10) / r1;
    let p2 = a.diagonal.z - l20 * l20 - l21 * l21;
    if (!(p2 > smallest_pivot)) { return vec3f(0.0); }
    let r2 = sqrt(p2);
    let y0 = rhs.x / r0;
    let y1 = (rhs.y - l10 * y0) / r1;
    let y2 = (rhs.z - l20 * y0 - l21 * y1) / r2;
    let x2 = y2 / r2;
    let x1 = (y1 - l21 * x2) / r1;
    let x0 = (y0 - l10 * x1 - l20 * x2) / r0;
    let x = vec3f(x0, x1, x2);
    return select(vec3f(0.0), x, all_numbers_below(LARGEST_HALF_FLOAT, x));
}

fn regressed_alpha(guide: texture_2d<f32>, cell_guide: texture_2d<f32>, cell_mask: texture_2d<f32>, px: vec2i) -> f32 {
    let origin = core_load(guide, px).rgb;
    let m = moments_around(guide, cell_guide, cell_mask, px, origin);
    if (!(m.weight > 0.0)) { return clamp(core_load(cell_mask, px).r, 0.0, 1.0); }
    let guide_mean = m.guide / m.weight;
    let mask_mean = m.mask / m.weight;
    let luminance = max(core_luminance(guide_mean + origin), 0.0);
    let ridge = RIDGE_PER_SQUARED_MEAN_LUMINANCE * luminance * luminance + RIDGE_IN_THE_DARK;
    let variance = max(m.square / m.weight - guide_mean * guide_mean, vec3f(0.0)) + ridge;
    let covariance = m.cross / m.weight - vec3f(guide_mean.x * guide_mean.y, guide_mean.x * guide_mean.z, guide_mean.y * guide_mean.z);
    let with_mask = m.guide_mask / m.weight - guide_mean * mask_mean;
    let slope = cholesky_solve(Spd(variance, covariance), with_mask, SMALLEST_PIVOT_PER_RIDGE * ridge);
    return clamp(mask_mean - dot(slope, guide_mean), 0.0, 1.0);
}

fn run(ctx: PassCtx, p: Params, guide: texture_2d<f32>, cell_guide: texture_2d<f32>, cell_mask: texture_2d<f32>) -> f32 {
    if (p.bitmap == 0u) { return 0.0; }
    return regressed_alpha(guide, cell_guide, cell_mask, ctx.px);
}
