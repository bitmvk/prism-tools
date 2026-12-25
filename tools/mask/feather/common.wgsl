#include "core/oklab.wgsl"
#include "shared/channels.wgsl"
#include "shared/clamped_gaussian.wgsl"
#include "shared/spline.wgsl"

const NARROWEST_SIGMA = 0.01;
const NARROWEST_COARSE_SIGMA = 0.5;
const GUIDED_EPS = 1e-3;
const LARGEST_NUMBER_WITH_A_LIGHTNESS = 1e30;

fn sigma(p: Params) -> f32 { return max(p.radius * SIGMA_PER_RADIUS, NARROWEST_SIGMA); }
fn edge_aware(p: Params) -> bool { return p.edge_aware != 0u; }

fn coarse_step_from(finest: i32, p: Params) -> i32 {
    var step = i32(COARSEST_STEP);
    while (step > finest && sigma(p) < SIGMAS_PER_COARSE_STEP * f32(step)) { step = step / 2; }
    return step;
}

fn plain_step(p: Params) -> i32 { return coarse_step_from(1, p); }
fn guided_step(p: Params) -> i32 { return coarse_step_from(i32(FINEST_GUIDED_STEP), p); }
fn blurs_at_full_size(p: Params) -> bool { return !edge_aware(p) && plain_step(p) == 1; }
fn blurs_coarsely(p: Params) -> bool { return !edge_aware(p) && plain_step(p) != 1; }

fn coarse_sigma(step: i32, p: Params) -> f32 {
    let f = f32(step);
    let box_variance = (f * f - 1.0) / 12.0;
    let spline_variance = f * f / 3.0;
    let passes = select(1.0, 2.0, edge_aware(p));
    let rest = (sigma(p) * sigma(p) - box_variance - spline_variance) / passes;
    return max(sqrt(max(rest, 0.0)) / f, NARROWEST_COARSE_SIGMA);
}

fn floor_div(a: vec2i, b: i32) -> vec2i {
    let q = a / b;
    return q - select(vec2i(0), vec2i(1), (a % b != vec2i(0)) & (a < vec2i(0)));
}

struct CoarseGrid { step: i32, first: vec2i, texels: vec2i }

fn coarse_grid(step: i32) -> CoarseGrid {
    let origin = core_origin();
    let last = origin + vec2i(textureDimensions(core_input)) - 1;
    let first = floor_div(origin, step);
    return CoarseGrid(step, first, floor_div(last, step) - first + 1);
}

fn local_px_of_coarse(grid: CoarseGrid, texel: vec2i) -> vec2i {
    return (texel + grid.first) * grid.step - core_origin();
}

fn last_texel(grid: CoarseGrid, t: texture_2d<f32>) -> vec2i {
    return min(grid.texels, vec2i(textureDimensions(t))) - 1;
}

fn coarse_gaussian(t: texture_2d<f32>, grid: CoarseGrid, texel: vec2i, along: vec2i, p: Params) -> vec4f {
    return gaussian_up_to_texel(last_texel(grid, t), t, texel, along, coarse_sigma(grid.step, p), CUTOFF_SIGMAS);
}

fn full_size_gaussian(t: texture_2d<f32>, px: vec2i, along: vec2i, p: Params) -> f32 {
    return clamped_gaussian(t, px, along, sigma(p), CUTOFF_SIGMAS).r;
}

fn upsampled(t: texture_2d<f32>, grid: CoarseGrid, px: vec2i) -> vec4f {
    let global = vec2f(px + core_origin()) + 0.5;
    let at = global / f32(grid.step) - 0.5 - vec2f(grid.first);
    let base = vec2i(floor(at));
    let across = cubic_spline_weights(at.x - floor(at.x));
    let down = cubic_spline_weights(at.y - floor(at.y));
    let last = last_texel(grid, t);
    var sum = vec4f(0.0);
    for (var y = 0; y < 4; y++) {
        var row = vec4f(0.0);
        for (var x = 0; x < 4; x++) {
            row += across[x] * textureLoad(t, clamp(base + vec2i(x - 1, y - 1), vec2i(0), last), 0);
        }
        sum += down[y] * row;
    }
    return sum;
}

fn guide_lightness(px: vec2i) -> f32 {
    let rgb = core_load(core_input, px).rgb;
    return select(0.0, core_to_oklab(rgb).x, all_numbers_below(LARGEST_NUMBER_WITH_A_LIGHTNESS, rgb));
}
