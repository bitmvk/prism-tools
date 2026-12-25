#include "shared/edge_aware_base.wgsl"

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    return base_window_mean_and_mean_square(light, ctx.px, vec2i(1, 0));
}
