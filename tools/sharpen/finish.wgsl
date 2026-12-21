#include "kernel.wgsl"

const NOISE_STOPS_AT_FULL_STRENGTH = 0.2;
const LIGHT_OF_MIDDLE_GREY = 0.18;
const HALO_STOPS_AT_FULL_STRENGTH = 1.0;

struct Surroundings {
    lowest: f32,
    highest: f32,
    detail_energy: f32,
}

fn surroundings_without(here: f32, levels: texture_2d<f32>, px: vec2i, sigma: f32) -> Surroundings {
    let total = sharpen_weights_total(sigma);
    let beside = sharpen_falloff(sigma, 1) / (total * total);
    let diagonal = beside * sharpen_falloff(sigma, 1);
    var around = Surroundings(1e9, -1e9, 0.0);
    var peak_energy = 0.0;
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            if (x == 0 && y == 0) { continue; }
            let neighbour = core_load(levels, px + vec2i(x, y)).xy;
            let share_of_here = select(beside, diagonal, x != 0 && y != 0);
            let base_without_here = (neighbour.y - share_of_here * here) / (1.0 - share_of_here);
            let detail = neighbour.x - base_without_here;
            let energy = detail * detail;
            around.lowest = min(around.lowest, neighbour.x);
            around.highest = max(around.highest, neighbour.x);
            around.detail_energy += energy;
            peak_energy = max(peak_energy, energy);
        }
    }
    around.detail_energy = (around.detail_energy - peak_energy) / 7.0;
    return around;
}

fn share_above_noise(detail_energy: f32, base: f32, noise: f32) -> f32 {
    let noise_stops_at_middle_grey = noise / 100.0 * NOISE_STOPS_AT_FULL_STRENGTH;
    let shot_noise_energy = noise_stops_at_middle_grey * noise_stops_at_middle_grey * LIGHT_OF_MIDDLE_GREY / exp2(base);
    return max(0.0, 1.0 - 2.0 * shot_noise_energy / max(detail_energy, 1e-12));
}

fn limited_to_surroundings(boost: f32, here: f32, around: Surroundings, halo: f32) -> f32 {
    let room = max(0.0, select(here - around.lowest, around.highest - here, boost > 0.0));
    let beyond = abs(boost) - room;
    if (beyond <= 0.0) { return boost; }
    let allowed = halo / 100.0 * HALO_STOPS_AT_FULL_STRENGTH;
    return sign(boost) * (room + allowed * beyond / (allowed + beyond));
}

fn run(ctx: PassCtx, p: Params, levels: texture_2d<f32>) -> vec4f {
    let px = textureLoad(core_input, ctx.px, 0);
    let level = textureLoad(levels, ctx.px, 0).xy;
    let around = surroundings_without(level.x, levels, ctx.px, sharpen_sigma(p.radius));
    let above_noise = share_above_noise(around.detail_energy, level.y, p.noise);
    let boost = p.amount / 100.0 * above_noise * (level.x - level.y);
    return vec4f(px.rgb * exp2(limited_to_surroundings(boost, level.x, around, p.halo)), px.a);
}
