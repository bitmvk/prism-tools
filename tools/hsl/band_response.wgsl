#include "shared/color_selection.wgsl"

const BAND_COUNT = 8;
const BAND_HUES = array<f32, BAND_COUNT>(25.0, 55.0, 100.0, 140.0, 195.0, 255.0, 295.0, 340.0);
const BAND_HALF_WIDTH_DEGREES = 60.0;
const HUE_REACH_TOWARD_THE_NEXT_BAND = 0.45;

struct BandResponse { turn_degrees: f32, saturation: f32, luminance: f32 }

fn band_or_no_change(bands: CoreDataRef, band: i32) -> Params_bands_item {
    if (u32(band) >= bands.count) { return Params_bands_item(); }
    return bands_item(bands, u32(band));
}

fn unwound_band_hue(band: i32) -> f32 {
    let wrapped = (band + BAND_COUNT) % BAND_COUNT;
    return BAND_HUES[wrapped] + 360.0 * f32((band - wrapped) / BAND_COUNT);
}

fn hue_the_band_moves_to(bands: CoreDataRef, band: i32) -> f32 {
    let share = band_or_no_change(bands, (band + BAND_COUNT) % BAND_COUNT).hue / 100.0;
    let hue = unwound_band_hue(band);
    let toward = select(hue - unwound_band_hue(band - 1), unwound_band_hue(band + 1) - hue, share > 0.0);
    return hue + share * HUE_REACH_TOWARD_THE_NEXT_BAND * toward;
}

fn harmonic_mean(a: f32, b: f32) -> f32 { return 2.0 * a * b / (a + b); }

fn turn_that_never_reorders_hues(bands: CoreDataRef, hue: f32) -> f32 {
    var below = -1;
    for (var band = 0; band < BAND_COUNT; band++) {
        if (BAND_HUES[band] <= hue) { below = band; }
    }
    var from_hues: array<f32, 4>;
    var to_hues: array<f32, 4>;
    var moves = false;
    for (var i = 0; i < 4; i++) {
        from_hues[i] = unwound_band_hue(below - 1 + i);
        to_hues[i] = hue_the_band_moves_to(bands, below - 1 + i);
        moves = moves || to_hues[i] != from_hues[i];
    }
    if (!moves) { return 0.0; }
    var slopes: array<f32, 3>;
    for (var i = 0; i < 3; i++) {
        slopes[i] = (to_hues[i + 1] - to_hues[i]) / (from_hues[i + 1] - from_hues[i]);
    }
    let gap = from_hues[2] - from_hues[1];
    let t = (hue - from_hues[1]) / gap;
    let t2 = t * t;
    let t3 = t2 * t;
    let turned = (2.0 * t3 - 3.0 * t2 + 1.0) * to_hues[1]
        + (t3 - 2.0 * t2 + t) * gap * harmonic_mean(slopes[0], slopes[1])
        + (3.0 * t2 - 2.0 * t3) * to_hues[2]
        + (t3 - t2) * gap * harmonic_mean(slopes[1], slopes[2]);
    return turned - hue;
}

fn band_weight(hue: f32, band: i32) -> f32 {
    let share_of_half_width = hue_degrees_apart(hue, BAND_HUES[band]) / BAND_HALF_WIDTH_DEGREES;
    if (share_of_half_width >= 1.0) { return 0.0; }
    return 0.5 + 0.5 * cos(PI * share_of_half_width);
}

fn band_response(bands: CoreDataRef, hue: f32) -> BandResponse {
    var saturation = 0.0;
    var luminance = 0.0;
    var weights = 0.0;
    for (var band = 0; band < BAND_COUNT; band++) {
        let weight = band_weight(hue, band);
        let own = band_or_no_change(bands, band);
        saturation += weight * (own.sat / 100.0);
        luminance += weight * (own.lum / 100.0);
        weights += weight;
    }
    return BandResponse(turn_that_never_reorders_hues(bands, hue), saturation / weights, luminance / weights);
}
