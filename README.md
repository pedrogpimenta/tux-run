# Tux Run

An open source, cutesy 3D endless runner starring Tux, built with [Godot 4](https://godotengine.org/) for Android.

> Early days: the first zone, the Ice Shelf, is playable. Its world, obstacles and Tux are built procedurally from low-poly primitives in code, styled by the [art direction](docs/art-direction.md).

![Tux running across the Ice Shelf](docs/images/ice-shelf.png)

## How to play

Tux runs forward on a three-lane track. Swipe left or right to change lanes, swipe up to jump over broken dependencies (orange crates with a snapped barrier), swipe down to belly-slide under infinite loops (spinning magenta coils), and dodge the red Kernel Panic blocks. Grab gold fish for bonus points (10 each); your score is distance plus fish, and your best score is saved on the device.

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

### Signing key for CI builds

CI signs every APK with the same debug key, so a new demo build installs over the previous one instead of failing with "package conflicts with an existing package". The key lives in the `ANDROID_DEBUG_KEYSTORE_BASE64` repository secret. To create it (needs Java's `keytool`):

```sh
keytool -genkeypair -keystore tux-run-debug.keystore \
  -storepass android -keypass android -alias androiddebugkey \
  -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 tux-run-debug.keystore   # on macOS: base64 -i tux-run-debug.keystore
```

Paste the base64 output into **Settings > Secrets and variables > Actions > New repository secret** with the name `ANDROID_DEBUG_KEYSTORE_BASE64`, and keep the keystore file somewhere safe. If the secret is missing, CI still builds with a one-off key, but the demo release is not updated.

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
scripts/art/    MeshKit (merges primitives into palette-coloured meshes) and shared toon materials
scripts/world/  IceShelfKit: procedural Ice Shelf track chunks, props, obstacles and pickups
tests/          Headless smoke test, run in CI
tools/          Palette generator and a screenshot script
```

## Screenshots

`tools/screenshot.gd` renders the game after a few seconds and saves a PNG. It needs a display (use `xvfb-run` on a headless machine):

```sh
godot --rendering-method mobile --resolution 720x1280 --fixed-fps 60 -s res://tools/screenshot.gd -- shot.png 4 run
```

The last argument is `run`, `ready`, `jump`, `slide` or `showcase` (one of each obstacle in front of Tux).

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
