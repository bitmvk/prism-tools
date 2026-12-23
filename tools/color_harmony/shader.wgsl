#include "core/oklab.wgsl"
#include "shared/gamut.wgsl"

const TURN = 6.28318530718;
const SEAM_REACH_BETWEEN_CENTERS = 0.16;
const GAP_THAT_LOSES_ALL_OF_IT = 0.7;
const CHROMA_LOST_HALFWAY_BETWEEN_ZONES = 0.5;
const GREYEST_CHROMA_WITH_A_HUE = 1e-5;

const SKIN_HUE = 0.95;
const SKIN_HUE_REACH = 0.42;
const SKIN_CHROMA_PER_LIGHTNESS = vec4f(0.015, 0.05, 0.19, 0.27);
const SKIN_KEPT = 0.9;

struct ZoneBeside { center_away: f32, half_width: f32 }
struct HueMove { turned: f32, halfway: f32 }

fn turned_forward(from_hue: f32, to_hue: f32) -> f32 {
    let turn = to_hue - from_hue;
    return turn - TURN * floor(turn / TURN);
}

fn turned_into(zone: ZoneBeside) -> f32 {
    return zone.center_away - zone.half_width * tanh(zone.center_away / zone.half_width);
}

fn move_into_the_zones(hue: f32, zones: CoreHueZones) -> HueMove {
    var behind = ZoneBeside(TURN, 1.0);
    var ahead = ZoneBeside(TURN, 1.0);
    for (var i = 0u; i < zones.count; i++) {
        let past_center = turned_forward(zones.centers[i], hue);
        if (past_center < behind.center_away) { behind = ZoneBeside(past_center, zones.half_widths[i]); }
        let before_center = TURN - past_center;
        if (before_center < ahead.center_away) { ahead = ZoneBeside(before_center, zones.half_widths[i]); }
    }
    let between_centers = behind.center_away + ahead.center_away;
    let gap = max(between_centers - behind.half_width - ahead.half_width, 1e-3);
    let seam = behind.half_width + gap * 0.5;
    let seam_reach = min(SEAM_REACH_BETWEEN_CENTERS * between_centers, min(seam, between_centers - seam));
    let goes_forward = smoothstep(seam - seam_reach, seam + seam_reach, behind.center_away);
    let place_in_gap = saturate((behind.center_away - behind.half_width) / gap);
    let width_of_gap = min(gap / GAP_THAT_LOSES_ALL_OF_IT, 1.0);
    return HueMove(
        mix(-turned_into(behind), turned_into(ahead), goes_forward),
        4.0 * place_in_gap * (1.0 - place_in_gap) * width_of_gap,
    );
}

fn skin_share(lab: vec3f, chroma: f32, hue: f32) -> f32 {
    let past_skin = turned_forward(SKIN_HUE, hue);
    let from_skin = min(past_skin, TURN - past_skin) / SKIN_HUE_REACH;
    let hue_share = 1.0 - smoothstep(0.55, 1.0, from_skin);
    let colourfulness = chroma / max(lab.x, 1e-4);
    let band = SKIN_CHROMA_PER_LIGHTNESS;
    return hue_share * smoothstep(band.x, band.y, colourfulness) * (1.0 - smoothstep(band.z, band.w, colourfulness));
}

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> vec4f {
    let lab = core_to_oklab(px.rgb);
    let chroma = length(lab.yz);
    if (p.amount <= 0.0 || chroma <= GREYEST_CHROMA_WITH_A_HUE) { return px; }
    let hue = atan2(lab.z, lab.y);
    var amount = p.amount * 0.01;
    if (p.protect_skin != 0u) { amount *= 1.0 - SKIN_KEPT * skin_share(lab, chroma, hue); }
    let moved = move_into_the_zones(hue, p.zones);
    let new_hue = hue + moved.turned * amount;
    let new_chroma = chroma * (1.0 - CHROMA_LOST_HALFWAY_BETWEEN_ZONES * moved.halfway * amount);
    let harmonized = vec3f(lab.x, new_chroma * vec2f(cos(new_hue), sin(new_hue)));
    let held = oklab_no_further_outside_the_gamut(harmonized, lab);
    return vec4f(core_from_oklab(held), px.a);
}
