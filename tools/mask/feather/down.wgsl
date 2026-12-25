#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, mask: texture_2d<f32>) -> f32 {
    let grid = coarse_grid(plain_step(p));
    if (!blurs_coarsely(p) || any(ctx.px >= grid.texels)) { return 0.0; }
    let start = local_px_of_coarse(grid, ctx.px);
    var sum = 0.0;
    for (var y = 0; y < grid.step; y++) {
        for (var x = 0; x < grid.step; x++) {
            sum += core_load(mask, start + vec2i(x, y)).r;
        }
    }
    return sum / f32(grid.step * grid.step);
}
