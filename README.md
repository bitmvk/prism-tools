# Prism Tools

Extra tools for [Prism](https://github.com/bitmvk/prism), published as a tool source.

In Prism, add the source `bitmvk/prism-tools`, then install the tools you want.

If you added the old `bitmvk/prism-noise-reduction` source, remove it first: both publish the
`bitmvk` tools, and Prism allows one source for each namespace. Removing it also removes Noise
Reduction, so install it again from here; saved edits that use it then work as before.

## Blur (Effects)

| Slider | What it does |
|---|---|
| Radius | Strength of the Gaussian blur (its standard deviation), in source pixels |
| Amount | Mixes the blurred photo over the original; lower it for a soft glow |

Radius at 0 leaves the photo untouched. Large radii are blurred at an eighth of the size, so
they stay fast. To blur part of a photo, put the tool in a mask.

## Noise Reduction (Detail)

| Slider | What it does |
|---|---|
| Luminance | Smooths grain in brightness while keeping edges (edge-aware bilateral filter) |
| Color | Removes colour blotches; works over a wider area, guided by brightness edges |
| Radius | Size of the noise being removed, in source pixels (colour uses 4× this) |

The filter runs in two separable passes on a variance-stabilised (square-root) signal, so
shadow and highlight noise are treated alike. Luminance and Color at 0 leave the photo untouched.

## Releasing

```sh
./release.sh v0.1.0           # writes dist/v0.1.0/{<tool id>.zip,...,tools.json}
./release.sh v0.1.0 --upload  # creates the GitHub release and uploads them
```

Each directory with a `tool.toml` is one tool. Bump its `version` when the tool changes so
Prism offers the update.
