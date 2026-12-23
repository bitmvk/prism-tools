#include "core/oklab.wgsl"
#include "shared/gamut.wgsl"

const LIGHTNESS_OF_MIDDLE_GREY = 0.5646216;
const DARKEST_GRADED_LIGHTNESS = 1e-4;
const STOPS_PER_LIGHTNESS_OCTAVE = 3.0;
const ZONE_EDGE_STOPS_FROM_MIDDLE_GREY = 1.5;
const ZONE_SOFTNESS_STOPS_AT_HALF_BLENDING = 0.8;
const BALANCE_STOPS_PER_UNIT = 0.01;
const CHROMA_OF_A_FULL_TINT_AT_MIDDLE_GREY = 0.1;
const STOPS_OF_FULL_LUMINANCE = 1.25;
const MOST_ZONE_STOPS_PER_SOFTNESS_WITHOUT_INVERTING_TONES = 1.6;

struct ZoneShares { shadows: f32, midtones: f32, highlights: f32 }
struct Border { stops: f32, softness: f32 }

fn border(side: f32, balance: f32, blending: f32) -> Border {
    let stops = side * ZONE_EDGE_STOPS_FROM_MIDDLE_GREY + balance * BALANCE_STOPS_PER_UNIT;
    return Border(stops, ZONE_SOFTNESS_STOPS_AT_HALF_BLENDING * exp2((blending - 50.0) / 50.0));
}

fn share_above(border: Border, stops_from_middle_grey: f32) -> f32 {
    return 1.0 / (1.0 + exp((border.stops - stops_from_middle_grey) / border.softness));
}

fn zone_shares(stops_from_middle_grey: f32, dark: Border, light: Border) -> ZoneShares {
    let not_shadows = share_above(dark, stops_from_middle_grey);
    let highlights = min(share_above(light, stops_from_middle_grey), not_shadows);
    return ZoneShares(1.0 - not_shadows, not_shadows - highlights, highlights);
}

fn tint_strength_fading_to_black(lightness: f32) -> f32 {
    let x = lightness / LIGHTNESS_OF_MIDDLE_GREY;
    return CHROMA_OF_A_FULL_TINT_AT_MIDDLE_GREY * x * inverseSqrt(0.5 + 0.5 * x * x);
}

fn luminance_stops(zones: ZoneShares, sharpest_softness: f32, p: Params) -> f32 {
    let zone_stops = min(STOPS_OF_FULL_LUMINANCE, MOST_ZONE_STOPS_PER_SOFTNESS_WITHOUT_INVERTING_TONES * sharpest_softness);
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
    let dark = border(-1.0, p.shadow_balance, p.shadow_blending);
    let light = border(1.0, p.highlight_balance, p.highlight_blending);
    let zones = zone_shares(stops_from_middle_grey, dark, light);
    let exposure = exp2(luminance_stops(zones, min(dark.softness, light.softness), p));
    if (!has_a_tint(p) || lab.x <= DARKEST_GRADED_LIGHTNESS) { return vec4f(px.rgb * exposure, px.a); }
    let tint = zones.shadows * p.shadows.tint + zones.midtones * p.midtones.tint
        + zones.highlights * p.highlights.tint + p.global.tint;
    let tinted = vec3f(lab.x, lab.yz + tint * tint_strength_fading_to_black(lab.x));
    let held = oklab_no_further_outside_the_gamut(tinted, lab);
    return vec4f(core_from_oklab(held) * exposure, px.a);
}
