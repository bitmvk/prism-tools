#include "core/oklab.wgsl"
#include "shared/share_selected.wgsl"

const OKLAB_L_OF_MIDTONE_GREY = 0.564641;
const DARKEST_OKLAB_L_KEYED_BY_HUE = 0.1;
const RADIUS_PER_TOLERANCE_PERCENT = 0.003;

fn chroma_at_midtone_exposure(rgb: vec3f) -> vec2f {
    let lab = core_to_oklab(rgb);
    return lab.yz * (OKLAB_L_OF_MIDTONE_GREY / max(lab.x, DARKEST_OKLAB_L_KEYED_BY_HUE));
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> f32 {
    let apart = distance(chroma_at_midtone_exposure(px.rgb), chroma_at_midtone_exposure(p.color));
    return share_selected(apart, p.tolerance * RADIUS_PER_TOLERANCE_PERCENT, p.feather);
}
