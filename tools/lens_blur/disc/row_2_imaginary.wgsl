#include "disc/row.wgsl"

const COMPONENT: i32 = 1;
const IMAGINARY_PART: i32 = 1;

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    return row_of_waves(light, ctx.px, p, COMPONENT, IMAGINARY_PART);
}
