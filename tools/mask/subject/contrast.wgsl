const MOST_CONTRAST_HALF_BAND = 0.49;

fn run(ctx: PassCtx, p: Params, feathered: texture_2d<f32>) -> f32 {
    let lo = MOST_CONTRAST_HALF_BAND * p.contrast / FULL_STRENGTH;
    return clamp((textureLoad(feathered, ctx.px, 0).r - lo) / (1.0 - 2.0 * lo), 0.0, 1.0);
}
