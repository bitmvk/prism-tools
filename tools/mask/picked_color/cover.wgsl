#include "shared/picked_color.wgsl"

fn run(ctx: PassCtx, p: Params, guide_smooth: texture_2d<f32>) -> vec4f {
    let own = selection_of(core_to_oklab(textureLoad(core_input, ctx.px, 0).rgb));
    let selected = chromaticity_of_the_surface(guide_smooth, ctx.px, own);
    return vec4f(share_of_the_picked_color(selected, p.color, p.tolerance), 0.0, 0.0, 1.0);
}
