fn gaussian_up_to_texel(last: vec2i, t: texture_2d<f32>, texel: vec2i, along: vec2i, sigma: f32, cutoff_sigmas: f32) -> vec4f {
    let inv_two_sigma2 = 1.0 / (2.0 * sigma * sigma);
    var sum = textureLoad(t, clamp(texel, vec2i(0), last), 0);
    var weights = 1.0;
    for (var i = 1; i <= i32(ceil(sigma * cutoff_sigmas)); i++) {
        let weight = exp(-f32(i * i) * inv_two_sigma2);
        let ahead = textureLoad(t, clamp(texel + along * i, vec2i(0), last), 0);
        let behind = textureLoad(t, clamp(texel - along * i, vec2i(0), last), 0);
        sum += (ahead + behind) * weight;
        weights += 2.0 * weight;
    }
    return sum / weights;
}

fn clamped_gaussian(t: texture_2d<f32>, px: vec2i, along: vec2i, sigma: f32, cutoff_sigmas: f32) -> vec4f {
    return gaussian_up_to_texel(vec2i(textureDimensions(t)) - 1, t, px, along, sigma, cutoff_sigmas);
}
