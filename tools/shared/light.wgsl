const LIGHT_OF_MIDDLE_GREY = 0.18;
const DARKEST_LIGHT_TOLD_APART = 0.0000152587890625;
const DARKEST_LIGHT_WITH_A_COLOUR = 1e-30;

fn light_dominated_by_the_brightest_channel(rgb: vec3f) -> f32 {
    let positive = max(rgb, vec3f(0.0));
    let brightest = max(positive.r, max(positive.g, positive.b));
    if (brightest <= DARKEST_LIGHT_WITH_A_COLOUR) { return 0.0; }
    let share = positive / brightest;
    let squared = share * share;
    return brightest * dot(squared, share) / (squared.r + squared.g + squared.b);
}

fn ev_from_middle_grey(light: f32) -> f32 {
    return log2(max(light, DARKEST_LIGHT_TOLD_APART) / LIGHT_OF_MIDDLE_GREY);
}

fn light_ev(rgb: vec3f) -> f32 {
    return ev_from_middle_grey(light_dominated_by_the_brightest_channel(rgb));
}
