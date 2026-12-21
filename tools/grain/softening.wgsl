const SIGMA_PER_GRAIN_SIZE_AT_FULL_AMOUNT: f32 = 0.42;

fn softening_sigma(p: Params) -> f32 {
    return SIGMA_PER_GRAIN_SIZE_AT_FULL_AMOUNT * p.size * p.amount / 100.0;
}
