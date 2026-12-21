const QUIET_BLOCK_RANK: i32 = 2;
const BLOCK_STRIDE_PX: i32 = 3;
const THIRD_QUIETEST_OF_NINE_UNEXPLAINED_ENERGIES_PER_PIXEL_VARIANCE: f32 = 0.5426;

fn quiet_rank_of_nine(values: array<f32, 9>) -> f32 {
    var sorted = values;
    for (var i = 1; i < 9; i++) {
        let v = sorted[i];
        var j = i - 1;
        while (j >= 0 && sorted[j] > v) {
            sorted[j + 1] = sorted[j];
            j--;
        }
        sorted[j + 1] = v;
    }
    return sorted[QUIET_BLOCK_RANK];
}

fn run(ctx: PassCtx, p: Params, flatness: texture_2d<f32>) -> vec4f {
    var blocks: array<vec3f, 9>;
    for (var i = 0; i < 9; i++) {
        let offset = vec2i(i % 3 - 1, i / 3 - 1) * BLOCK_STRIDE_PX;
        blocks[i] = core_load(flatness, ctx.px + offset).xyz;
    }
    var floor_of_axes: vec3f;
    for (var axis = 0; axis < 3; axis++) {
        var of_axis: array<f32, 9>;
        for (var i = 0; i < 9; i++) { of_axis[i] = blocks[i][axis]; }
        floor_of_axes[axis] = quiet_rank_of_nine(of_axis) / THIRD_QUIETEST_OF_NINE_UNEXPLAINED_ENERGIES_PER_PIXEL_VARIANCE;
    }
    return vec4f(floor_of_axes, 1.0);
}
