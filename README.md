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

Radius at 0 leaves the photo untouched. Large radii are blurred at a half, a quarter or an eighth
of the size, so they stay fast, and the steps between the sizes do not show. To blur part of a
photo, put the tool in a mask: only light the mask covers is gathered, so a sharp subject does
not bleed into its blurred background.

## Lens Blur (Effects)

| Slider | What it does |
|---|---|
| Radius | Radius of the disc every point of light becomes, in source pixels |
| Highlights | Brightens small lights that stand out from their surroundings before they spread, up to five stops |

Small lights turn into evenly lit discs with a clear rim, as behind a fast lens. Masks work as
they do for Blur.

## Grain (Effects)

| Slider | What it does |
|---|---|
| Amount | Strength of the grain |
| Size | Size of the finest crystals, in source pixels |
| Color | 0 is one silver layer for all colours; raising it gives red, green and blue crystals of their own |

The grain is a change of film density, strongest in the upper shadows and midtones and gone in deep
black and blown highlights. It belongs to the photo, so zooming in enlarges the same crystals, and a
smaller export shows what shrinking the full-size photo would. Detail finer than the crystals softens with the
Amount. Neither slider changes how bright an area is.

## Vignette (Effects)

| Slider | What it does |
|---|---|
| Amount | Two stops darker at -100, two stops brighter at 100, reached exactly in the corners |
| Midpoint | How far from the centre the change sits |
| Roundness | -100 follows the rectangle of the frame, 0 is an ellipse, 100 is a circle |
| Feather | Width of the transition |
| Highlights | Keeps bright light from turning grey when darkening and from clipping when brightening |

## Geometry

Turning, keystone and lens corrections read the photo through one filter: a cubic that keeps fine detail crisp and
does not overshoot at strong edges. Where the photo gets smaller the filter widens, so fine
patterns average out instead of turning into moiré.

## Noise Reduction (Detail)

| Slider | What it does |
|---|---|
| Luminance | Removes grain in brightness |
| Color | Removes colour blotches |
| Detail | Keeps more fine texture when raised, smooths more when lowered |

The photo is split into four sizes of detail, and at each size only what rises above the noise
there is kept. The noise is measured from the photo itself, in its flattest areas, so the same
setting suits a clean and a noisy photo, a raw and a JPEG, and the photo after any tool. Prism
adds it below tools that change brightness. Luminance and Color at 0 leave the photo untouched.

## Raw Noise Reduction (RAW)

| Slider | What it does |
|---|---|
| Noise reduction | How much sensor noise is removed before demosaicing; 0 is off |

Shown in the RAW panel of raw photos. It cleans each colour of the sensor on its own, before the
colours are mixed, using the noise profile the camera recorded, or noise measured from the sensor
data and its ISO, so noise is gone before demosaicing can turn it into coloured worms. Deep shadows keep their light and do not turn
magenta. It is part of developing the raw, so edits in the stack do not run it again.

## Tone (Light)

The sliders apply in this order: Exposure, Highlights, Shadows, Black and White Point, Whites,
Blacks, Contrast. No combination makes a brighter tone darker than a darker one. Highlights and
Shadows follow the light of the area around a pixel and stop at strong edges, so texture keeps its
contrast. Black Point and White Point are percentages of perceived brightness.

## Presence (Light)

| Slider | What it does |
|---|---|
| Saturation | Scales every colour alike |
| Vibrance | Lifts muted colours more than vivid ones, and skin tones least |
| Clarity | Contrast of midtone structure, without halos along strong edges |
| Texture | Contrast of fine structure |
| Dehaze | Removes haze, at most four times the contrast; below 0 adds haze |

## Tone Curve (Light)

Color Mode says how the RGB curve treats colour. Film-like curves the brightest and the darkest
channel and keeps the third between them, Luminance keeps the hue and saturation, Per-channel
curves each channel alone. The Red, Green and Blue curves follow it, then the Luminance curve.
Light above white continues each curve at the slope it ends with. The channels are those of Rec. 2020.

## HSL (Color)

Eight bands, each with Hue, Saturation and Luminance. A band fades smoothly into its neighbours,
and greys are left alone at any brightness. Hue moves a band at most 45% of the way to the next
one, so no two hues ever swap. Luminance is a change of exposure, two stops at the ends. The band a
pixel belongs to is read from the surface around it, so darkening a sky does not make it noisy.

The picked color is a ninth band around any color taken from the photo, a grey too. It turns that
color by up to half a circle, on top of what the eight bands do.

| Slider | What it does |
|---|---|
| Hue, Saturation, Luminance | Change the picked color |
| Tolerance | How far from the picked color a color may be and still change |
| Feather | How much of that reach fades out; 0 is a hard border |

## Color Grading (Color)

| Control | What it does |
|---|---|
| Shadows, Midtones, Highlights | Tint and expose the tones 1.5 stops below middle grey, around it, and 1.5 stops above |
| Global | Tints and exposes every tone alike |
| Harmony | Sets the angles of the Shadows and Midtones tints from the Highlights tint |
| Shadow balance, Highlight balance | Move the border between shadows and midtones, and the one between midtones and highlights, toward brighter tones |
| Shadow blending, Highlight blending | How far the tones on both sides reach over that border |

A wheel's luminance is at most 1.25 stops either way, and no combination makes a brighter tone
darker than a darker one. Tints fade out toward black, so black stays black.

With a harmony on, the three tones share one angle, set by the handle on the rim of the wheel, and
each changes in saturation and luminance alone. Keep my angles holds whatever angles are between
the tones already: turning Highlights turns the other two. Global never takes part.

| Harmony | Shadows, Midtones from Highlights |
|---|---|
| Monochromatic | 0°, 0° |
| Analogous | -60°, -30° |
| Complementary | 180°, 0° |
| Split complementary | 210°, 150° |
| Triadic | 240°, 120° |

## Color Harmony (Color)

Moves the photo's hues into the zones of a color harmony. Lightness stays as it was.

| Control | What it does |
|---|---|
| Hues to keep | The shape of the zones on the wheel, and the angle they are turned to |
| Best fit | Turns the zones to where the photo already has most of its color |
| Amount | How far a hue goes toward its zone; choosing zones while it is 0 sets it to 50 |
| Protect skin | Leaves skin tones almost where they were |

| Shape | Zones, and how wide they are |
|---|---|
| Monochromatic | 18° |
| Analogous | 94° |
| Right angle | 18°, and 79° a quarter turn away |
| Complementary | 18° and 18° opposite |
| Half | 180° |
| Split | 94° and 18° opposite |
| Double split | 94° and 94° opposite |

A hue goes to the zone beside it, so neighbouring hues stay neighbours. Colors halfway between two
zones could go either way: they stay near their hue and lose up to half their saturation.

## White Balance (Color)

As Shot keeps the white the camera recorded. Every light below sets Temp and Tint to its own
values. On a photo without a recorded white a light warms or cools the photo by as far as it is
from daylight. Moving Temp or Tint makes the mode Custom.

| Light | Temp | Tint |
|---|---|---|
| Daylight | 5500 K | 10 |
| Cloudy | 6500 K | 10 |
| Shade | 7500 K | 10 |
| Tungsten | 2850 K | 0 |
| Fluorescent | 3800 K | 21 |
| LED | 4000 K | 10 |
| Flash | 5500 K | 0 |

## Channel Mixer (Color)

Each row of the matrix says how much of red, green and blue goes into one output channel. The
channels are those of Rec. 2020, so blues keep their hue.

| Switch | What it does |
|---|---|
| Keep Neutrals | Leaves every grey unchanged, whatever the rows add up to |
| Preserve Luminance | Gives each pixel back the luminance it had |
| Limit to Gamut | Eases colours that the mix would push below zero back to the edge of the gamut |

## Monochrome (Color)

Turns the photo black and white by its luminance. Each of the six sliders makes one hue up to two
stops brighter or darker in the result; greys do not move.

## LUT (Color)

Applies a colour lookup table (a `.cube` file) to the photo. Each LUT carries the colour space it
expects and the one it gives back, so the photo is converted on the way in and out. Amount mixes the
result with the photo it started from.

## Gradient Map (Color)

Gives every tone the colour the gradient has at that brightness. Colours between two stops are
mixed by eye rather than by light, so red to cyan does not pass through a flat grey. Black to white
leaves greys as they are. Extend Highlights carries the last colour on above white.

## Sharpen (Detail)

| Slider | What it does |
|---|---|
| Amount | Strength; 0 leaves the photo untouched |
| Radius | Size of the sharpened detail, in source pixels |
| Noise | How strong detail must be to count as more than noise |
| Halo | How far an edge may go past the tones beside it |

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
