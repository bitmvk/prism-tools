#include "core/falloff.wgsl"

const NARROWEST_RAMP_RENDER_PX = 1.0;
const NO_DIRECTION_WITHIN_RADII = 1e-6;

fn apply(px: vec4f, ctx: PixelCtx, p: Params) -> f32 {
    let a = radians(-p.angle);
    let ca = cos(a);
    let sa = sin(a);
    let d0 = ctx.pos - p.center;
    let d = vec2f(d0.x * ca - d0.y * sa, d0.x * sa + d0.y * ca);
    let radii = vec2f(p.radius_x, p.radius_y);
    let q = d / radii;
    let r = length(q);
    let radii_per_pt = length(q / radii) / max(r, NO_DIRECTION_WITHIN_RADII);
    let narrowest = NARROWEST_RAMP_RENDER_PX * radii_per_pt / core_px_per_pt();
    let feather = p.feather / 100.0;
    let middle = 1.0 - 0.5 * feather;
    let half_width = 0.5 * max(feather, narrowest);
    return 1.0 - core_smootherstep(middle - half_width, middle + half_width, r);
}
