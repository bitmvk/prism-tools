#include "disc/row.wgsl"

const COMPONENT: i32 = 2;
const REAL_PART: i32 = 0;

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    return row_of_waves(light, ctx.px, p, COMPONENT, REAL_PART);
}
