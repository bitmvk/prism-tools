#include "after_zones.wgsl"

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f { return after_zones(px, p); }
