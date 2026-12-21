#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
command -v rustup >/dev/null
command -v cargo >/dev/null
export CARGO_TARGET_DIR="$PWD/build/rust-target"
for target in aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios; do
  rustup target add "$target"
  cargo build --release --manifest-path rust/Cargo.toml --target "$target"
  case "$target" in
    aarch64-apple-ios) destination=RustLib/iphoneos/arm64 ;;
    aarch64-apple-ios-sim) destination=RustLib/iphonesimulator/arm64 ;;
    x86_64-apple-ios) destination=RustLib/iphonesimulator/x86_64 ;;
  esac
  mkdir -p "$destination"
  cp "$CARGO_TARGET_DIR/$target/release/libmusic_alarm_rules.a" "$destination/"
done
