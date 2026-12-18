#!/bin/bash
# Repackage upstream v0.3.1 with arm64 visionOS and simulator libraries.
# Requires Xcode and rustup toolchain nightly-2026-12-02 with rust-src.
set -euo pipefail

work=$(mktemp -d)
cd "$work"
repo=https://github.com/FluidInference/text-processing-rs
curl -fL "$repo/releases/download/v0.3.1/NemoTextProcessing.xcframework.zip" -o upstream.zip
echo '5fa8c10d4ec26c1bb2413125f351a7222a4c68a23b74476680fbada7e26fc6aa  upstream.zip' | shasum -a 256 -c -
unzip -q upstream.zip
git clone --depth 1 --branch v0.3.1 "$repo.git" source
cd source
test "$(git rev-parse HEAD)" = 46ebddcea5e1ff673c2cb5256a1b6b0e6c4ff527
cargo +nightly-2026-12-02 build --locked -Zbuild-std=std,panic_abort --release \
    --features ffi,fst-engine --lib --target aarch64-apple-visionos --target aarch64-apple-visionos-sim

args=()
for dir in "$work"/NemoTextProcessing.xcframework/*-*; do
    [[ -d "$dir" ]] || continue
    args+=(-library "$dir/libtext_processing_rs.a" -headers "$dir/Headers")
done
for target in aarch64-apple-visionos aarch64-apple-visionos-sim; do
    args+=(-library "target/$target/release/libtext_processing_rs.a" -headers swift/include)
done
xcodebuild -create-xcframework "${args[@]}" -output "$PWD/NemoTextProcessing.xcframework"
cp LICENSE NOTICE THIRD-PARTY-LICENSES.md NemoTextProcessing.xcframework/
zip -qr NemoTextProcessing.xcframework.zip NemoTextProcessing.xcframework
echo "$PWD/NemoTextProcessing.xcframework.zip"
swift package compute-checksum NemoTextProcessing.xcframework.zip
