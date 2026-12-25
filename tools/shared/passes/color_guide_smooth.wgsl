#include "shared/color_selection.wgsl"

fn run(ctx: PassCtx, p: Params, guide: texture_2d<f32>) -> vec4f {
    return smoothed_along_one_surface(guide, ctx.px, vec2i(vec2u(STEP_X, STEP_Y)));
}
