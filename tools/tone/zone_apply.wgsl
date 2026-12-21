#include "shared/edge_aware_base.wgsl"
#include "shared/tone.wgsl"

fn run(ctx: PassCtx, p: Params, lines: texture_2d<f32>) -> vec4f {
    let px = textureLoad(core_input, ctx.px, 0);
    let base_once_exposed = base_ev(lines, ctx.px, light_ev(px.rgb)) + p.tone.exposure;
    let stops = highlights_then_shadows_stops(base_once_exposed, p.tone.highlights, p.tone.shadows);
    return vec4f(px.rgb * exp2(stops), px.a);
}
