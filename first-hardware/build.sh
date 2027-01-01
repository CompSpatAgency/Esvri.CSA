#!/bin/sh
set -eu
export LC_ALL=C
case "$1" in /*) out=$1;; *) exit 2;; esac
mkdir "$out"
cd "$(dirname "$0")"
cat World/enter.s Loom/loom.s Loom/sections.s World/view.s World/display.s \
 World/raster.s World/hud.s Core/check.s Core/pages.s Core/authority.s Core/turn.s Core/clock.s Core/receive.s Core/input.s > "$out/core.s"
as --64 --defsym CORE=1 --fatal-warnings -alnm="$out/core.lst" --listing-lhs-width=4 \
 --listing-cont-lines=80 -o "$out/core.o" "$out/core.s"
ld -melf_x86_64 -s --build-id=none -T Core/core.ld -Map="$out/Core.map" \
 -o "$out/CORE.ELF" "$out/core.o"
cp Catena/Reach.esvri "$out/RULE.CAT"
cat Catena/Handoff.esvri Catena/Memory.esvri Catena/Pulse.esvri Catena/Screen.esvri \
 Catena/Authority.esvri Catena/Loom.esvri Catena/View.esvri Catena/Sky.esvri Catena/Ground.esvri Catena/Input.esvri \
 | sed '/^#/d' > "$out/LOOM.CAT"
set --
for name in entry load path partition file text gate loom trial panel mapping; do
 as --64 -I "$out" --fatal-warnings -alnm="$out/$name.lst" --listing-lhs-width=4 \
  --listing-cont-lines=150 -o "$out/$name.o" "Reach/$name.s"
 set -- "$@" "$out/$name.o"
done
ld -mi386pep --fatal-warnings -s --no-insert-timestamp --subsystem 10 \
 --enable-reloc-section --disable-auto-import --image-base 0x1000000 \
 -T Reach/efi.ld -Map="$out/Reach.map" -e reach -o "$out/BOOTX64.EFI" "$@"
mkdir -p "$out/usb/EFI/BOOT" "$out/usb/ESVRI"
cp "$out/BOOTX64.EFI" "$out/usb/EFI/BOOT/"
cp "$out/CORE.ELF" "$out/RULE.CAT" "$out/LOOM.CAT" "$out/usb/ESVRI/"
