#include "core/oklab.wgsl"

const SIGMA_PER_RADIUS = 0.5;
const CUTOFF_SIGMAS = 3.0;
const SIGMAS_PER_COARSE_STEP = 4.0;
const COARSEST_STEP = 8;
const FINEST_GUIDED_STEP = 4;
const NARROWEST_COARSE_SIGMA = 0.5;
const GUIDED_EPS = 1e-3;
const BRIGHTER_THAN_ANY_SCENE = 1e30;

fn sigma() -> f32 { return max(params.radius * SIGMA_PER_RADIUS, 0.01); }
fn taps(s: f32) -> i32 { return i32(ceil(s * CUTOFF_SIGMAS)); }
fn edge_aware() -> bool { return params.edge_aware != 0u; }

fn coarse_step_from(finest: i32) -> i32 {
    var step = COARSEST_STEP;
    while (step > finest && sigma() < SIGMAS_PER_COARSE_STEP * f32(step)) { step = step / 2; }
    return step;
}

fn plain_step() -> i32 { return coarse_step_from(1); }
fn guided_step() -> i32 { return coarse_step_from(FINEST_GUIDED_STEP); }
fn blurs_at_full_size() -> bool { return !edge_aware() && plain_step() == 1; }

fn coarse_sigma(step: i32) -> f32 {
    let f = f32(step);
    let box_variance = (f * f - 1.0) / 12.0;
    let spline_variance = f * f / 3.0;
    let passes = select(1.0, 2.0, edge_aware());
    let rest = (sigma() * sigma() - box_variance - spline_variance) / passes;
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

fn coarse_load(t: texture_2d<f32>, grid: CoarseGrid, texel: vec2i) -> vec4f {
    let last = min(grid.texels, vec2i(textureDimensions(t))) - 1;
    return textureLoad(t, clamp(texel, vec2i(0), last), 0);
}

fn coarse_gaussian(t: texture_2d<f32>, grid: CoarseGrid, texel: vec2i, dir: vec2i) -> vec4f {
    let s = coarse_sigma(grid.step);
    let inv_two_sigma2 = 1.0 / (2.0 * s * s);
    var acc = coarse_load(t, grid, texel);
    var ws = 1.0;
    for (var i = 1; i <= taps(s); i++) {
        let w = exp(-f32(i * i) * inv_two_sigma2);
        acc += (coarse_load(t, grid, texel + dir * i) + coarse_load(t, grid, texel - dir * i)) * w;
        ws += 2.0 * w;
    }
    return acc / ws;
}

fn full_size_gaussian(src: texture_2d<f32>, px: vec2i, dir: vec2i) -> f32 {
    let s = sigma();
    let inv_two_sigma2 = 1.0 / (2.0 * s * s);
    var acc = core_load(src, px).r;
    var ws = 1.0;
    for (var i = 1; i <= taps(s); i++) {
        let w = exp(-f32(i * i) * inv_two_sigma2);
        acc += (core_load(src, px + dir * i).r + core_load(src, px - dir * i).r) * w;
        ws += 2.0 * w;
    }
    return acc / ws;
}

fn cubic_b_spline_weights(t: f32) -> vec4f {
    let u = 1.0 - t;
    let t2 = t * t;
    let t3 = t2 * t;
    return vec4f(u * u * u, 3.0 * t3 - 6.0 * t2 + 4.0, -3.0 * t3 + 3.0 * t2 + 3.0 * t + 1.0, t3) / 6.0;
}

fn upsampled(t: texture_2d<f32>, grid: CoarseGrid, px: vec2i) -> vec4f {
    let global = vec2f(px + core_origin()) + 0.5;
    let at = global / f32(grid.step) - 0.5 - vec2f(grid.first);
    let base = vec2i(floor(at));
    let wx = cubic_b_spline_weights(at.x - floor(at.x));
    let wy = cubic_b_spline_weights(at.y - floor(at.y));
    var acc = vec4f(0.0);
    for (var j = 0; j < 4; j++) {
        var row = vec4f(0.0);
        for (var i = 0; i < 4; i++) {
            row += wx[i] * coarse_load(t, grid, base + vec2i(i - 1, j - 1));
        }
        acc += wy[j] * row;
    }
    return acc;
}

fn guide_lightness(px: vec2i) -> f32 {
    let rgb = core_load(core_input, px).rgb;
    let finite = all(rgb == rgb) && all(abs(rgb) < vec3f(BRIGHTER_THAN_ANY_SCENE));
    return select(0.0, core_to_oklab(rgb).x, finite);
}
