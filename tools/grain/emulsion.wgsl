const OCTAVES: i32 = 6;
const CRYSTALS_PER_CELL: u32 = 2u;
const FINEST_PITCH_PER_GRAIN_SIZE: f32 = 1.5;
const STRENGTH_KEPT_PER_OCTAVE: f32 = 0.5;
const CRYSTAL_ENERGY: f32 = 0.26928;
const ENERGY_OF_ALL_OCTAVES: f32 = 1.33301;
const UNIT_SPREAD_OF_A_UNIFORM_VALUE: f32 = 1.7320508;
const PITCHES_PER_PIXEL_THAT_START_HIDING_AN_OCTAVE: f32 = 1.5;
const PITCHES_PER_PIXEL_THAT_HIDE_AN_OCTAVE: f32 = 2.0;
const SHARED_LAYER: u32 = 0u;
const COLOR_LAYERS: u32 = 1u;

struct Emulsion { shared_layer: f32, color_layers: vec3f, variance: f32 }

fn mixed_bits(seed: vec4u) -> vec4u {
    var v = seed * 1664525u + 1013904223u;
    v.x += v.y * v.w;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    v.w += v.y * v.z;
    v ^= v >> vec4u(16u);
    v.x += v.y * v.w;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    v.w += v.y * v.z;
    return v;
}

fn unit_interval(bits: vec4u) -> vec4f {
    return vec4f(bits >> vec4u(8u)) / 16777216.0;
}

fn crystal_shape(distance_squared: f32) -> f32 {
    if (distance_squared >= 1.0) { return 0.0; }
    let inside = 1.0 - distance_squared;
    return inside * inside * (1.0 - 4.0 * distance_squared);
}

fn contrast_left_by_a_pixel(pitches_per_pixel: f32) -> f32 {
    let squared = pitches_per_pixel * pitches_per_pixel;
    let averaged = 1.0 / (1.0 + 1.27 * squared + 0.43 * squared * squared);
    return averaged * (1.0 - smoothstep(PITCHES_PER_PIXEL_THAT_START_HIDING_AN_OCTAVE, PITCHES_PER_PIXEL_THAT_HIDE_AN_OCTAVE, pitches_per_pixel));
}

fn centred(uniform_values: vec3f) -> vec3f {
    return (uniform_values * 2.0 - 1.0) * UNIT_SPREAD_OF_A_UNIFORM_VALUE;
}

fn crystals_around(at_source_px: vec2f, pitch: f32, octave: u32, colored: bool) -> vec4f {
    let at = at_source_px / pitch;
    let home = vec2i(floor(at));
    var sum = vec4f(0.0);
    for (var y = -1; y <= 1; y++) {
        for (var x = -1; x <= 1; x++) {
            let cell = home + vec2i(x, y);
            for (var crystal = 0u; crystal < CRYSTALS_PER_CELL; crystal++) {
                let place = octave * CRYSTALS_PER_CELL + crystal;
                let bits = mixed_bits(vec4u(bitcast<vec2u>(cell), place, SHARED_LAYER));
                let random = unit_interval(bits);
                let offset = vec2f(cell) + random.xy - at;
                let shape = crystal_shape(dot(offset, offset));
                if (shape != 0.0) {
                    sum.a += shape * centred(random.zzz).x;
                    if (colored) {
                        let layers = unit_interval(mixed_bits(vec4u(bitcast<vec2u>(cell), place, COLOR_LAYERS)));
                        sum += vec4f(shape * centred(layers.xyz), 0.0);
                    }
                }
            }
        }
    }
    return sum;
}

fn emulsion_at(at_source_px: vec2f, grain_size_source_px: f32, pixel_source_px: f32, colored: bool) -> Emulsion {
    let unit_contrast = 1.0 / sqrt(f32(CRYSTALS_PER_CELL) * CRYSTAL_ENERGY * ENERGY_OF_ALL_OCTAVES);
    var sum = vec4f(0.0);
    var variance = 0.0;
    var strength = 1.0;
    var pitch = FINEST_PITCH_PER_GRAIN_SIZE * grain_size_source_px;
    for (var octave = 0; octave < OCTAVES; octave++) {
        let seen = strength * contrast_left_by_a_pixel(pixel_source_px / pitch);
        if (seen > 0.0) {
            sum += crystals_around(at_source_px, pitch, u32(octave), colored) * seen;
            variance += seen * seen / ENERGY_OF_ALL_OCTAVES;
        }
        strength *= STRENGTH_KEPT_PER_OCTAVE;
        pitch *= 2.0;
    }
    return Emulsion(sum.a * unit_contrast, sum.rgb * unit_contrast, variance);
}
