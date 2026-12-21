#include "selection_guide.wgsl"

fn run(ctx: PassCtx, p: Params) -> vec4f {
    let corner = ctx.px * GUIDE_PX_PER_TEXEL;
    var light = vec3f(0.0);
    for (var y = 0; y < GUIDE_PX_PER_TEXEL; y++) {
        for (var x = 0; x < GUIDE_PX_PER_TEXEL; x++) {
            light += bounded_light(core_load(core_input, corner + vec2i(x, y)).rgb);
        }
    }
    return texel_holding(selection_of(core_to_oklab(light / f32(GUIDE_PX_PER_TEXEL * GUIDE_PX_PER_TEXEL))));
}
