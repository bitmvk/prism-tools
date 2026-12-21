#include "planes.wgsl"

fn run(ctx: PassCtx, p: Params) -> f32 {
    return smoothed_light(ctx.px);
}
