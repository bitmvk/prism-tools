#include "core/oklab.wgsl"

const OKLAB_L_OF_MIDTONE_GREY = 0.564641;
const DARKEST_OKLAB_L_KEYED_BY_HUE = 0.1;
const RADIUS_PER_TOLERANCE_PERCENT = 0.003;
const NARROWEST_FEATHER = 1e-3;

fn chroma_at_midtone_exposure(rgb: vec3f) -> vec2f {
    let lab = core_to_oklab(rgb);
    return lab.yz * (OKLAB_L_OF_MIDTONE_GREY / max(lab.x, DARKEST_OKLAB_L_KEYED_BY_HUE));
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> f32 {
    let apart = distance(chroma_at_midtone_exposure(px.rgb), chroma_at_midtone_exposure(p.color));
    let radius = p.tolerance * RADIUS_PER_TOLERANCE_PERCENT;
    let feathered = radius * clamp(p.feather / 100.0, NARROWEST_FEATHER, 1.0);
    return 1.0 - smoothstep(radius - feathered, radius, apart);
}
