#include "after_zones.wgsl"

fn run(ctx: PassCtx, p: Params, zoned: texture_2d<f32>) -> vec4f {
    return after_zones(textureLoad(zoned, ctx.px, 0), p);
}
