#include "shared/edge_aware_base.wgsl"

fn run(ctx: PassCtx, p: Params, textured: texture_2d<f32>) -> f32 {
    return base_mean_light_ev(textured, ctx.px);
}
