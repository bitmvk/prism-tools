#include "shared/color_selection.wgsl"

fn run(ctx: PassCtx, p: Params, guide_across: texture_2d<f32>) -> vec4f {
    return smoothed_along_one_surface(guide_across, ctx.px, vec2i(0, 1));
}
