#include "shared/color_selection.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f { return guide_texel(ctx.px); }
