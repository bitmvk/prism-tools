#include "common.wgsl"

@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(core_out);
    if (id.x >= dims.x || id.y >= dims.y || edge_aware() || blurs_at_full_size()) { return; }
    let texel = vec2i(id.xy);
    let blurred = coarse_gaussian(tex_coarse_h, coarse_grid(plain_step()), texel, vec2i(0, 1)).r;
    textureStore(core_out, texel, vec4f(blurred, 0.0, 0.0, 1.0));
}
