const BLOCK_STRIDE_PX: i32 = 3;
const LARGEST_F32: f32 = 3.4028234e38;
const THIRD_QUIETEST_OF_NINE_UNEXPLAINED_ENERGIES_PER_PIXEL_VARIANCE: f32 = 0.5426;

struct Quietest { first: vec3f, second: vec3f, third: vec3f }

fn with_block(q: Quietest, block: vec3f) -> Quietest {
    return Quietest(
        min(q.first, block),
        min(q.second, max(q.first, block)),
        min(q.third, max(q.second, block)),
    );
}

fn run(ctx: PassCtx, p: Params, flatness: texture_2d<f32>) -> vec4f {
    let louder_than_any = vec3f(LARGEST_F32);
    var quietest = Quietest(louder_than_any, louder_than_any, louder_than_any);
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            quietest = with_block(quietest, core_load(flatness, ctx.px + vec2i(x, y) * BLOCK_STRIDE_PX).xyz);
        }
    }
    return vec4f(quietest.third / THIRD_QUIETEST_OF_NINE_UNEXPLAINED_ENERGIES_PER_PIXEL_VARIANCE, 1.0);
}
