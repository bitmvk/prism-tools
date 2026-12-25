const MOST_TIMES_SMALLER: i32 = 8;
const WIDEST_RADIUS_AT_FULL_SIZE_PX: f32 = 5.0;
const WIDEST_RADIUS_AT_HALF_SIZE_PX: f32 = 16.0;
const WIDEST_RADIUS_AT_QUARTER_SIZE_PX: f32 = 32.0;

fn times_smaller_for(radius: f32) -> i32 {
    if (radius <= WIDEST_RADIUS_AT_FULL_SIZE_PX) { return 1; }
    if (radius <= WIDEST_RADIUS_AT_HALF_SIZE_PX) { return 2; }
    if (radius <= WIDEST_RADIUS_AT_QUARTER_SIZE_PX) { return 4; }
    return MOST_TIMES_SMALLER;
}
