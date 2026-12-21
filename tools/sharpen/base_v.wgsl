#include "kernel.wgsl"

fn run(ctx: PassCtx, p: Params, across: texture_2d<f32>) -> vec4f {
    let sigma = sharpen_sigma(p.radius);
    var sum = textureLoad(across, ctx.px, 0).r;
    for (var i = 1; i <= sharpen_reach(sigma); i++) {
        let above = core_load(across, ctx.px - vec2i(0, i)).r;
        let below = core_load(across, ctx.px + vec2i(0, i)).r;
        sum += (above + below) * sharpen_falloff(sigma, i);
    }
    let here = light_stops(textureLoad(core_input, ctx.px, 0).rgb);
    return vec4f(here, sum / sharpen_weights_total(sigma), 0.0, 1.0);
}
