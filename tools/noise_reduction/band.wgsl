fn spacing_of_level(level: i32) -> i32 {
    return 1 << u32(level - 1);
}

fn band_at(finer: texture_2d<f32>, smoother: texture_2d<f32>, px: vec2i) -> vec3f {
    return core_load(finer, px).xyz - core_load(smoother, px).xyz;
}
