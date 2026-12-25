#include "shared/light.wgsl"

const STOPS_AT_FULL_AMOUNT: f32 = 2.0;
const STOPS_FROM_GREY_TO_WHITE: f32 = 2.4739312;
const DARKEST_LIGHT: f32 = 1e-6;
const NARROWEST_FEATHER_PX: f32 = 1.5;
const MIDPOINT_NEAREST_THE_CENTRE: f32 = 0.45;
const MIDPOINT_NEAREST_THE_CORNERS: f32 = 0.95;

fn quintic_step(x: f32) -> f32 {
    let t = saturate(x);
    return t * t * t * (t * (6.0 * t - 15.0) + 10.0);
}

fn squarer_length(v: vec2f, squareness: f32) -> f32 {
    let exponent = exp2(1.0 + 2.0 * squareness);
    let powered = pow(v, vec2f(exponent));
    return pow(powered.x + powered.y, 1.0 / exponent);
}

fn radius_one_at_the_corners(pos: vec2f, frame: vec2f, roundness: f32) -> f32 {
    let from_centre = abs(pos / frame * 2.0 - 1.0);
    if (roundness >= 0.0) {
        let axes = mix(vec2f(1.0), frame / max(frame.x, frame.y), roundness);
        return length(from_centre * axes) / length(axes);
    }
    return squarer_length(from_centre, -roundness) / squarer_length(vec2f(1.0), -roundness);
}

fn weight_one_at_the_corners(radius: f32, frame: vec2f, p: Params) -> f32 {
    let middle = mix(MIDPOINT_NEAREST_THE_CENTRE, MIDPOINT_NEAREST_THE_CORNERS, p.midpoint / 100.0);
    let feather = p.feather / 100.0;
    let shorter_half_px = min(frame.x, frame.y) * 0.5 * core_px_per_pt();
    let narrowest = NARROWEST_FEATHER_PX / shorter_half_px;
    let feathered = middle * feather * (0.25 + 0.75 * feather);
    let half_width = min(max(feathered, narrowest), middle);
    let start = middle - half_width;
    let at_the_corners = quintic_step((1.0 - start) / (2.0 * half_width));
    return quintic_step((radius - start) / (2.0 * half_width)) / at_the_corners;
}

fn darkening(stops: f32, brightest: f32, highlights_kept: f32) -> f32 {
    let stops_over_grey = log2(max(brightest, DARKEST_LIGHT) / LIGHT_OF_MIDDLE_GREY);
    let kept = highlights_kept * smoothstep(0.0, STOPS_FROM_GREY_TO_WHITE, stops_over_grey);
    return exp2(stops * (1.0 - kept));
}

fn brightening(stops: f32, brightest: f32, highlights_kept: f32) -> f32 {
    let gain = exp2(stops);
    var gain_up_to_white = 1.0;
    if (brightest < 1.0) { gain_up_to_white = gain / (1.0 + (gain - 1.0) * max(brightest, 0.0)); }
    return mix(gain, gain_up_to_white, highlights_kept);
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    let radius = radius_one_at_the_corners(ctx.pos, ctx.frame, p.roundness / 100.0);
    let stops = p.amount / 100.0 * STOPS_AT_FULL_AMOUNT * weight_one_at_the_corners(radius, ctx.frame, p);
    if (stops == 0.0) { return px; }
    let brightest = highest_channel(px.rgb);
    let highlights_kept = p.highlights / 100.0;
    if (stops < 0.0) { return vec4f(px.rgb * darkening(stops, brightest, highlights_kept), px.a); }
    return vec4f(px.rgb * brightening(stops, brightest, highlights_kept), px.a);
}
