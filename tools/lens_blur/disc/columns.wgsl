#include "shared/covered_light.wgsl"
#include "sizes.wgsl"
#include "disc/kernel.wgsl"

struct DiscSoFar { light: vec4f, light_under_the_kernel: f32 }

fn light_under_the_square_of(line_of_waves: vec2f, component: DiscComponent) -> vec2f {
    let real_part = component.real_share * (line_of_waves.x * line_of_waves.x - line_of_waves.y * line_of_waves.y);
    let imaginary_part = component.imaginary_share * 2.0 * line_of_waves.x * line_of_waves.y;
    return vec2f(real_part, imaginary_part);
}

fn with_column_of_waves(so_far: DiscSoFar, real: texture_2d<f32>, imaginary: texture_2d<f32>, px: vec2i, radius: f32, which: u32) -> DiscSoFar {
    let component = disc_component(which);
    let reach = disc_taps_each_side(radius);
    var real_sum = vec4f(0.0);
    var imaginary_sum = vec4f(0.0);
    var line_of_waves = vec2f(0.0);
    for (var y = -reach; y <= reach; y++) {
        let wave = disc_wave(component, y, radius);
        let along_row = gathered_light(real, px + vec2i(0, y));
        let across_row = gathered_light(imaginary, px + vec2i(0, y));
        real_sum += along_row * wave.x - across_row * wave.y;
        imaginary_sum += along_row * wave.y + across_row * wave.x;
        line_of_waves += wave;
    }
    let light = real_sum * component.real_share + imaginary_sum * component.imaginary_share;
    let under_this_kernel = light_under_the_square_of(line_of_waves, component);
    return DiscSoFar(so_far.light + light, so_far.light_under_the_kernel + under_this_kernel.x + under_this_kernel.y);
}

fn run(
    ctx: PassCtx,
    p: Params,
    real_1: texture_2d<f32>,
    imaginary_1: texture_2d<f32>,
    real_2: texture_2d<f32>,
    imaginary_2: texture_2d<f32>,
    real_3: texture_2d<f32>,
    imaginary_3: texture_2d<f32>,
) -> vec4f {
    if (times_smaller_for(p.radius) != MOST_TIMES_SMALLER) { return vec4f(0.0); }
    let radius = p.radius / f32(MOST_TIMES_SMALLER);
    var disc = DiscSoFar(vec4f(0.0), 0.0);
    disc = with_column_of_waves(disc, real_1, imaginary_1, ctx.px, radius, 0u);
    disc = with_column_of_waves(disc, real_2, imaginary_2, ctx.px, radius, 1u);
    disc = with_column_of_waves(disc, real_3, imaginary_3, ctx.px, radius, 2u);
    return disc.light / disc.light_under_the_kernel;
}
