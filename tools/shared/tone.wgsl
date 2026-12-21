#include "shared/light.wgsl"

const HIGHLIGHTS_STOPS = 1.5;
const SHADOWS_STOPS = 2.0;
const WHITES_STOPS = 1.0;
const BLACKS_STOPS = 1.0;

fn brighter_than(ev: f32, none: f32, full: f32) -> f32 { return smoothstep(none, full, ev); }
fn darker_than(ev: f32, none: f32, full: f32) -> f32 { return 1.0 - smoothstep(full, none, ev); }

fn highlights_then_shadows_stops(base: f32, highlights: f32, shadows: f32) -> f32 {
    var ev = base;
    ev += highlights / 100.0 * HIGHLIGHTS_STOPS * brighter_than(ev, -0.5, 3.5);
    ev += shadows / 100.0 * SHADOWS_STOPS * darker_than(ev, 0.0, -5.0);
    return ev - base;
}

fn apply_whites_blacks_then_contrast(px: vec4f, whites: f32, blacks: f32, contrast: f32) -> vec4f {
    if (whites == 0.0 && blacks == 0.0 && contrast == 0.0) { return px; }
    let before = light_ev(px.rgb);
    var ev = before;
    ev += whites / 100.0 * WHITES_STOPS * brighter_than(ev, 1.0, 4.0);
    ev += blacks / 100.0 * BLACKS_STOPS * darker_than(ev, -2.0, -6.0);
    ev *= 1.0 + contrast / 200.0;
    return vec4f(px.rgb * exp2(ev - before), px.a);
}
