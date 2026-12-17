# Prism Tools

Every tool in [Prism](https://github.com/bitmvk/prism) lives here: tone, color, curves, geometry,
masks, demosaicing, lens corrections and the rest. Prism bundles a pinned copy of this repo, so
all of them work offline from the first launch, and checks its releases for newer versions
(Settings › Tool sources).

Each directory under `tools/` with a `tool.toml` is one tool: a manifest, WGSL shaders, and Luau
hooks where it needs them. `tools/shared/` holds WGSL modules that several tools include; a
release packs each tool with the modules it uses.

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
./release.sh           # writes dist/v<VERSION>/{<tool id>.zip,...,tools.json}
./release.sh --upload  # creates the GitHub release v<VERSION> and uploads them
```

Raise `VERSION` first. Prism offers every tool that changed in a release newer than the copy it
bundles; unchanged tools are not offered again. When the changed tools need a newer Prism, raise
`OLDEST_APP` to its version: older apps then say they need an update instead of installing them.

Raise a tool's own `version` only when its saved values change meaning, with a `migrate` step
from every earlier version.

To bundle a release in Prism, move its `prism-tools` submodule to that commit.
