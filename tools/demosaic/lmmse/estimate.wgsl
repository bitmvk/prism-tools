#include "shared/mosaic.wgsl"

const GREEN: u32 = 1u;
const SIDE: i32 = 4;
const WINDOW: f32 = 9.0;
const SMALLEST_VARIANCE: f32 = 1e-10;

struct Estimate {
    difference: f32,
    error_variance: f32,
}

fn least_squares_along(px: vec2i, step: vec2i, axis: i32, trend: texture_2d<f32>) -> Estimate {
    var trend_sum = 0.0;
    var trend_squares = 0.0;
    var noise_squares = 0.0;
    for (var i = -SIDE; i <= SIDE; i++) {
        let site = mirrored_load(trend, px + i * step);
        let smooth_difference = site[axis];
        let noise = site[axis + 2] - smooth_difference;
        trend_sum += smooth_difference;
        trend_squares += smooth_difference * smooth_difference;
        noise_squares += noise * noise;
    }
    let mean = trend_sum / WINDOW;
    let signal_variance = max(trend_squares / WINDOW - mean * mean, 0.0);
    let noise_variance = noise_squares / WINDOW + SMALLEST_VARIANCE;
    let gain = signal_variance / (signal_variance + noise_variance);
    let observed = textureLoad(trend, px, 0)[axis + 2];
    return Estimate(mean + gain * (observed - mean), gain * noise_variance + SMALLEST_VARIANCE);
}

fn run(ctx: PassCtx, p: Params, trend: texture_2d<f32>) -> f32 {
    if (core_cfa(ctx.px) == GREEN) { return 0.0; }
    let row = least_squares_along(ctx.px, vec2i(1, 0), 0, trend);
    let column = least_squares_along(ctx.px, vec2i(0, 1), 1, trend);
    return (row.difference * column.error_variance + column.difference * row.error_variance)
        / (row.error_variance + column.error_variance);
}
