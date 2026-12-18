# Tux Run

An open source, cutesy 3D endless runner starring Tux, built with [Godot 4](https://godotengine.org/) for Android.

> Early days: the project is a scaffold with a placeholder boot scene. Gameplay is on its way.

## Requirements

- Godot **4.8** (stable), standard build
- For Android exports: Android SDK, JDK 17 and the Godot 4.8 export templates

## Run it

1. Clone the repo.
2. Open Godot 4.8, choose **Import**, and select `project.godot`.
3. Press **F5** to run.

## Build an Android APK

Every push and pull request runs the **Android debug APK** workflow in GitHub Actions. Download the APK from the run's **Artifacts** section and install it with `adb install tux-run-debug.apk`.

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
scenes/boot/    Placeholder start scene (main scene for now)
scenes/game/    Gameplay scenes (coming soon)
scripts/        Shared GDScript
```

## Contributing

Issues and pull requests are welcome. Please open files with Godot 4.8 so scene formats stay consistent.

## License

Code is released under the [MIT License](LICENSE). Tux was created by Larry Ewing using The GIMP.
