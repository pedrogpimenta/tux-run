# Tux Run

An open source, cutesy 3D endless runner starring Tux, built with [Godot 4](https://godotengine.org/) for Android.

> Early days: the game is a greybox prototype built from placeholder shapes.

## How to play

Tux runs forward on a three-lane track. Swipe left or right to change lanes, swipe up to jump over orange hurdles, swipe down to slide under blue bars, and dodge red walls. Grab gold coins for bonus points (10 each); your score is distance plus coins, and your best score is saved on the device.

On desktop, use the arrow keys or WASD (Space also jumps), or drag with the mouse.

## Requirements

- Godot **4.8** (stable), standard build
- For Android exports: Android SDK, JDK 17 and the Godot 4.8 export templates

## Run it

1. Clone the repo.
2. Open Godot 4.8, choose **Import**, and select `project.godot`.
3. Press **F5** to run.

## Build an Android APK

Every push and pull request runs the **Android debug APK** workflow in GitHub Actions. Each push to `main` also refreshes the [demo pre-release](https://github.com/pedrogpimenta/tux-run/releases/tag/demo), which you can open on a phone to install the latest build. Download the APK from the run's **Artifacts** section and install it with `adb install tux-run-debug.apk`.

To build locally:

1. Install the export templates (**Editor > Manage Export Templates**).
2. Set the Android SDK and Java paths in **Editor Settings > Export > Android**.
3. Run **Project > Export**, pick the **Android** preset and export, or from a terminal:

   ```sh
   godot --headless --export-debug "Android" build/tux-run-debug.apk
   ```

The preset exports an arm64 APK with package id `org.tuxrun.game`, portrait orientation and the Mobile renderer.

## Project layout

```
assets/         Models, textures, audio
scenes/boot/    Original placeholder scene
scenes/game/    Gameplay scenes (main.tscn is the main scene)
scripts/game/   Runner gameplay: main loop, player, track, swipe input
tests/          Headless smoke test, run in CI
```

## Tests

CI runs a headless gameplay smoke test before exporting the APK. Run it locally with:

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s res://tests/smoke_test.gd
```

## Contributing

Issues and pull requests are welcome. Please open files with Godot 4.8 so scene formats stay consistent.

## License

Code is released under the [MIT License](LICENSE). Original art is released under [CC BY 4.0](LICENSE-ART). Third-party assets are listed in [CREDITS.md](CREDITS.md). Tux was created by Larry Ewing using The GIMP.
