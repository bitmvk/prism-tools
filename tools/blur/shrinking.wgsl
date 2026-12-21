const WIDEST_SIGMA_PER_TIMES_SMALLER: f32 = 16.0 / 3.0;
const SMALLEST: i32 = 8;

fn times_smaller_for(sigma: f32) -> i32 {
    for (var times = 1; times < SMALLEST; times *= 2) {
        if (sigma <= f32(times) * WIDEST_SIGMA_PER_TIMES_SMALLER) { return times; }
    }
    return SMALLEST;
}

fn variance_of_shrinking_and_enlarging(times_smaller: f32) -> f32 {
    let tent_and_spline = 0.5 * times_smaller * times_smaller;
    let between_tent_samples = 1.0 / 12.0;
    return tent_and_spline + between_tent_samples;
}

fn sigma_left_once_smaller(sigma: f32, times_smaller: i32) -> f32 {
    let times = f32(times_smaller);
    return sqrt(sigma * sigma - variance_of_shrinking_and_enlarging(times)) / times;
}
