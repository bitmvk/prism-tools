#include "common.wgsl"

@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(core_out);
    if (id.x >= dims.x || id.y >= dims.y) { return; }
    let px = vec2i(id.xy);
    let line = upsampled(tex_line_v, coarse_grid(guided_step()), px);
    let followed = line.x * guide_lightness(px) + line.y;
    textureStore(core_out, px, vec4f(clamp(followed, 0.0, 1.0), 0.0, 0.0, 1.0));
}
