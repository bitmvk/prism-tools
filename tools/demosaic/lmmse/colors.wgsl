#include "shared/mosaic.wgsl"

const RED: u32 = 0u;
const GREEN: u32 = 1u;

fn mean_difference(px: vec2i, a: vec2i, b: vec2i, green_minus_own: texture_2d<f32>) -> f32 {
    return (mirrored_load(green_minus_own, px + a).r + mirrored_load(green_minus_own, px + b).r) * 0.5;
}

fn run(ctx: PassCtx, p: Params, green_minus_own: texture_2d<f32>) -> vec4f {
    let px = ctx.px;
    let here = stabilised_site(px);
    let color = core_cfa(px);
    var rgb = vec3f(here);
    if (color == GREEN) {
        let row = here - mean_difference(px, vec2i(-1, 0), vec2i(1, 0), green_minus_own);
        let column = here - mean_difference(px, vec2i(0, -1), vec2i(0, 1), green_minus_own);
        rgb = select(vec3f(column, here, row), vec3f(row, here, column), core_cfa(px + vec2i(1, 0)) == RED);
    } else {
        rgb.g = here + textureLoad(green_minus_own, px, 0).r;
        let falling = mean_difference(px, vec2i(-1, -1), vec2i(1, 1), green_minus_own);
        let rising = mean_difference(px, vec2i(1, -1), vec2i(-1, 1), green_minus_own);
        rgb[2u - color] = rgb.g - (falling + rising) * 0.5;
    }
    return with_the_measured_sample(signed_square(rgb), px, color);
}
