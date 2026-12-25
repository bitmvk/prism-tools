#include "common.wgsl"

const LARGEST_FOOTPRINT_TAPS = 8;

fn mask_over_pixel(px: vec2i) -> f32 {
    let frame = core_frame_size();
    let here = core_px_to_pos(vec2f(px) + 0.5);
    let footprint_pt = 1.0 / core_px_per_pt();
    let footprint_texels = footprint_pt / frame * mask_texels();
    let taps = clamp(vec2i(ceil(footprint_texels)), vec2i(1), vec2i(LARGEST_FOOTPRINT_TAPS));
    var m = 0.0;
    for (var j = 0; j < taps.y; j++) {
        for (var i = 0; i < taps.x; i++) {
            let at = (vec2f(f32(i), f32(j)) + 0.5) / vec2f(taps) - 0.5;
            m += blob_bitmap_sample(here + at * footprint_pt, frame).r;
        }
    }
    return m / f32(taps.x * taps.y);
}

fn run(ctx: PassCtx, p: Params) -> f32 {
    if (p.bitmap == 0u || cells_are_texels()) { return 0.0; }
    return mask_over_pixel(ctx.px);
}
