#include "core/oklab.wgsl"
#include "shared/gamut.wgsl"

const LIGHTNESS_OF_MIDDLE_GREY = 0.5646216;
const DARKEST_GRADED_LIGHTNESS = 1e-4;
const STOPS_PER_LIGHTNESS_OCTAVE = 3.0;
const ZONE_EDGE_STOPS_FROM_MIDDLE_GREY = 1.5;
const ZONE_SOFTNESS_STOPS_AT_HALF_BLENDING = 0.8;
const BALANCE_STOPS_PER_UNIT = 0.02;
const CHROMA_OF_A_FULL_TINT_AT_MIDDLE_GREY = 0.1;
const STOPS_OF_FULL_LUMINANCE = 1.25;
const MOST_ZONE_STOPS_PER_SOFTNESS_WITHOUT_INVERTING_TONES = 1.6;

struct ZoneShares { shadows: f32, midtones: f32, highlights: f32 }

fn zone_shares(stops_from_middle_grey: f32, softness: f32) -> ZoneShares {
    let edge = ZONE_EDGE_STOPS_FROM_MIDDLE_GREY;
    let shadows = 1.0 / (1.0 + exp((stops_from_middle_grey + edge) / softness));
    let highlights = 1.0 / (1.0 + exp((edge - stops_from_middle_grey) / softness));
    return ZoneShares(shadows, 1.0 - shadows - highlights, highlights);
}

fn tint_strength_fading_to_black(lightness: f32) -> f32 {
    let x = lightness / LIGHTNESS_OF_MIDDLE_GREY;
    return CHROMA_OF_A_FULL_TINT_AT_MIDDLE_GREY * x * inverseSqrt(0.5 + 0.5 * x * x);
}

fn luminance_stops(zones: ZoneShares, softness: f32, p: Params) -> f32 {
    let zone_stops = min(STOPS_OF_FULL_LUMINANCE, MOST_ZONE_STOPS_PER_SOFTNESS_WITHOUT_INVERTING_TONES * softness);
    let zone_luminance = zones.shadows * p.shadows.lum + zones.midtones * p.midtones.lum + zones.highlights * p.highlights.lum;
    return zone_stops * zone_luminance + STOPS_OF_FULL_LUMINANCE * p.global.lum;
}

fn has_a_tint(p: Params) -> bool {
    return p.shadows.sat != 0.0 || p.midtones.sat != 0.0 || p.highlights.sat != 0.0 || p.global.sat != 0.0;
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    let lab = core_to_oklab(px.rgb);
    let lightness = max(lab.x, DARKEST_GRADED_LIGHTNESS);
    let stops_from_middle_grey = STOPS_PER_LIGHTNESS_OCTAVE * log2(lightness / LIGHTNESS_OF_MIDDLE_GREY);
    let softness = ZONE_SOFTNESS_STOPS_AT_HALF_BLENDING * exp2((p.blending - 50.0) / 50.0);
    let zones = zone_shares(stops_from_middle_grey + p.balance * BALANCE_STOPS_PER_UNIT, softness);
    let exposure = exp2(luminance_stops(zones, softness, p));
    if (!has_a_tint(p) || lab.x <= DARKEST_GRADED_LIGHTNESS) { return vec4f(px.rgb * exposure, px.a); }
    let tint = zones.shadows * p.shadows.tint + zones.midtones * p.midtones.tint
        + zones.highlights * p.highlights.tint + p.global.tint;
    let tinted = vec3f(lab.x, lab.yz + tint * tint_strength_fading_to_black(lab.x));
    let held = oklab_no_further_outside_the_gamut(tinted, lab);
    return vec4f(core_from_oklab(held) * exposure, px.a);
}
