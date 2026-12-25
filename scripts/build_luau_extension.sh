#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${ROOT_DIR}/build/native"

if ! command -v cmake >/dev/null 2>&1; then
  echo "CMake is required. Install it with: brew install cmake"
  exit 1
fi

if ! command -v git >/dev/null 2>&1; then
  echo "Git is required. Install Xcode Command Line Tools with: xcode-select --install"
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "Python 3 is required by godot-cpp's binding generator. Install it with: brew install python"
  exit 1
fi

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This first build script targets macOS. Windows/Linux support will be added later."
  exit 1
fi

mkdir -p "${ROOT_DIR}/native/bin"

cmake -S "${ROOT_DIR}" -B "${BUILD_DIR}" \
  -DCMAKE_BUILD_TYPE=Debug \
  -DCMAKE_OSX_ARCHITECTURES="$(uname -m)" \
  -DGODOTCPP_API_VERSION=4.3 \
  -DGODOTCPP_TARGET=template_debug

cmake --build "${BUILD_DIR}" --target roblox_luau --parallel

if [[ ! -f "${ROOT_DIR}/native/bin/libroblox_luau.dylib" ]]; then
  echo "Build finished but the extension library was not found."
  exit 1
fi

echo
echo "Luau GDExtension built:"
echo "  ${ROOT_DIR}/native/bin/libroblox_luau.dylib"
echo
echo "Open the Godot project and run:"
echo "  godot --headless --path . --script res://tests/luau_extension_smoke_test.gd"
