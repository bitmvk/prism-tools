#include "common.wgsl"

@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(core_out);
    if (id.x >= dims.x || id.y >= dims.y) { return; }
    let texel = vec2i(id.xy);
    let mean = coarse_gaussian(tex_moments_h, coarse_grid(guided_step()), texel, vec2i(0, 1));
    let guide_variance = max(mean.z - mean.x * mean.x, 0.0);
    let together = mean.w - mean.x * mean.y;
    let slope = together / (guide_variance + GUIDED_EPS);
    textureStore(core_out, texel, vec4f(slope, mean.y - slope * mean.x, 0.0, 1.0));
}
