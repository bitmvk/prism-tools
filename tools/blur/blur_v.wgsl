#include "gaussian.wgsl"

fn run(ctx: PassCtx, p: Params, h: texture_2d<f32>, small_v: texture_2d<f32>) -> vec4f {
    let original = textureLoad(core_input, ctx.px, 0);
    var blurred: vec3f;
    if (blurs_at_full_size(p)) {
        blurred = gaussian_1d(h, ctx.px, vec2i(0, 1), sigma_of(p));
    } else {
        blurred = enlarged(small_v, ctx.px);
    }
    return vec4f(mix(original.rgb, blurred, p.amount / 100.0), original.a);
}
