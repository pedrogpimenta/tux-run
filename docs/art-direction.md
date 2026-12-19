# Tux Run art direction

Tux Run looks like a toy diorama of the Linux world: chunky low-poly shapes, soft pastel light and one bold accent per zone, readable at a glance on a 6-inch phone at full speed.

![Style preview: placeholder Tux, obstacles and pickups rendered with the toon palette shader](images/style-preview.png)

*`scenes/art/style_preview.tscn` rendered with the Compatibility renderer. Everything is primitives; it shows the shaders and palette, not final models.*

## Style pillars

1. **Toy, not realistic.** Rounded bevels, thick silhouettes, no detail smaller than about 10 px on screen.
2. **Read in 200 ms.** Hazards are warm and saturated (red, orange, magenta). Pickups are cool and glowing (cyan, mint, gold). Track and scenery stay desaturated so both pop.
3. **Flat colour first.** Meshes take colour from one shared 256 px palette texture. Detail comes from shape, gradient sky and rim light, not texture maps.
4. **Linux as affectionate in-jokes.** Terminals, package crates, kernel modules and penguin culture as playful props. No distro logos or other trademarks.
5. **Modern finish, cheap tricks.** Toon ramp, fresnel rim, baked vertex AO, blob shadows, light fog. Must hold 60 fps on a mid-range Android phone.

## Tux

A new model built from scratch, never traced from an existing 3D Tux. He must read as Tux from behind, because the game camera sees his back most of the time.

- About 2.5 heads tall, egg-shaped body, oversized feet and beak, big eyes as separate meshes so they can blink.
- Colours: ink `#1E2230` (not pure black), belly `#F7F3EA`, beak and feet `#FFB02E`. Rim light separates his back from dark zones.
- Budget: 2,500 to 4,000 triangles, palette texture only, 24 bones max.
- Animations: run loop (0.4 s), jump, **belly-slide** (the signature move), lane-change lean, stumble, crash, idle waddle, celebrate. Squash and stretch on every landing.
- Cosmetics are hats and accessories on a head socket, not full re-skins.
- Chaser: an original cartoony creature (a bug swarm or a rolling "segfault" boulder), never scary.

## Zones

Every zone is a kit of 12 to 20 modular track chunks on a 4 m grid plus 15 to 30 props, sharing the same chunk footprints. A two-chunk tunnel hides each zone change.

| Zone | Idea | Sky top / horizon | Accent | Signature props |
| --- | --- | --- | --- | --- |
| Ice Shelf (tutorial) | Snowy cliffs, ice bridges, fishing huts | `#CDEBFF` / `#F6FBFF` | Mint `#4FE3C1` | Igloo "home" directories, fish crates, floppies frozen in ice |
| Server Farm | Endless glowing racks and cable trenches | `#1B2340` / `#2E3A66` | Cyan `#3EC6FF` | LED racks, cable vines, cooling-fan gusts |
| Terminal City | Night city of giant monospace glyphs | `#10161F` / `#24304A` | Green `#7CFF8A` | Building-sized `$` and `>_`, scrolling billboards, cursor streetlights |
| Package Docks | Harbour of crates loading onto ships | `#FFD9B0` / `#FFF1DE` | Orange `#FF8A3D` | Package crates tied by dependency ropes, cranes, conveyors |
| Kernel Core | Warm molten engine room | `#3A1636` / `#7A2E4E` | Magenta `#FF4FA3` | Gear towers, scheduler clockwork, module cartridges |

## Obstacles, pickups and power-ups

Shape tells the player what to do: tall means switch lanes, low means jump, overhead means belly-slide.

| Kind | Name | Action | Look |
| --- | --- | --- | --- |
| Obstacle | Kernel Panic block | Switch lanes | Tall red crate with a cracked screen face |
| Obstacle | Broken dependency | Jump | Low snapped rope between two crates |
| Obstacle | Infinite loop | Slide | Overhead spinning magenta ring |
| Obstacle | Zombie process | Switch lanes | Sleepy grey ghost-penguin drifting between lanes |
| Obstacle | Fork bomb | Jump or switch | Small bomb that splits in two as you approach |
| Obstacle | Memory leak | Jump | Glowing goo puddle spreading across a lane |
| Pickup | Fish | Collect | Small gold fish, gentle bob |
| Pickup | Commit gem | Collect (rare) | Faceted cyan gem |
| Power-up | sudo | Invincible for 6 s | Golden prompt badge, Tux gets a gold rim |
| Power-up | Package magnet | Pulls fish for 8 s | Crate that opens into a magnet |
| Power-up | Overclock | Speed boost, auto-steer | Spinning fan, FOV kick |
| Power-up | Snapshot | One free revive | Floppy disk, rewinds 2 s |

Obstacles fill at least 60% of a lane and are visible 40 m ahead. Pickups never share a hazard colour.

## Palette and shaders

The palette lives in [`assets/art/palette/`](../assets/art/palette/README.md). The shaders are in `assets/shaders/`:

| Shader | Use |
| --- | --- |
| `toon_palette.gdshader` | All props, track, obstacles and Tux. Palette lookup (by UV or a picked swatch), 2-step toon ramp, fresnel rim, vertex-colour AO, optional glow for pickups. |
| `sky_gradient.gdshader` | Two-colour gradient sky per zone. No HDRI. |
| `sky_zone.gdshader` | Gradient sky plus sun, two procedural mountain ranges and drifting clouds. Used by the Ice Shelf. |
| `water_toon.gdshader` | Two-tone toon water with sparkle streaks that scroll with the run. |
| `blob_shadow.gdshader` | Soft round shadow quad under movers. Preferred over real-time shadows on low-end phones. |

Lighting: one `DirectionalLight3D`, no other dynamic lights. Glow comes from emissive colour. UI uses a rounded sans (Fredoka or Nunito, SIL OFL), pill buttons and touch targets of at least 48 dp.

## Mobile performance budgets

Target 60 fps on a mid-range phone and a steady 30 fps on a low-end one. Godot recommends the Compatibility renderer for older phones and devices without Vulkan, and this style uses nothing it lacks. The shaders here are tested on Compatibility and use only features both renderers support.

| Budget | Target per frame | Notes |
| --- | --- | --- |
| Draw calls | under 100, aim for 60 | Shared materials, `MultiMeshInstance3D` for repeated props and fish |
| Triangles | under 150k | Tux 2.5k to 4k, obstacle 300 to 1.2k, prop 100 to 800, track chunk under 2k |
| Materials | 3 to 6 | Toon palette, sky, blob shadow, UI, particles |
| Textures | palette (256 px) + per-zone atlas (1024 px max) | ETC2/ASTC; no normal maps |
| Lights | 1 directional | |
| Shadows | blob shadows; at most 1 cascade at 1024 px | off on the low tier |
| Particles | under 200 live | `CPUParticles3D` |
| Visible distance | 60 to 80 m | fog hides the cut; visibility ranges beyond 40 m |
| Skinned meshes | Tux + chaser + 3 obstacles | 24 bones max each |
| Memory | under 300 MB RAM, APK under 150 MB | stream zone kits on transition |
| Render scale | 0.75 to 1.0 by tier | MSAA 2x on the high tier only |

Quality tiers: Low (0.75 scale, no shadows, no glow), Medium (1.0 scale, blob shadows), High (MSAA 2x, glow if it fits). Keep one low-end phone (about 3 GB RAM, Mali-G52 class) for testing from the first prototype.

## Pipeline

1. Model in Blender on the 4 m grid, apply scale, pivot at the base.
2. Collapse UVs onto palette swatches (see the palette README); bake AO into vertex colour.
3. Export glTF binary (`.glb`) into `assets/<zone>/` and give it the `toon_palette` material.
4. Check it against the budget table before committing.

Tools: Blender, Godot 4, Krita, Inkscape, Material Maker. All free and open source.

## Open-licensed asset sources

CC0 packs are fine for prototyping and background filler. Tux, obstacles and pickups are made in-house.

| Source | What it has | Licence |
| --- | --- | --- |
| [Kenney](https://kenney.nl/support) | 3D kits, UI packs, sounds | CC0 |
| [Quaternius](https://quaternius.itch.io/quaternius-lowpoly-bundle) | Low-poly characters, nature, props | CC0 |
| [KayKit](https://kaylousberg.itch.io/prototype-bits) | Cute modular kits (OBJ, FBX, glTF) | CC0 (free versions) |
| [Poly Haven](https://polyhaven.com/license) | Textures, HDRIs, models | CC0 |
| [Poly Pizza](https://poly.pizza) | Searchable low-poly models | Mixed CC0 and CC-BY: check each |
| [OpenGameArt](https://opengameart.org) | Models, music, sound | Mixed: check each |
| [Google Fonts](https://fonts.google.com) | Rounded UI fonts | SIL OFL |

Record every third-party file in [`CREDITS.md`](../CREDITS.md) and put its licence text in `assets/LICENSES/`.

## Licensing and originality

- Original art is licensed CC BY 4.0 ([LICENSE-ART](../LICENSE-ART)); code is MIT.
- Tux is free to use as long as Larry Ewing is credited as the original artist ([kernel.org](https://kernel.org/doc/Documentation/images/COPYING-logo)).
- "Linux" is a trademark of Linus Torvalds ([The Linux Mark](https://www.linuxfoundation.org/legal/the-linux-mark)), so it stays out of the game's name.
- No distro logos, no company marks, and nothing copied from existing endless runners' characters, levels or UI.
