const KERNEL_REACH_IN_RADII: f32 = 1.2;

struct DiscComponent { decay: f32, turn: f32, real_share: f32, imaginary_share: f32 }

const DISC_COMPONENTS: i32 = 3;

fn disc_component(which: i32) -> DiscComponent {
    switch which {
        case 0: { return DiscComponent(3.495160, 1.804083, -0.473370, 11.462479); }
        case 1: { return DiscComponent(3.058919, 5.837722, 1.802987, -2.479154); }
        default: { return DiscComponent(2.199062, 10.497341, -0.357063, -0.112991); }
    }
}

fn disc_wave(component: DiscComponent, taps_away: i32, radius: f32) -> vec2f {
    let at = f32(taps_away) / radius;
    let turned = component.turn * at * at;
    return exp(-component.decay * at * at) * vec2f(cos(turned), sin(turned));
}

fn disc_taps_each_side(radius: f32) -> i32 {
    return i32(floor(radius * KERNEL_REACH_IN_RADII));
}
