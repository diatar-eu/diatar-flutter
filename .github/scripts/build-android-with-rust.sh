#!/usr/bin/env bash
set -euo pipefail

# Newer Rust versions pass a Cortex-A53 linker flag unsupported by the
# project's Android NDK. Cargokit invokes Cargo via the stable channel, so
# point Cargo at the pinned Rust compiler explicitly.
rust_version=1.97.1
targets=(aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android)

rustup toolchain install "$rust_version" --profile minimal
rustup target add --toolchain "$rust_version" "${targets[@]}"
if ! rustup which --toolchain stable cargo >/dev/null 2>&1; then
  rustup toolchain install stable --profile minimal
fi
rustup target add --toolchain stable "${targets[@]}"
RUSTC="$(rustup which --toolchain "$rust_version" rustc)"
export RUSTC
export CARGO_ENCODED_RUSTFLAGS='-Clink-arg=-Wl,-z,max-page-size=16384'

exec "$@"
