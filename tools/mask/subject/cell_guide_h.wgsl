#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, guide: texture_2d<f32>) -> vec4f {
    return box_mean_along(guide, ctx.px, vec2i(1, 0), cell_px().x);
}
