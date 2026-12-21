#include "shared/mosaic.wgsl"

const GREEN: u32 = 1u;

fn missing_color_along(px: vec2i, step: vec2i, here: f32) -> f32 {
    let near = stabilised_site(px - step) + stabilised_site(px + step);
    let far = stabilised_site(px - 2 * step) + stabilised_site(px + 2 * step);
    return near * 0.5 + (2.0 * here - far) * 0.25;
}

fn run(ctx: PassCtx, p: Params) -> vec4f {
    let here = stabilised_site(ctx.px);
    let missing = vec2f(
        missing_color_along(ctx.px, vec2i(1, 0), here),
        missing_color_along(ctx.px, vec2i(0, 1), here),
    );
    let green_minus_other = select(missing - here, here - missing, core_cfa(ctx.px) == GREEN);
    return vec4f(green_minus_other, 0.0, 1.0);
}
