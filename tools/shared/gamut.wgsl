#include "core/oklab.wgsl"
#include "shared/rec2020.wgsl"

const GAMUT_SHARE_LEFT_UNTOUCHED = 0.8;
const GAMUT_EDGE_BISECTIONS = 8;
const DARKEST_LIGHTNESS_WITH_A_GAMUT = 1e-4;

fn lowest_channel(rgb: vec3f) -> f32 { return min(rgb.r, min(rgb.g, rgb.b)); }
fn highest_channel(rgb: vec3f) -> f32 { return max(rgb.r, max(rgb.g, rgb.b)); }

fn eased_below(limit: f32, knee: f32, value: f32) -> f32 {
    let over = value - knee;
    if (over <= 0.0) { return value; }
    let room = limit - knee;
    if (room <= 0.0) { return limit; }
    return knee + room * over / (room + over);
}

fn lowest_channel_at_unit_lightness(chromaticity: vec2f) -> f32 {
    return lowest_channel(rec2020_from_working(core_from_oklab(vec3f(1.0, chromaticity))));
}

fn share_of_gamut_used_past_the_untouched(chromaticity: vec2f) -> f32 {
    var inside = 0.0;
    var outside = 1.0 / GAMUT_SHARE_LEFT_UNTOUCHED;
    var lowest_inside = 1.0;
    var lowest_outside = lowest_channel_at_unit_lightness(chromaticity * outside);
    if (lowest_outside >= 0.0) { return GAMUT_SHARE_LEFT_UNTOUCHED; }
    for (var i = 0; i < GAMUT_EDGE_BISECTIONS; i++) {
        let middle = (inside + outside) * 0.5;
        let lowest = lowest_channel_at_unit_lightness(chromaticity * middle);
        if (lowest >= 0.0) {
            inside = middle;
            lowest_inside = lowest;
        } else {
            outside = middle;
            lowest_outside = lowest;
        }
    }
    let edge = mix(inside, outside, lowest_inside / (lowest_inside - lowest_outside));
    return 1.0 / edge;
}

fn no_more_colourful_than(source: vec3f, graded: vec3f) -> vec3f {
    let chroma = length(graded.yz);
    let most = length(source.yz);
    if (chroma <= most) { return graded; }
    return vec3f(graded.x, graded.yz * (most / chroma));
}

fn oklab_no_further_outside_the_gamut(graded: vec3f, source: vec3f) -> vec3f {
    if (min(graded.x, source.x) <= DARKEST_LIGHTNESS_WITH_A_GAMUT) { return no_more_colourful_than(source, graded); }
    let used = share_of_gamut_used_past_the_untouched(graded.yz / graded.x);
    if (used <= GAMUT_SHARE_LEFT_UNTOUCHED) { return graded; }
    let used_by_source = share_of_gamut_used_past_the_untouched(source.yz / source.x);
    let kept = eased_below(max(used_by_source, 1.0), used_by_source, used);
    return vec3f(graded.x, graded.yz * (kept / used));
}
