#include "core/cct.wgsl"
fn apply_white_balance(px: vec4f, temperature: f32, tint: f32, as_shot: vec2f) -> vec4f {
    if (temperature == as_shot.x && tint == as_shot.y) { return px; }
    return vec4f(core_redeveloped(px.rgb, temperature, -tint / 0.3), px.a);
}
