const STOPS_ADDED_AT_FULL_STRENGTH: f32 = 5.0;
const DARKEST_HIGHLIGHT: f32 = 0.5;
const CERTAIN_HIGHLIGHT: f32 = 1.0;
const LEAST_TIMES_BRIGHTER_THAN_ITS_SURROUNDINGS: f32 = 1.5;
const CLEARLY_TIMES_BRIGHTER_THAN_ITS_SURROUNDINGS: f32 = 4.0;
const SMALLEST_RADIUS_WITH_FULL_BOOST_SOURCE_PX: f32 = 4.0;

fn brightest_channel(rgb: vec3f) -> f32 {
    return max(rgb.r, max(rgb.g, rgb.b));
}

fn highlight_gain(light: f32, surroundings: f32, p: Params) -> f32 {
    let bright = smoothstep(DARKEST_HIGHLIGHT, CERTAIN_HIGHLIGHT, light);
    var stands_out = select(0.0, 1.0, light > 0.0);
    if (surroundings > 0.0) {
        stands_out = smoothstep(
            LEAST_TIMES_BRIGHTER_THAN_ITS_SURROUNDINGS * surroundings,
            CLEARLY_TIMES_BRIGHTER_THAN_ITS_SURROUNDINGS * surroundings,
            light);
    }
    let radius_source_px = p.radius / core_source_px(1.0);
    let strength = p.highlights / 100.0 * smoothstep(0.0, SMALLEST_RADIUS_WITH_FULL_BOOST_SOURCE_PX, radius_source_px);
    return 1.0 + (exp2(STOPS_ADDED_AT_FULL_STRENGTH * strength) - 1.0) * bright * stands_out;
}
