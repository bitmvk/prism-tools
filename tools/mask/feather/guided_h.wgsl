#include "common.wgsl"

@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(core_out);
    if (id.x >= dims.x || id.y >= dims.y) { return; }
    let texel = vec2i(id.xy);
    textureStore(core_out, texel, coarse_gaussian(tex_moments, coarse_grid(guided_step()), texel, vec2i(1, 0)));
}
