#include "core/oklab.wgsl"
#include "core/srgb.wgsl"
#include "shared/channels.wgsl"
#include "shared/rec2020.wgsl"

const COLOR_MODE_FILM_LIKE = 0u;
const COLOR_MODE_LUMINANCE = 1u;

const ENCODED_PER_STOP_ABOVE_WHITE = 0.30469595;
const END_SLOPE_STEP = 0.0009765625;
const LARGEST_EXTRA_OF_A_STEEP_END = 0.3;
const DARKEST_LIGHT_WITH_A_RATIO = 1e-6;
const DARKEST_LIGHTNESS_WITH_A_RATIO = 1e-4;

const LARGEST_FINITE_LIGHT = 1e16;

fn encode_scene_light(light: f32) -> f32 {
    let bounded = clamp(light, -LARGEST_FINITE_LIGHT, LARGEST_FINITE_LIGHT);
    if (bounded <= 1.0) { return core_encode_srgb_f32(bounded); }
    return 1.0 + ENCODED_PER_STOP_ABOVE_WHITE * log2(bounded);
}

fn decode_scene_light(encoded: f32) -> f32 {
    if (encoded <= 1.0) { return core_decode_srgb_f32(encoded); }
    return exp2((encoded - 1.0) / ENCODED_PER_STOP_ABOVE_WHITE);
}

fn tail_beyond_an_end(distance: f32, end_slope: f32) -> f32 {
    let slope = max(end_slope, 0.0);
    if (slope <= 0.0) { return 0.0; }
    if (slope <= 1.0) { return slope * distance; }
    let extra = LARGEST_EXTRA_OF_A_STEEP_END;
    return distance + extra * (1.0 - exp(-(slope - 1.0) * distance / extra));
}

fn curve_with_tails(c: CoreCurve, x: f32) -> f32 {
    if (x > 1.0) {
        let white = core_curve(c, 1.0);
        let slope = (white - core_curve(c, 1.0 - END_SLOPE_STEP)) / END_SLOPE_STEP;
        return white + tail_beyond_an_end(x - 1.0, slope);
    }
    if (x < 0.0) {
        let black = core_curve(c, 0.0);
        let slope = (core_curve(c, END_SLOPE_STEP) - black) / END_SLOPE_STEP;
        return black - tail_beyond_an_end(-x, slope);
    }
    return core_curve(c, x);
}

fn curve_on_light(c: CoreCurve, light: f32) -> f32 {
    return decode_scene_light(curve_with_tails(c, encode_scene_light(light)));
}

fn per_channel(c: CoreCurve, rgb: vec3f) -> vec3f {
    return vec3f(curve_on_light(c, rgb.r), curve_on_light(c, rgb.g), curve_on_light(c, rgb.b));
}

fn film_like(c: CoreCurve, rgb: vec3f) -> vec3f {
    let lowest = lowest_channel(rgb);
    let highest = highest_channel(rgb);
    let new_lowest = curve_on_light(c, lowest);
    if (highest <= lowest) { return vec3f(new_lowest); }
    let share_of_range = (rgb - lowest) / (highest - lowest);
    return mix(vec3f(new_lowest), vec3f(curve_on_light(c, highest)), share_of_range);
}

fn by_luminance(c: CoreCurve, rgb: vec3f) -> vec3f {
    let light = max(rec2020_luminance(rgb), DARKEST_LIGHT_WITH_A_RATIO);
    let lifted_black = curve_on_light(c, 0.0);
    let gain = (curve_on_light(c, light) - lifted_black) / light;
    return rgb * gain + lifted_black;
}

fn master_curve(c: CoreCurve, rgb: vec3f, color_mode: u32) -> vec3f {
    switch color_mode {
        case COLOR_MODE_FILM_LIKE: { return film_like(c, rgb); }
        case COLOR_MODE_LUMINANCE: { return by_luminance(c, rgb); }
        default: { return per_channel(c, rgb); }
    }
}

fn luminance_curve(c: CoreCurve, lch: vec3f) -> vec3f {
    let lightness = curve_with_tails(c, lch.x);
    let darkening = clamp(lightness / max(lch.x, DARKEST_LIGHTNESS_WITH_A_RATIO), 0.0, 1.0);
    return vec3f(lightness, lch.y * darkening, lch.z);
}

fn hue_x_oklch_turns(lch: vec3f) -> f32 { return fract(lch.z / 360.0); }

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    let mastered = master_curve(p.master, rec2020_from_working(px.rgb), p.color_mode);
    var lch = luminance_curve(p.luminance, core_to_oklch(working_from_rec2020(vec3f(
        curve_on_light(p.red, mastered.r),
        curve_on_light(p.green, mastered.g),
        curve_on_light(p.blue, mastered.b),
    ))));

    let lum_sat = 2.0 * core_curve(p.lum_sat, clamp(lch.x, 0.0, 1.0));

    let hx = hue_x_oklch_turns(lch);
    let flat_neutral = 0.5;
    let hue_shift = (core_curve(p.hue_hue, hx) - flat_neutral) * 360.0;
    let hue_sat = 2.0 * core_curve(p.hue_sat, hx);
    let hue_lum = 2.0 * core_curve(p.hue_lum, hx);

    let chroma_weight = clamp(lch.y / 0.02, 0.0, 1.0);

    lch.z = fract((lch.z + hue_shift) / 360.0) * 360.0;
    lch.y = max(lch.y * lum_sat * hue_sat, 0.0);
    lch.x = max(lch.x * mix(1.0, hue_lum, chroma_weight), 0.0);
    return vec4f(core_from_oklch(lch), px.a);
}
