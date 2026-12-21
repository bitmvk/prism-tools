#include "core/falloff.wgsl"
#include "core/oklab.wgsl"

const NARROWEST_EDGE_RENDER_PX = 1.0;
const MOST_FLOW_WITH_A_FINITE_DEPTH = 0.99999;
const BRIGHTER_THAN_ANY_SCENE = 65504.0;
const SEED_TAP_COUNT = 5;
const SEED_TAPS = array<vec2i, SEED_TAP_COUNT>(vec2i(0, 0), vec2i(-1, -1), vec2i(1, -1), vec2i(-1, 1), vec2i(1, 1));
const OKLAB_DISTANCE_LEFT_UNPAINTED = 0.12;
const LIGHTNESS_SHARE_OF_LIKENESS = 0.5;

struct Falloff { inner: f32, outer: f32, flow: f32 }

fn falloff_of(dab: CoreDab) -> Falloff {
    let radius_px = max(dab.radius * core_px_per_pt(), 1e-6);
    let hardness = clamp(dab.hardness, 0.0, 1.0);
    let middle = 0.5 * (1.0 + hardness);
    let half_width = 0.5 * max(1.0 - hardness, NARROWEST_EDGE_RENDER_PX / radius_px);
    return Falloff(middle - half_width, middle + half_width, clamp(dab.flow, 0.0, MOST_FLOW_WITH_A_FINITE_DEPTH));
}

fn optical_depth(f: Falloff, radii_from_the_stroke: f32) -> f32 {
    let coverage = f.flow * (1.0 - core_smootherstep(f.inner, f.outer, radii_from_the_stroke));
    return -log(1.0 - coverage);
}

fn depth_past_the_end(f: Falloff, along_past_end: f32, across: f32) -> f32 {
    if (along_past_end <= 0.0) { return 0.0; }
    return optical_depth(f, length(vec2f(along_past_end, across))) - optical_depth(f, across);
}

fn depth_added_by(dab: CoreDab, pos: vec2f) -> f32 {
    let f = falloff_of(dab);
    let r = max(dab.radius, 1e-6);
    let growth = (dab.pos - dab.grown_from) / r;
    let grown_by = length(growth);
    let to_pos = (pos - dab.pos) / r;
    if (grown_by == 0.0) { return optical_depth(f, length(to_pos)); }
    let along = growth / grown_by;
    let along_past_end = dot(to_pos, along);
    let across = abs(along.x * to_pos.y - along.y * to_pos.x);
    let to_segment = length(vec2f(max(along_past_end, 0.0) + min(along_past_end + grown_by, 0.0), across));
    if (to_segment >= f.outer) { return 0.0; }
    return depth_past_the_end(f, along_past_end, across) - depth_past_the_end(f, along_past_end + grown_by, across);
}

fn image_oklab(px: vec2i) -> vec3f {
    let rgb = core_load(core_input, px).rgb;
    let finite = all(rgb == rgb) && all(abs(rgb) < vec3f(BRIGHTER_THAN_ANY_SCENE));
    return select(vec3f(0.0), core_to_oklab(max(rgb, vec3f(0.0))), finite);
}

fn image_under_dab(dab: CoreDab, p: Params) -> vec4f {
    let centre = vec2i(floor(core_pos_to_px(dab.pos)));
    var sum = vec3f(0.0);
    for (var i = 0; i < SEED_TAP_COUNT; i++) { sum += image_oklab(centre + SEED_TAPS[i]); }
    return vec4f(sum / f32(SEED_TAP_COUNT), 1.0);
}

fn likeness(a: vec3f, b: vec3f) -> f32 {
    let apart = (a - b) * vec3f(LIGHTNESS_SHARE_OF_LIKENESS, 1.0, 1.0);
    return core_fade_out(length(apart) / OKLAB_DISTANCE_LEFT_UNPAINTED);
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> f32 {
    var c = core_dab_base();
    let follows_the_image = p.auto_mask != 0u;
    let here = select(vec3f(0.0), image_oklab(ctx.px), follows_the_image);
    for (var i = 0u; i < p.strokes.count; i++) {
        let dab = core_dab(p.strokes, i);
        var depth = depth_added_by(dab, ctx.pos);
        if (follows_the_image && depth > 0.0) { depth *= likeness(here, core_image_under_dab(i).rgb); }
        let transmitted = exp(-depth);
        if (dab.erase > 0.5) { c = c * transmitted; } else { c = 1.0 - (1.0 - c) * transmitted; }
    }
    return clamp(c, 0.0, 1.0);
}
