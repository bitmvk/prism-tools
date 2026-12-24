#include "shared/color_selection.wgsl"

const HUE_DEGREES_AT_FULL_TOLERANCE = 90.0;
const HUE_SHARE_OF_A_CHROMATICITY_APART = 0.3;
const WHOLE_SHARE_OF_THE_TOLERANCE = 0.5;
const FAINTEST_CHROMATICITY_PICKED = 0.005;
const CHROMATICITY_ALWAYS_COVERED_WHOLE = 0.06;
const SHARE_OF_THE_PICKED_CHROMATICITY_COVERED_WHOLE = 0.75;
const SHARE_OF_THE_WHOLE_CHROMATICITY_NOT_COVERED = 1.0 / 3.0;

fn share_of_a_strength_beside_the_picked(strength: f32, picked: f32) -> f32 {
    let near_the_picked = max(picked, FAINTEST_CHROMATICITY_PICKED) * SHARE_OF_THE_PICKED_CHROMATICITY_COVERED_WHOLE;
    let whole = min(near_the_picked, CHROMATICITY_ALWAYS_COVERED_WHOLE);
    return smoothstep(whole * SHARE_OF_THE_WHOLE_CHROMATICITY_NOT_COVERED, whole, strength);
}

fn share_of_the_picked_color(selected: vec2f, color: vec3f, tolerance_percent: f32) -> f32 {
    let picked = selection_of(core_to_oklab(color)).chromaticity;
    let strength = length(selected);
    let hue_apart = hue_degrees_apart(hue_degrees(selected), hue_degrees(picked)) / HUE_DEGREES_AT_FULL_TOLERANCE;
    let strength_apart = (strength - length(picked)) * HUE_SHARE_OF_A_CHROMATICITY_APART;
    let furthest = tolerance_percent / 100.0;
    let within = 1.0 - smoothstep(furthest * WHOLE_SHARE_OF_THE_TOLERANCE, furthest, length(vec2f(hue_apart, strength_apart)));
    return within * share_of_a_strength_beside_the_picked(strength, length(picked));
}
