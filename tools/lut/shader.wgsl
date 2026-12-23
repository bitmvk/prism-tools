fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    return vec4f(mix(px.rgb, core_lut3d(p.lut, px.rgb), p.amount / 100.0), px.a);
}
