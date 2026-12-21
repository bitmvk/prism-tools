#include "core/oklab.wgsl"

const VIBRANCE_STOPS_AT_CHROMA_PER_LIGHTNESS = 0.31;
const VIBRANCE_SKIN_PROTECTION = 0.6;
const SKIN_HUE_DIRECTION = vec2f(0.6427876, 0.7660444);
const COSINE_OF_14_DEGREES = 0.9702957;
const COSINE_OF_38_DEGREES = 0.7880108;

fn likeness_to_skin(ab: vec2f, chroma_per_lightness: f32) -> f32 {
    let hue = smoothstep(COSINE_OF_38_DEGREES, COSINE_OF_14_DEGREES, dot(normalize(ab), SKIN_HUE_DIRECTION));
    let more_than_grey = smoothstep(0.02, 0.06, chroma_per_lightness);
    let less_than_vivid = 1.0 - smoothstep(0.22, 0.32, chroma_per_lightness);
    return hue * more_than_grey * less_than_vivid;
}

fn vibrance_gain(lab: vec3f, chroma: f32, vibrance: f32) -> f32 {
    if (lab.x <= 1e-6) { return 1.0; }
    let chroma_per_lightness = chroma / lab.x;
    var weight = 1.0 - smoothstep(0.0, VIBRANCE_STOPS_AT_CHROMA_PER_LIGHTNESS, chroma_per_lightness);
    if (vibrance > 0.0) {
        weight *= 1.0 - VIBRANCE_SKIN_PROTECTION * likeness_to_skin(lab.yz, chroma_per_lightness);
    }
    return 1.0 + vibrance / 100.0 * weight;
}

fn apply_presence(px: vec4f, vibrance: f32, saturation: f32) -> vec4f {
    if (vibrance == 0.0 && saturation == 0.0) { return px; }
    let lab = core_to_oklab(px.rgb);
    let chroma = length(lab.yz);
    if (chroma == 0.0) { return px; }
    let gain = vibrance_gain(lab, chroma, vibrance) * (1.0 + saturation / 100.0);
    return vec4f(core_from_oklab(vec3f(lab.x, lab.yz * gain)), px.a);
}
