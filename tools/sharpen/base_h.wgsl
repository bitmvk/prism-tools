#include "kernel.wgsl"

fn run(ctx: PassCtx, p: Params) -> f32 {
    let sigma = sharpen_sigma(p.radius);
    var sum = light_stops(textureLoad(core_input, ctx.px, 0).rgb);
    for (var i = 1; i <= sharpen_reach(sigma); i++) {
        let left = light_stops(core_load(core_input, ctx.px - vec2i(i, 0)).rgb);
        let right = light_stops(core_load(core_input, ctx.px + vec2i(i, 0)).rgb);
        sum += (left + right) * sharpen_falloff(sigma, i);
    }
    return sum / sharpen_weights_total(sigma);
}
