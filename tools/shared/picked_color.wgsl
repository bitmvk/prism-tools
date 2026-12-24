#include "shared/color_selection.wgsl"

const HUE_DEGREES_AT_FULL_TOLERANCE = 90.0;
const HUE_SHARE_OF_A_CHROMATICITY_APART = 0.3;
const WHOLE_SHARE_OF_THE_TOLERANCE = 0.5;
const GREYEST_CHROMATICITY_PICKED = 0.02;
const CHROMATICITY_PICKED_WHOLE = 0.06;

fn share_of_the_picked_color(selected: vec2f, color: vec3f, tolerance_percent: f32) -> f32 {
    let picked = selection_of(core_to_oklab(color)).chromaticity;
    let strength = length(selected);
    let hue_apart = hue_degrees_apart(hue_degrees(selected), hue_degrees(picked)) / HUE_DEGREES_AT_FULL_TOLERANCE;
    let strength_apart = (strength - length(picked)) * HUE_SHARE_OF_A_CHROMATICITY_APART;
    let furthest = tolerance_percent / 100.0;
    let within = 1.0 - smoothstep(furthest * WHOLE_SHARE_OF_THE_TOLERANCE, furthest, length(vec2f(hue_apart, strength_apart)));
    return within * smoothstep(GREYEST_CHROMATICITY_PICKED, CHROMATICITY_PICKED_WHOLE, strength);
}
