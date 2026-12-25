#include "shared/presence.wgsl"

fn run(ctx: PassCtx, p: Params, clear: texture_2d<f32>) -> vec4f {
    return apply_presence(textureLoad(clear, ctx.px, 0), p.presence.vibrance, p.presence.saturation);
}
