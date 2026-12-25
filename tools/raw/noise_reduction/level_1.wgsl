#include "planes.wgsl"

const LEVEL: i32 = 1;

fn run(ctx: PassCtx, p: Params) -> f32 {
    return smoothed(core_input, ctx.px, LEVEL);
}
