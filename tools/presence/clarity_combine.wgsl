#include "shared/edge_aware_base.wgsl"

const CLARITY_DETAIL_GAIN = 0.8;

fn run(ctx: PassCtx, p: Params, textured: texture_2d<f32>, lines: texture_2d<f32>) -> vec4f {
    let px = textureLoad(textured, ctx.px, 0);
    let ev = light_ev(px.rgb);
    let base = base_ev(lines, ctx.px, ev);
    let midtone = 1.0 - smoothstep(1.0, 4.0, abs(base));
    let gain = p.presence.clarity / 100.0 * CLARITY_DETAIL_GAIN * midtone;
    return vec4f(px.rgb * exp2(gain * (ev - base)), px.a);
}
