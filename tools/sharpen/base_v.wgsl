#include "tile.wgsl"

@compute @workgroup_size(SHARPEN_GROUP_W, SHARPEN_GROUP_H)
fn main(@builtin(global_invocation_id) id: vec3u, @builtin(local_invocation_id) lid: vec3u) {
    let sigma = sharpen_sigma(params.radius);
    let reach = sharpen_reach(sigma);
    share_falloffs(sigma, reach, vec2i(lid.xy));
    workgroupBarrier();
    if (outside_the_output(id)) { return; }
    let px = vec2i(id.xy);
    var sum = textureLoad(tex_across, px, 0).r;
    var total = 1.0;
    for (var i = 1; i <= reach; i++) {
        let falloff = falloff_of_tap[i];
        sum += (core_load(tex_across, px - vec2i(0, i)).r + core_load(tex_across, px + vec2i(0, i)).r) * falloff;
        total += 2.0 * falloff;
    }
    let here = light_stops(textureLoad(core_input, px, 0).rgb);
    textureStore(core_out, px, vec4f(here, sum / total, total, 1.0));
}
