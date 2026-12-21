#include "common.wgsl"

fn blurred(px: vec2i) -> f32 {
    if (blurs_at_full_size()) { return full_size_gaussian(tex_h, px, vec2i(0, 1)); }
    return upsampled(tex_coarse_v, coarse_grid(plain_step()), px).r;
}

@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(core_out);
    if (id.x >= dims.x || id.y >= dims.y || edge_aware()) { return; }
    let px = vec2i(id.xy);
    textureStore(core_out, px, vec4f(clamp(blurred(px), 0.0, 1.0), 0.0, 0.0, 1.0));
}
