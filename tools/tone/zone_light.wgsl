#include "shared/edge_aware_base.wgsl"

fn run(ctx: PassCtx, p: Params) -> f32 { return base_mean_light_ev(core_input, ctx.px); }
