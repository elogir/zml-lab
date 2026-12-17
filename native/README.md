# native/

Prebuilt native libraries. They aren't built by the app's build, nor
committed: only their checksums are.

- `libzmlbench.dylib`, and `linux-<x64|arm64>/libzmlbench.so` for the Linux
  command: the perf benchmarker (C API: `zmlbench_start`, `_stop`, `_free`,
  `_version`). `hook/build.dart` bundles the one for the platform. Copy a
  built one in, then do a full `flutter run`. Strip the Linux ones first
  (`llvm-strip --strip-unneeded`).

  Without it the app still builds; the Perf tab reports the library
  missing.

- `linux-<x64|arm64>/libflutter_engine.so`: Flutter's engine as a plain
  library, in release mode, which the Linux command runs on
  (`linux/cli/main.cc`). Flutter publishes it in debug mode only, so
  `tool/linux_engine.sh` builds it. It has to be from the very Flutter
  version that compiles the app: build it again when that changes.

Release builds (`.github/workflows/release.yml`) download the ones pinned in
the `.sha256` files from this repo's `zmlbench` pre-release. After copying in
a new one, publish and pin it, then commit the `.sha256` file:

```sh
tool/native_libs.sh publish
```
