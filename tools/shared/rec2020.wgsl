#include "core/srgb.wgsl"

const REC2020_FROM_REC709 = mat3x3f(
    vec3f(0.6274039, 0.06909729, 0.01639144),
    vec3f(0.32928304, 0.9195404, 0.08801331),
    vec3f(0.04331307, 0.01136232, 0.89559525));
const REC709_FROM_REC2020 = mat3x3f(
    vec3f(1.660491, -0.12455047, -0.01815076),
    vec3f(-0.58764114, 1.1328999, -0.1005789),
    vec3f(-0.07284986, -0.00834942, 1.11872966));

fn rec2020_from_working(rgb: vec3f) -> vec3f { return REC2020_FROM_REC709 * core_to_srgb_linear(rgb); }
fn working_from_rec2020(rgb: vec3f) -> vec3f { return core_from_srgb_linear(REC709_FROM_REC2020 * rgb); }
fn rec2020_luminance(rgb: vec3f) -> f32 { return dot(rgb, vec3f(0.2627002, 0.6779981, 0.0593017)); }
