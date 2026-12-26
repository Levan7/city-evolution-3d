#!/usr/bin/env bash
# Windows x64 Alpha 3 cross-build; tested with llvm-mingw 20250613 UCRT.
set -euo pipefail
S="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$S/../.." && pwd)"
B="$ROOT/build-windows-cross"
H="$S/headers"
D="${LLVM_MINGW_ROOT:?Set LLVM_MINGW_ROOT to the extracted LLVM-MinGW 20250613 toolchain}/bin"
C="$D/x86_64-w64-mingw32-clang++"
mkdir -p "$B" "$ROOT/game/bin"
sed 's/^#undef LIBXMLXX_HAVE_EXCEPTION_PTR/#define LIBXMLXX_HAVE_EXCEPTION_PTR 1/' "$ROOT/native/third_party/libxmlplusplus/libxml++config.h.in" > "$B/libxml++config.h"
for name in libxml2 libzlib; do
  "$D/llvm-dlltool" -m i386:x86-64 -d "$S/imports/$name.def" -l "$B/$name.dll.a"
done
cd "$ROOT/native"
find lincity third_party/libxmlplusplus/libxml++ -type f \( -name '*.cpp' -o -name '*.cc' \) > "$B/sources"
printf '%s\n' util/xmlutil.cpp util/randutil.cpp headless_adapters.cpp city_bridge.cpp >> "$B/sources"
export B H C
compile() {
  local f="$1" obj
  obj="$B/${f//\//_}.o"
  "$C" -std=c++17 -O1 -g0 -DNDEBUG -DFMT_HEADER_ONLY=1 -DLIBXMLXX_STATIC=1 -DZLIB_DLL -DCE_LIBXML2_LEGACY_DLL=1 -DWIN32 -fvisibility=hidden -ffunction-sections -fdata-sections -Wno-deprecated-declarations -I. -Iutil -Ilincity -I"$B" -isystem third_party/fmt/include -isystem third_party/libxmlplusplus -isystem "$H" -c "$f" -o "$obj"
}
export -f compile
xargs -P "${JOBS:-4}" -I{} bash -c 'compile "$1"' _ '{}' < "$B/sources"
"$C" -shared -static -Wl,--gc-sections -o "$ROOT/game/bin/city_bridge.dll" "$B"/*.o "$B/libxml2.dll.a" "$B/libzlib.dll.a"
echo "Built $ROOT/game/bin/city_bridge.dll"
