#include "shared/channels.wgsl"
#include "shared/rec2020.wgsl"

const STOPS_OF_A_FULL_WEIGHT = 2.0;

struct HueShares { primary: f32, secondary: f32 }

fn hue_shares(light: vec3f, highest: f32, lowest: f32) -> HueShares {
    let middle = clamp(light.r + light.g + light.b - highest - lowest, lowest, highest);
    return HueShares((highest - middle) / highest, (middle - lowest) / highest);
}

fn weight_of_the_brightest_primary(light: vec3f, highest: f32, p: Params) -> f32 {
    if (light.r == highest) { return p.red; }
    if (light.g == highest) { return p.green; }
    return p.blue;
}

fn weight_of_the_secondary_without_the_darkest(light: vec3f, lowest: f32, p: Params) -> f32 {
    if (light.b == lowest) { return p.yellow; }
    if (light.r == lowest) { return p.cyan; }
    return p.magenta;
}

fn filter_stops(rec2020: vec3f, p: Params) -> f32 {
    let light = max(rec2020, vec3f(0.0));
    let highest = highest_channel(light);
    let lowest = lowest_channel(light);
    if (highest <= 0.0) { return 0.0; }
    let shares = hue_shares(light, highest, lowest);
    let weight = shares.primary * weight_of_the_brightest_primary(light, highest, p)
        + shares.secondary * weight_of_the_secondary_without_the_darkest(light, lowest, p);
    return STOPS_OF_A_FULL_WEIGHT * weight / 100.0;
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    let rec2020 = rec2020_from_working(px.rgb);
    let light = max(rec2020_luminance(rec2020), 0.0);
    return vec4f(vec3f(light * exp2(filter_stops(rec2020, p))), px.a);
}
