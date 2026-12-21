const HAZE_MAP_HEADER_FLOATS = 2u;
const HAZE_GUIDE_BRIGHTEST = 4.0;
const HAZE_LARGEST_GAIN = 4.0;
const HAZE_SHARE_OF_DARKEST_CHANNEL_REMOVED_AT_MOST = 0.98;
const HAZE_COLOUR_RECOVERY = 0.6;
const HAZE_ADDED_AT_LEAST_THIS_BRIGHT = 0.65;

fn haze_darkest(rgb: vec3f) -> f32 { return min(rgb.r, min(rgb.g, rgb.b)); }

fn haze_guide(relative_to_air: vec3f) -> f32 {
    let positive = max(relative_to_air, vec3f(0.0));
    return sqrt(min((positive.r + positive.g + positive.b) / 3.0, HAZE_GUIDE_BRIGHTEST));
}

fn haze_line(cell: vec2i, cells: vec2i) -> vec2f {
    let within = vec2u(clamp(cell, vec2i(0), cells - 1));
    let at = HAZE_MAP_HEADER_FLOATS + 2u * (within.y * u32(cells.x) + within.x);
    return vec2f(core_probe_data(at), core_probe_data(at + 1u));
}

fn haze_at(pos: vec2f, relative_to_air: vec3f) -> f32 {
    let cells = vec2i(i32(core_probe_data(0u)), i32(core_probe_data(1u)));
    let at = pos / core_frame_size() * vec2f(cells) - 0.5;
    let corner = vec2i(floor(at));
    let within = at - floor(at);
    let above = mix(haze_line(corner, cells), haze_line(corner + vec2i(1, 0), cells), within.x);
    let below = mix(haze_line(corner + vec2i(0, 1), cells), haze_line(corner + vec2i(1, 1), cells), within.x);
    let line = mix(above, below, within.y);
    let haze = clamp(line.x * haze_guide(relative_to_air) + line.y, 0.0, 1.0);
    let brighter_than_air = smoothstep(1.0, 2.0, haze_darkest(relative_to_air));
    return haze * (1.0 - brighter_than_air);
}

fn haze_share_removed(strength: f32) -> f32 {
    let gain_where_all_is_haze = 1.0 + strength * (HAZE_LARGEST_GAIN - 1.0);
    return 1.0 - 1.0 / gain_where_all_is_haze;
}

fn without_haze(rgb: vec3f, air: vec3f, haze: f32, strength: f32) -> vec3f {
    let keeps_channels_positive = 1.0 - HAZE_SHARE_OF_DARKEST_CHANNEL_REMOVED_AT_MOST * haze_darkest(rgb / air);
    let clear_share = min(max(1.0 - haze_share_removed(strength) * haze, keeps_channels_positive), 1.0);
    let recovered = (rgb - air) / clear_share + air;
    let light = core_luminance(rgb);
    if (light <= 0.0) { return recovered; }
    let air_light = core_luminance(air);
    let recovered_light = max((light - air_light) / clear_share + air_light, 0.0);
    return mix(rgb * (recovered_light / light), recovered, HAZE_COLOUR_RECOVERY);
}

fn with_more_haze(rgb: vec3f, air: vec3f, haze: f32, strength: f32) -> vec3f {
    let veil = strength * mix(0.35, 0.75, haze);
    let bright_air = air * max(1.0, HAZE_ADDED_AT_LEAST_THIS_BRIGHT / core_luminance(air));
    return mix(rgb, bright_air, veil);
}
