#include "shared/mosaic.wgsl"

const RED: u32 = 0u;
const GREEN: u32 = 1u;

fn run(ctx: PassCtx, p: Params) -> vec4f {
    let px = ctx.px;
    let here = stabilised_site(px);
    let left_right = stabilised_site(px - vec2i(1, 0)) + stabilised_site(px + vec2i(1, 0));
    let above_below = stabilised_site(px - vec2i(0, 1)) + stabilised_site(px + vec2i(0, 1));
    let far_left_right = stabilised_site(px - vec2i(2, 0)) + stabilised_site(px + vec2i(2, 0));
    let far_above_below = stabilised_site(px - vec2i(0, 2)) + stabilised_site(px + vec2i(0, 2));
    let diagonal = stabilised_site(px + vec2i(-1, -1)) + stabilised_site(px + vec2i(1, -1))
        + stabilised_site(px + vec2i(-1, 1)) + stabilised_site(px + vec2i(1, 1));
    let color = core_cfa(px);
    var rgb = vec3f(here);
    if (color == GREEN) {
        let along_row = (5.0 * here + 4.0 * left_right - far_left_right - diagonal + 0.5 * far_above_below) / 8.0;
        let along_column = (5.0 * here + 4.0 * above_below - far_above_below - diagonal + 0.5 * far_left_right) / 8.0;
        if (core_cfa(px + vec2i(1, 0)) == RED) {
            rgb = vec3f(along_row, here, along_column);
        } else {
            rgb = vec3f(along_column, here, along_row);
        }
    } else {
        let far = far_left_right + far_above_below;
        rgb.g = (4.0 * here + 2.0 * (left_right + above_below) - far) / 8.0;
        rgb[2u - color] = (6.0 * here + 2.0 * diagonal - 1.5 * far) / 8.0;
    }
    return with_the_measured_sample(signed_square(rgb), px, color);
}
