#include "haze.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f {
    let px = textureLoad(core_input, ctx.px, 0);
    let air = core_probe().rgb;
    let haze = haze_at(core_px_to_pos(vec2f(ctx.px) + 0.5), px.rgb / air);
    let strength = p.presence.dehaze / 100.0;
    if (strength > 0.0) { return vec4f(without_haze(px.rgb, air, haze, strength), px.a); }
    return vec4f(with_more_haze(px.rgb, air, haze, -strength), px.a);
}
