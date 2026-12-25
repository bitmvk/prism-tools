const SMOOTHING_WEIGHTS: array<f32, 3> = array<f32, 3>(0.375, 0.25, 0.0625);

fn run(ctx: PassCtx, p: Params, finer: texture_2d<f32>) -> vec4f {
    let step = vec2i(vec2u(STEP_X, STEP_Y));
    var sum = textureLoad(finer, ctx.px, 0).xyz * SMOOTHING_WEIGHTS[0];
    for (var i = 1; i <= 2; i++) {
        let pair = core_load(finer, ctx.px - i * step).xyz + core_load(finer, ctx.px + i * step).xyz;
        sum += pair * SMOOTHING_WEIGHTS[i];
    }
    return vec4f(sum, 1.0);
}
