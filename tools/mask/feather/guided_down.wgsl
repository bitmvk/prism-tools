#include "common.wgsl"

@compute @workgroup_size(8, 8)
fn main(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(core_out);
    if (id.x >= dims.x || id.y >= dims.y) { return; }
    let grid = coarse_grid(guided_step());
    let texel = vec2i(id.xy);
    if (any(texel >= grid.texels)) { return; }
    let start = local_px_of_coarse(grid, texel);
    var moments = vec4f(0.0);
    for (var y = 0; y < grid.step; y++) {
        for (var x = 0; x < grid.step; x++) {
            let px = start + vec2i(x, y);
            let guide = guide_lightness(px);
            let m = clamp(core_load(core_mask, px).r, 0.0, 1.0);
            moments += vec4f(guide, m, guide * guide, guide * m);
        }
    }
    textureStore(core_out, texel, moments / f32(grid.step * grid.step));
}
