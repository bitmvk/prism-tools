#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, lines: texture_2d<f32>) -> f32 {
    let line = upsampled(lines, coarse_grid(guided_step(p)), ctx.px);
    return clamp(line.x * guide_lightness(ctx.px) + line.y, 0.0, 1.0);
}
