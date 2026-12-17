#include "denoise_common.wgsl"

fn run(ctx: PassCtx, p: Params, h: texture_2d<f32>) -> vec4f {
    let original = textureLoad(core_input, ctx.px, 0);
    let c = unpacked(core_load(h, ctx.px));
    var a = accum_start(c);
    let r = taps_each_side(p);
    for (var i = 1; i <= r; i++) {
        let d = f32(i);
        a = accum_tap(a, c, unpacked(core_load(h, ctx.px + vec2i(0, i))), d, p);
        a = accum_tap(a, c, unpacked(core_load(h, ctx.px - vec2i(0, i))), d, p);
    }
    let s = accum_result(a);
    return vec4f(destabilised(vec3f(s.luma) + s.chroma), original.a);
}
