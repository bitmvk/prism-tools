#include "sensor_noise.wgsl"

fn run(ctx: PassCtx, p: Params, removed: texture_2d<f32>) -> f32 {
    let light = textureLoad(core_input, ctx.px, 0).r;
    let noise = textureLoad(removed, ctx.px, 0);
    if (noise.x == 0.0 && noise.y == 0.0) { return light; }
    let s = stabiliser_of_site(ctx.px);
    let clean = stabilised(s, light) - noise.x;
    return destabilised(s, clean) + light_lost_by_averaging_roots(s, noise.y, clean);
}
