const NEIGHBOURS: f32 = 9.0;
const SMALLEST_GRADIENT_ENERGY_PER_PIXEL_VARIANCE: f32 = 0.2992;
const FINEST_ENERGY_ABOVE_THE_NEXT_PER_PIXEL_VARIANCE: f32 = 0.7496;

struct Row {
    left: vec3f,
    centre: vec3f,
    right: vec3f,
}

struct StructureTensor {
    across_squared: vec3f,
    crossed: vec3f,
    down_squared: vec3f,
}

fn middle_of_row(opponent: texture_2d<f32>, px: vec2i, dy: i32) -> Row {
    return Row(
        core_load(opponent, px + vec2i(-1, dy)).xyz,
        core_load(opponent, px + vec2i(0, dy)).xyz,
        core_load(opponent, px + vec2i(1, dy)).xyz,
    );
}

fn with_gradient(t: StructureTensor, across_step: vec3f, down_step: vec3f) -> StructureTensor {
    let across = across_step * 0.5;
    let down = down_step * 0.5;
    return StructureTensor(t.across_squared + across * across, t.crossed + across * down, t.down_squared + down * down);
}

fn with_gradients_of_row(
    t: StructureTensor, opponent: texture_2d<f32>, px: vec2i, dy: i32, above: Row, row: Row, below: Row
) -> StructureTensor {
    let far_left = core_load(opponent, px + vec2i(-2, dy)).xyz;
    let far_right = core_load(opponent, px + vec2i(2, dy)).xyz;
    var sum = with_gradient(t, row.centre - far_left, below.left - above.left);
    sum = with_gradient(sum, row.right - row.left, below.centre - above.centre);
    return with_gradient(sum, far_right - row.centre, below.right - above.right);
}

fn structure_tensor_around(opponent: texture_2d<f32>, px: vec2i) -> StructureTensor {
    let two_above = middle_of_row(opponent, px, -2);
    let above = middle_of_row(opponent, px, -1);
    let here = middle_of_row(opponent, px, 0);
    let below = middle_of_row(opponent, px, 1);
    let two_below = middle_of_row(opponent, px, 2);
    var t = StructureTensor(vec3f(0.0), vec3f(0.0), vec3f(0.0));
    t = with_gradients_of_row(t, opponent, px, -1, two_above, above, here);
    t = with_gradients_of_row(t, opponent, px, 0, above, here, below);
    return with_gradients_of_row(t, opponent, px, 1, here, below, two_below);
}

fn energy_across_the_grain(across_squared: vec3f, crossed: vec3f, down_squared: vec3f) -> vec3f {
    let middle = (across_squared + down_squared) * 0.5;
    let half_difference = (across_squared - down_squared) * 0.5;
    let spread = sqrt(half_difference * half_difference + crossed * crossed);
    return max(middle - spread, vec3f(0.0));
}

fn energy_finer_than_structure(finest: texture_2d<f32>, next: texture_2d<f32>, px: vec2i) -> vec3f {
    return max(textureLoad(finest, px, 0).xyz - textureLoad(next, px, 0).xyz, vec3f(0.0));
}

fn run(
    ctx: PassCtx, p: Params, opponent: texture_2d<f32>, finest_energy: texture_2d<f32>, next_energy: texture_2d<f32>
) -> vec4f {
    let t = structure_tensor_around(opponent, ctx.px);
    let across_the_grain = energy_across_the_grain(t.across_squared, t.crossed, t.down_squared) / NEIGHBOURS;
    let finer_than_structure = energy_finer_than_structure(finest_energy, next_energy, ctx.px);
    let unexplained_by_lines = across_the_grain / SMALLEST_GRADIENT_ENERGY_PER_PIXEL_VARIANCE;
    let unexplained_by_scale = finer_than_structure / FINEST_ENERGY_ABOVE_THE_NEXT_PER_PIXEL_VARIANCE;
    return vec4f(min(unexplained_by_lines, unexplained_by_scale), 1.0);
}
