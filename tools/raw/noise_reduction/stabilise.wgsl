#include "sensor_noise.wgsl"

fn run(ctx: PassCtx, p: Params) -> f32 {
    return stabilised(stabiliser_of_site(ctx.px), textureLoad(core_input, ctx.px, 0).r);
}
