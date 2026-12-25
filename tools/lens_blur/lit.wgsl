#include "shared/covered_light.wgsl"
#include "highlight.wgsl"
#include "sizes.wgsl"

fn surroundings_at(surroundings: texture_2d<f32>, px: vec2i) -> vec4f {
    let at = (vec2f(px) + 0.5) / f32(MOST_TIMES_SMALLER) - 0.5;
    let first = vec2i(floor(at));
    let between = fract(at);
    let above = mix(gathered_light(surroundings, first), gathered_light(surroundings, first + vec2i(1, 0)), between.x);
    let below = mix(gathered_light(surroundings, first + vec2i(0, 1)), gathered_light(surroundings, first + vec2i(1, 1)), between.x);
    return mix(above, below, between.y);
}

fn run(ctx: PassCtx, p: Params, surroundings: texture_2d<f32>) -> vec4f {
    let photo = textureLoad(core_input, ctx.px, 0);
    let around = surroundings_at(surroundings, ctx.px);
    if (around.a <= 0.0) { return photo; }
    let gain = highlight_gain(highest_channel(photo.rgb), max(around.r / around.a, 0.0), p);
    return vec4f(photo.rgb * gain, photo.a);
}
