#include "energy.wgsl"

const LEVEL: i32 = 3;

fn run(ctx: PassCtx, p: Params, finer: texture_2d<f32>, smoother: texture_2d<f32>) -> vec4f {
    return local_energy(finer, smoother, ctx.px, LEVEL);
}
