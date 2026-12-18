# fliwheel (Classy Library Fork)

A lean, embeddable iPod Click Wheel game (`EAPP`) emulator library tailored for [ClassyPlayer/Classy](https://github.com/ClassyPlayer/Classy) and low-spec 32-bit ARM devices (Cortex-A7, Android 4.2–4.4 / API 17–19).

Forked from [`xXJSONDeruloXx/fliwheel`](https://github.com/xXJSONDeruloXx/fliwheel). While upstream builds a standalone desktop/mobile app and full RetailOS firmware emulator, this fork stays focused on:
- Embeddable core emulation (`core/`, `vendor/armv4t_emu/`)
- Android JNI library (`android/` → `libfliwheel_android.so`) + on-device benchmark (`examples/bench.rs`)
- Headless agentic testing and control (`desktop/` → `eapp`, `fliwheel-ctl`, `scripts/agentic/`, `scripts/control/`)

## Workspace Layout

- `core/` (`fliwheel-core`): ARMv5TE/EAPP runner, `retail_gl` and `live_gl` software rasterizers, RetailOS HLE (`AsyncFileIO`, `Audio`, `Metadata`, saves), and gated Spore nano native pixel loops (`hle_blit`). Optional desktop-only features `gl-trace` (`serde`/`serde_json`) and `control` (TCP agent server) are disabled in Android builds.
- `vendor/armv4t_emu/`: Cortex-A7-friendly ARMv4T/v5TE interpreter with zero-table ARM/Thumb decoders and flat current-bank register cache.
- `android/` (`fliwheel-android`): JNI bridge bound to `com.themoon.y1.games.FliwheelBridge` and on-device `bench` binary.
- `desktop/` (`fliwheel-desktop`): pure headless CLI runner (`eapp`) and TCP control client (`fliwheel-ctl`) with zero GUI/audio dependencies.

## Building for Android (32-bit ARM Cortex-A7)

```bash
cd android
NDK="$ANDROID_HOME/ndk/29.0.13846066/toolchains/llvm/prebuilt/linux-x86_64/bin"
CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER="$NDK/armv7a-linux-androideabi21-clang" \
CC_armv7_linux_androideabi="$NDK/armv7a-linux-androideabi21-clang" \
CXX_armv7_linux_androideabi="$NDK/armv7a-linux-androideabi21-clang++" \
AR_armv7_linux_androideabi="$NDK/llvm-ar" \
RUSTFLAGS="-C target-cpu=cortex-a7 -C target-feature=+neon" \
cargo build --target armv7-linux-androideabi --release --lib --examples
```

Strip `libfliwheel_android.so` with `llvm-strip --strip-unneeded`.

## Headless Testing & Benchmarking

```bash
# Unit tests
cargo test --manifest-path vendor/armv4t_emu/Cargo.toml
cargo test -p fliwheel-core --lib
cargo test -p fliwheel-core --lib --no-default-features
cargo test -p fliwheel-core --test armv5

# Headless regression harness
cargo build -p fliwheel-desktop --bin eapp --release
python3 scripts/agentic/run_harness.py Games_RO --cycles 5000000 --golden golden_baseline.json
```

## License

GPL-3.0-or-later (see [LICENSE](LICENSE)).
