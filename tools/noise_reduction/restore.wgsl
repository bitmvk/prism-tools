#include "opponent.wgsl"

const SHARE_OF_REMOVED_VARIANCE_LOST_BY_SQUARING: f32 = 0.25;
const SMALLEST_REMOVED_VARIANCE: f32 = 1e-14;

fn run(ctx: PassCtx, p: Params, removed: texture_2d<f32>) -> vec4f {
    let original = textureLoad(core_input, ctx.px, 0);
    let noise = textureLoad(removed, ctx.px, 0);
    if (all(noise == vec4f(0.0))) { return original; }
    let clean = rooted(original.rgb) - from_opponent(noise.xyz);
    let spread = sqrt(max(noise.w, SMALLEST_REMOVED_VARIANCE));
    let side_of_black = 2.0 * smoothstep(vec3f(-spread), vec3f(spread), clean) - 1.0;
    let light_lost_by_averaging_roots = SHARE_OF_REMOVED_VARIANCE_LOST_BY_SQUARING * noise.w * side_of_black;
    return vec4f(squared(clean) + light_lost_by_averaging_roots, original.a);
}
