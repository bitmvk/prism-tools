#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, line: texture_2d<f32>) -> vec4f {
    return coarse_gaussian(line, coarse_grid(guided_step(p)), ctx.px, vec2i(0, 1), p);
}
