#include "shared/exposure.wgsl"
#include "shared/levels.wgsl"
#include "shared/tone.wgsl"

fn after_zones(px: vec4f, p: Params) -> vec4f {
    let exposed = apply_exposure(px, p.tone.exposure);
    let levelled = apply_levels(exposed, p.levels.black_point, p.levels.white_point);
    return apply_whites_blacks_then_contrast(levelled, p.tone.whites, p.tone.blacks, p.tone.contrast);
}
