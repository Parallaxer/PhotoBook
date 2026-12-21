#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

# Compile the installed pod's core and Combine extensions for macOS, without an app host.
out="$PWD/.build/animation-tests"
sources=Pods/Parallaxer/Sources
mkdir -p "$out"
xcrun swiftc -module-cache-path "$out/cache" -module-name Parallaxer \
    -emit-module -emit-module-path "$out/Parallaxer.swiftmodule" \
    -emit-library -o "$out/libParallaxer.dylib" \
    "$sources"/Base/*.swift "$sources"/Base/*/*.swift "$sources"/Combine/*.swift
xcrun swiftc -module-cache-path "$out/cache" -I "$out" -L "$out" -lParallaxer \
    Shared/Sources/Animations/*.swift SwiftUI/Sources/Animations/*.swift Iris/Sources/Animations/*.swift \
    Tests/Animations/main.swift -o "$out/check"
"$out/check"
