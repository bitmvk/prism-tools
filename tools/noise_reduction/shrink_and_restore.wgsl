#include "energy.wgsl"
#include "opponent.wgsl"
#include "shrink.wgsl"

const SHARE_OF_REMOVED_VARIANCE_LOST_BY_SQUARING: f32 = 0.25;
const SMALLEST_REMOVED_VARIANCE: f32 = 1e-14;

fn restored(original: vec4f, noise: vec4f) -> vec4f {
    if (all(noise == vec4f(0.0))) { return original; }
    let clean = rooted(original.rgb) - from_opponent(noise.xyz);
    let spread = sqrt(max(noise.w, SMALLEST_REMOVED_VARIANCE));
    let side_of_black = 2.0 * smoothstep(vec3f(-spread), vec3f(spread), clean) - 1.0;
    let light_lost_by_averaging_roots = SHARE_OF_REMOVED_VARIANCE_LOST_BY_SQUARING * noise.w * side_of_black;
    return vec4f(squared(clean) + light_lost_by_averaging_roots, original.a);
}

fn run(
    ctx: PassCtx, p: Params,
    smooth_0: texture_2d<f32>, smooth_1: texture_2d<f32>, smooth_2: texture_2d<f32>,
    smooth_3: texture_2d<f32>, smooth_4: texture_2d<f32>,
    energy_1: texture_2d<f32>, energy_2: texture_2d<f32>, pixel_noise: texture_2d<f32>
) -> vec4f {
    let px = ctx.px;
    let exponent = detail_exponent(p);
    let noise = textureLoad(pixel_noise, px, 0).xyz;
    var removed = vec4f(0.0);
    removed = with_noise_of_level(removed, 1, px, p, exponent, smooth_0, smooth_1, textureLoad(energy_1, px, 0).xyz, noise);
    removed = with_noise_of_level(removed, 2, px, p, exponent, smooth_1, smooth_2, textureLoad(energy_2, px, 0).xyz, noise);
    removed = with_noise_of_level(removed, 3, px, p, exponent, smooth_2, smooth_3, local_energy(smooth_2, smooth_3, px, 3).xyz, noise);
    removed = with_noise_of_level(removed, 4, px, p, exponent, smooth_3, smooth_4, local_energy(smooth_3, smooth_4, px, 4).xyz, noise);
    return restored(textureLoad(core_input, px, 0), removed);
}
