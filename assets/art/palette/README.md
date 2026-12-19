# Shared palette

`palette.png` is a 256 x 256 texture: a 16 x 16 grid of flat 16 px swatches. Almost every mesh in Tux Run takes its colour from it through `res://assets/shaders/toon_palette.gdshader`, so props share one material and batch well.

Regenerate it with `python3 tools/generate_palette.py assets/art/palette/palette.png assets/art/palette/palette.json` (needs Pillow). Magenta squares are unused.

| Row | Contents |
| --- | --- |
| 0 | Core colours (columns below) |
| 1 | Shade of each core colour (35% darker) |
| 2 | Light tint (35% lighter) |
| 3 | Pale tint (65% lighter) |
| 4 to 8 | One row per zone: sky top, sky horizon, accent, ground, then a ramp from ground to accent. Ice Shelf, Server Farm, Terminal City, Package Docks, Kernel Core |
| 9 | Grey ramp from ink to snow |
| 10 | Ice Shelf scenery: sky deep, water, water deep, ice, ice shade, pine, pine dark, snow shadow, lantern, hut red, rock, ice glow, cloud, deck, plank, scarf |

Core colours in row 0:

| Col | Name | Hex | Col | Name | Hex |
| --- | --- | --- | --- | --- | --- |
| 0 | ink | `#1E2230` | 8 | track neutral | `#B9C2D6` |
| 1 | snow | `#F7F3EA` | 9 | package orange | `#FF8A3D` |
| 2 | beak | `#FFB02E` | 10 | eye white | `#FFFFFF` |
| 3 | hazard red | `#FF4B4B` | 11 | eye pupil | `#0E1018` |
| 4 | hazard magenta | `#FF4FA3` | 12 | blush pink | `#FF9FB8` |
| 5 | pickup cyan | `#3EC6FF` | 13 | gold | `#FFD45E` |
| 6 | mint | `#4FE3C1` | 14 | wood | `#C98B5A` |
| 7 | terminal green | `#7CFF8A` | 15 | steel | `#7C879E` |

## Using it

- **In Blender:** load `palette.png` as the image texture, then in the UV editor scale each face group down to a point and drop it in the middle of its swatch. The swatch centre for column `c`, row `r` is `((c + 0.5) / 16, (r + 0.5) / 16)`.
- **In Godot, for a primitive or blockout:** use the toon material, tick `use_swatch` and set `swatch` to `(column, row)`.
- `palette.json` lists named swatch positions for scripts.
