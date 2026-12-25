#include "common.wgsl"

fn run(ctx: PassCtx, p: Params, mask: texture_2d<f32>) -> vec4f {
    let grid = coarse_grid(guided_step(p));
    if (any(ctx.px >= grid.texels)) { return vec4f(0.0); }
    let start = local_px_of_coarse(grid, ctx.px);
    var moments = vec4f(0.0);
    for (var y = 0; y < grid.step; y++) {
        for (var x = 0; x < grid.step; x++) {
            let px = start + vec2i(x, y);
            let guide = guide_lightness(px);
            let m = clamp(core_load(mask, px).r, 0.0, 1.0);
            moments += vec4f(guide, m, guide * guide, guide * m);
        }
    }
    return moments / f32(grid.step * grid.step);
}
