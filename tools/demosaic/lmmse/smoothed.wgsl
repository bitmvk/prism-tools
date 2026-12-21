#include "shared/mosaic.wgsl"

const SIDE: i32 = 4;
const GAUSSIAN_OF_SIGMA_2: array<f32, 5> = array<f32, 5>(0.20416369, 0.18017382, 0.12383154, 0.06628225, 0.02763055);

fn run(ctx: PassCtx, p: Params, observed: texture_2d<f32>) -> vec4f {
    let own = textureLoad(observed, ctx.px, 0).xy;
    var trend = own * GAUSSIAN_OF_SIGMA_2[0];
    for (var i = 1; i <= SIDE; i++) {
        let along_row = mirrored_load(observed, ctx.px - vec2i(i, 0)).x + mirrored_load(observed, ctx.px + vec2i(i, 0)).x;
        let along_column = mirrored_load(observed, ctx.px - vec2i(0, i)).y + mirrored_load(observed, ctx.px + vec2i(0, i)).y;
        trend += vec2f(along_row, along_column) * GAUSSIAN_OF_SIGMA_2[i];
    }
    return vec4f(trend, own);
}
