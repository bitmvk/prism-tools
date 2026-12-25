#include "shared/channels.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f {
    let light = textureLoad(core_input, ctx.px, 0).rgb;
    return vec4f(select(vec3f(0.0), max(light, vec3f(0.0)), all_numbers_below(LARGEST_HALF_FLOAT, light)), 1.0);
}
