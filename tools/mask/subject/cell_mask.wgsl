#include "common.wgsl"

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

@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(core_out);
    if (id.x >= dims.x || id.y >= dims.y) { return; }
    let px = vec2i(id.xy);
    let covered = select(mask_over_pixel(px), 0.0, params.bitmap == 0u || cells_are_texels());
    textureStore(core_out, px, vec4f(covered, 0.0, 0.0, 1.0));
}
