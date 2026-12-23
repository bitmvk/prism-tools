fn share_selected(chroma_apart: f32, farthest_selected: f32, feather_percent: f32) -> f32 {
    const NARROWEST_FEATHER = 1e-3;
    let feathered = farthest_selected * clamp(feather_percent / 100.0, NARROWEST_FEATHER, 1.0);
    return 1.0 - smoothstep(farthest_selected - feathered, farthest_selected, chroma_apart);
}
