#include "shared/covered_light.wgsl"
#include "shared/gaussian.wgsl"
#include "shared/rec2020.wgsl"
#include "softening.wgsl"
#include "emulsion.wgsl"

const DENSITY_SPREAD_AT_FULL_AMOUNT: f32 = 0.34;
const LIGHT_WITH_THE_MOST_VISIBLE_GRAIN: f32 = 0.095;
const LEAST_COVERAGE_WORTH_MEASURING: f32 = 1e-5;

fn density_response(light: vec4f) -> vec4f {
    let from_peak = max(light, vec4f(0.0)) / LIGHT_WITH_THE_MOST_VISIBLE_GRAIN;
    return 2.0 * from_peak / (1.0 + from_peak * from_peak);
}

fn run(ctx: PassCtx, p: Params, light: texture_2d<f32>) -> vec4f {
    let original = textureLoad(core_input, ctx.px, 0);
    if (p.amount == 0.0) { return original; }
    let softened_light = gaussian_along(light, ctx.px, vec2i(0, 1), softening_sigma(p));
    let softened = rec2020_from_working(light_per_coverage(softened_light, original.rgb, LEAST_COVERAGE_WORTH_MEASURING));

    let source_px = core_source_px(1.0);
    let at_source_px = (vec2f(ctx.px + core_origin()) + 0.5) / source_px;
    let emulsion = emulsion_at(at_source_px, p.size / source_px, 1.0 / source_px, p.color > 0.0);

    let color_share = p.color / 100.0;
    let layers = vec2f(1.0 - color_share, color_share);
    let layer_weights = layers / length(layers);
    let response = density_response(vec4f(softened, rec2020_luminance(softened))) * p.amount / 100.0 * DENSITY_SPREAD_AT_FULL_AMOUNT;
    let shared_density = layer_weights.x * response.a;
    let color_density = layer_weights.y * response.rgb;

    let density = shared_density * emulsion.shared_layer + color_density * emulsion.color_layers;
    let variance = (shared_density * shared_density + color_density * color_density) * emulsion.variance;
    return vec4f(working_from_rec2020(softened * exp(density - 0.5 * variance)), original.a);
}
