# Prism Noise Reduction

A noise reduction tool for [Prism](https://github.com/bitmvk/prism), published as a tool source.

In Prism, add the source `bitmvk/prism-noise-reduction`, then install **Noise Reduction** (Detail).

| Slider | What it does |
|---|---|
| Luminance | Smooths grain in brightness while keeping edges (edge-aware bilateral filter) |
| Color | Removes colour blotches; works over a wider area, guided by brightness edges |
| Radius | Size of the noise being removed, in source pixels (colour uses 4× this) |

The filter runs in two separable passes on a variance-stabilised (square-root) signal, so
shadow and highlight noise are treated alike. All sliders at 0 leave the photo untouched.

## Releasing

```sh
./release.sh v0.1.0           # writes dist/v0.1.0/{bitmvk.noise_reduction.zip,tools.json}
./release.sh v0.1.0 --upload  # creates the GitHub release and uploads them
```

Bump `version` in `noise_reduction/tool.toml` when the tool changes so Prism offers the update.
