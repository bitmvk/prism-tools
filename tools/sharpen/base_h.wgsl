#include "tile.wgsl"

const ROW_OF_STOPS = SHARPEN_GROUP_W + 2 * SHARPEN_MOST_REACH_PX;
var<workgroup> stops_of_rows: array<f32, ROW_OF_STOPS * SHARPEN_GROUP_H>;

@compute @workgroup_size(SHARPEN_GROUP_W, SHARPEN_GROUP_H)
fn main(
    @builtin(global_invocation_id) id: vec3u,
    @builtin(local_invocation_id) lid: vec3u,
    @builtin(workgroup_id) group: vec3u,
) {
    let sigma = sharpen_sigma(params.radius);
    let reach = sharpen_reach(sigma);
    let local = vec2i(lid.xy);
    share_falloffs(sigma, reach, local);
    let first_read = vec2i(group.xy) * vec2i(SHARPEN_GROUP_W, SHARPEN_GROUP_H) - vec2i(reach, 0);
    let row = local.y * ROW_OF_STOPS;
    for (var x = local.x; x < SHARPEN_GROUP_W + 2 * reach; x += SHARPEN_GROUP_W) {
        stops_of_rows[row + x] = light_stops(core_load(core_input, first_read + vec2i(x, local.y)).rgb);
    }
    workgroupBarrier();
    if (outside_the_output(id)) { return; }
    let centre = row + local.x + reach;
    var sum = stops_of_rows[centre];
    var total = 1.0;
    for (var i = 1; i <= reach; i++) {
        let falloff = falloff_of_tap[i];
        sum += (stops_of_rows[centre - i] + stops_of_rows[centre + i]) * falloff;
        total += 2.0 * falloff;
    }
    textureStore(core_out, vec2i(id.xy), vec4f(sum / total, 0.0, 0.0, 1.0));
}
