#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, guide_h: texture_2d<f32>) -> vec4f {
    return box_mean_along(guide_h, ctx.px, vec2i(0, 1), cell_px().y);
}
