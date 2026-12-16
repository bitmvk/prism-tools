#include "gaussian.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f {
    if (blurs_at_full_size(p)) { return vec4f(0.0); }
    var acc = vec3f(0.0);
    for (var y = 0; y < SHRINK; y++) {
        for (var x = 0; x < SHRINK; x++) {
            acc += core_load(core_input, ctx.px * SHRINK + vec2i(x, y)).rgb;
        }
    }
    return vec4f(acc / f32(SHRINK * SHRINK), 1.0);
}
