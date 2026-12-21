#include "opponent.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f {
    return vec4f(to_opponent(rooted(textureLoad(core_input, ctx.px, 0).rgb)), 1.0);
}
