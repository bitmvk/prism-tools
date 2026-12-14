#include "denoise_common.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f {
    let c = split(core_load(core_input, ctx.px).rgb);
    var a = accum_start(c);
    let r = taps_each_side(p);
    for (var i = 1; i <= r; i++) {
        let d = f32(i);
        a = accum_tap(a, c, split(core_load(core_input, ctx.px + vec2i(i, 0)).rgb), d, p);
        a = accum_tap(a, c, split(core_load(core_input, ctx.px - vec2i(i, 0)).rgb), d, p);
    }
    return packed(accum_result(a));
}
