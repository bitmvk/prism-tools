#include "shared/gamut.wgsl"

fn neutral_light_the_rows_miss(m: mat3x3f, rgb: vec3f) -> vec3f {
    return (vec3f(1.0) - m * vec3f(1.0)) * rec2020_luminance(rgb);
}

fn share_of_gamut_used_by_light(rgb: vec3f) -> f32 {
    return 1.0 - lowest_channel(rgb) / highest_channel(rgb);
}

fn light_no_further_outside_the_gamut(mixed: vec3f, source: vec3f) -> vec3f {
    if (highest_channel(source) <= 0.0) { return mixed; }
    let peak = highest_channel(mixed);
    if (peak <= 0.0) { return vec3f(0.0); }
    let used = share_of_gamut_used_by_light(mixed);
    let used_by_source = share_of_gamut_used_by_light(source);
    let untouched = max(GAMUT_SHARE_LEFT_UNTOUCHED, used_by_source);
    if (used <= untouched) { return mixed; }
    let kept = eased_below(max(used_by_source, 1.0), untouched, used);
    return peak - (peak - mixed) * (kept / used);
}

fn darkened_to(luminance: f32, rgb: vec3f) -> vec3f {
    let current = rec2020_luminance(rgb);
    if (luminance <= 0.0) { return select(rgb, vec3f(0.0), current > 0.0); }
    if (current <= luminance) { return rgb; }
    return rgb * (luminance / current);
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    let preserves_luminance = p.preserve_luminance != 0u;
    let source = rec2020_from_working(px.rgb);
    let luminance = rec2020_luminance(source);
    var mixed = p.matrix * source;
    if (p.keep_neutrals != 0u) { mixed += neutral_light_the_rows_miss(p.matrix, source); }
    if (preserves_luminance) { mixed += luminance - rec2020_luminance(mixed); }
    if (p.limit_to_gamut == 0u) { return vec4f(working_from_rec2020(mixed), px.a); }
    let held = light_no_further_outside_the_gamut(mixed, source);
    if (!preserves_luminance) { return vec4f(working_from_rec2020(held), px.a); }
    return vec4f(working_from_rec2020(darkened_to(luminance, held)), px.a);
}
