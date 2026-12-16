const SHRINK: i32 = 8;
const MAX_FULL_SIZE_TAPS: i32 = 64;
const SIGMAS_PER_TAP_SPAN: f32 = 3.0;
const TINY_SIGMA: f32 = 0.01;
const SHRINK_AND_ENLARGE_VARIANCE: f32 = 16.0;

fn sigma_of(p: Params) -> f32 {
    return max(p.radius, TINY_SIGMA);
}

fn small_sigma_of(p: Params) -> f32 {
    let s = sigma_of(p);
    return sqrt(max(s * s - SHRINK_AND_ENLARGE_VARIANCE, 1.0)) / f32(SHRINK);
}

fn taps_each_side(sigma: f32) -> i32 {
    return i32(ceil(sigma * SIGMAS_PER_TAP_SPAN));
}

fn blurs_at_full_size(p: Params) -> bool {
    return taps_each_side(sigma_of(p)) <= MAX_FULL_SIZE_TAPS;
}

fn gaussian_1d(src: texture_2d<f32>, px: vec2i, dir: vec2i, sigma: f32) -> vec3f {
    let inv_two_sigma2 = 1.0 / (2.0 * sigma * sigma);
    var acc = core_load(src, px).rgb;
    var ws = 1.0;
    for (var i = 1; i <= taps_each_side(sigma); i++) {
        let w = exp(-f32(i * i) * inv_two_sigma2);
        acc += (core_load(src, px + dir * i).rgb + core_load(src, px - dir * i).rgb) * w;
        ws += 2.0 * w;
    }
    return acc / ws;
}

fn enlarged(small: texture_2d<f32>, px: vec2i) -> vec3f {
    let p = (vec2f(px) + 0.5) / f32(SHRINK) - 0.5;
    let i = vec2i(floor(p));
    let f = p - floor(p);
    let a = mix(core_load(small, i), core_load(small, i + vec2i(1, 0)), f.x);
    let b = mix(core_load(small, i + vec2i(0, 1)), core_load(small, i + vec2i(1, 1)), f.x);
    return mix(a, b, f.y).rgb;
}
