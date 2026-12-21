const BLOCK_RADIUS_PX: i32 = 1;
const NEIGHBOURS: f32 = 9.0;
const SMALLEST_GRADIENT_ENERGY_PER_PIXEL_VARIANCE: f32 = 0.2992;
const FINEST_ENERGY_ABOVE_THE_NEXT_PER_PIXEL_VARIANCE: f32 = 0.7496;

struct Gradient {
    across: vec3f,
    down: vec3f,
}

fn gradient_at(opponent: texture_2d<f32>, px: vec2i) -> Gradient {
    let across = core_load(opponent, px + vec2i(1, 0)).xyz - core_load(opponent, px - vec2i(1, 0)).xyz;
    let down = core_load(opponent, px + vec2i(0, 1)).xyz - core_load(opponent, px - vec2i(0, 1)).xyz;
    return Gradient(across * 0.5, down * 0.5);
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
    var across_squared = vec3f(0.0);
    var crossed = vec3f(0.0);
    var down_squared = vec3f(0.0);
    for (var y = -BLOCK_RADIUS_PX; y <= BLOCK_RADIUS_PX; y++) {
        for (var x = -BLOCK_RADIUS_PX; x <= BLOCK_RADIUS_PX; x++) {
            let g = gradient_at(opponent, ctx.px + vec2i(x, y));
            across_squared += g.across * g.across;
            crossed += g.across * g.down;
            down_squared += g.down * g.down;
        }
    }
    let across_the_grain = energy_across_the_grain(across_squared, crossed, down_squared) / NEIGHBOURS;
    let finer_than_structure = energy_finer_than_structure(finest_energy, next_energy, ctx.px);
    let unexplained_by_lines = across_the_grain / SMALLEST_GRADIENT_ENERGY_PER_PIXEL_VARIANCE;
    let unexplained_by_scale = finer_than_structure / FINEST_ENERGY_ABOVE_THE_NEXT_PER_PIXEL_VARIANCE;
    return vec4f(min(unexplained_by_lines, unexplained_by_scale), 1.0);
}
