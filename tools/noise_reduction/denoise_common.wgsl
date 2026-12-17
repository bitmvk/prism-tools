const LUMA_RANGE_AT_FULL: f32 = 0.12;
const CHROMA_RANGE_AT_FULL: f32 = 0.2;
const CHROMA_EDGE_RANGE: f32 = 0.1;
const CHROMA_RADIUS_PER_LUMA_RADIUS: f32 = 4.0;
const SIGMAS_PER_TAP_SPAN: f32 = 3.0;
const MAX_TAPS_EACH_SIDE: i32 = 48;
const TINY_SIGMA: f32 = 1e-4;

struct Split {
    luma: f32,
    chroma: vec3f,
}

fn stabilised(v: vec3f) -> vec3f {
    return sign(v) * sqrt(abs(v));
}

fn destabilised(v: vec3f) -> vec3f {
    return sign(v) * v * v;
}

fn split(rgb: vec3f) -> Split {
    let s = stabilised(rgb);
    let luma = core_luminance(s);
    return Split(luma, s - vec3f(luma));
}

fn packed(s: Split) -> vec4f {
    return vec4f(s.luma, s.chroma);
}

fn unpacked(v: vec4f) -> Split {
    return Split(v.x, v.yzw);
}

fn gauss(d2: f32, sigma: f32) -> f32 {
    return exp(-d2 / (2.0 * sigma * sigma));
}

struct Accum {
    luma: f32,
    luma_w: f32,
    chroma: vec3f,
    chroma_w: f32,
}

fn accum_start(c: Split) -> Accum {
    return Accum(c.luma, 1.0, c.chroma, 1.0);
}

fn accum_tap(a: Accum, c: Split, n: Split, dist: f32, p: Params) -> Accum {
    var out = a;
    let luma_sigma = max(p.radius, 0.3);
    let chroma_sigma = luma_sigma * CHROMA_RADIUS_PER_LUMA_RADIUS;
    let dl = n.luma - c.luma;
    if (p.luminance > 0.0) {
        let range = max(p.luminance / 100.0 * LUMA_RANGE_AT_FULL, TINY_SIGMA);
        let w = gauss(dist * dist, luma_sigma) * gauss(dl * dl, range);
        out.luma += n.luma * w;
        out.luma_w += w;
    }
    if (p.color > 0.0) {
        let range = max(p.color / 100.0 * CHROMA_RANGE_AT_FULL, TINY_SIGMA);
        let dc = n.chroma - c.chroma;
        let w = gauss(dist * dist, chroma_sigma) * gauss(dot(dc, dc), range) * gauss(dl * dl, CHROMA_EDGE_RANGE);
        out.chroma += n.chroma * w;
        out.chroma_w += w;
    }
    return out;
}

fn accum_result(a: Accum) -> Split {
    return Split(a.luma / a.luma_w, a.chroma / a.chroma_w);
}

fn taps_each_side(p: Params) -> i32 {
    let widest = max(p.radius, 0.3) * CHROMA_RADIUS_PER_LUMA_RADIUS * SIGMAS_PER_TAP_SPAN;
    return min(i32(ceil(widest)), MAX_TAPS_EACH_SIDE);
}
