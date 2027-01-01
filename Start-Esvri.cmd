@echo off
setlocal DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
if not defined QEMU if exist "qemu-system-x86_64.exe" set "QEMU=.\qemu-system-x86_64.exe"
if not defined QEMU if exist "qemu\qemu-system-x86_64.exe" set "QEMU=.\qemu\qemu-system-x86_64.exe"
if not defined QEMU if exist "%ProgramFiles%\qemu\qemu-system-x86_64.exe" set "QEMU=%ProgramFiles%\qemu\qemu-system-x86_64.exe"
if not defined QEMU set "QEMU=qemu-system-x86_64.exe"
set "screen="
for /f "tokens=1" %%G in ('""%QEMU%" -display help"') do (
    if /i "%%G"=="sdl" set "screen=sdl"
    if /i "%%G"=="gtk" if not defined screen set "screen=gtk"
)
if not defined screen (
    echo Esvri needs a QEMU window. Install QEMU with SDL or GTK.
    pause
    popd
    exit /b 1
)
set "serial=null"
if /i "%~1"=="control" set "serial=stdio"
echo Esvri / Catena Loom
echo Click inside the QEMU window to move. Close the window to finish.
echo W S  forward / back     A D  left / right     R V  up / down
echo Q E  turn left / right     H  hide or show controls
"%QEMU%" -machine q35,accel=tcg -cpu max -smp 1 -m 512M -nodefaults -name Esvri.CSA -display "%screen%" -device VGA,xres=1024,yres=768 -nic none -no-reboot -monitor none -serial %serial% ^
    -drive if=pflash,format=raw,readonly=on,file=firmware/OVMF_CODE_4M.fd ^
    -drive if=pflash,format=raw,snapshot=on,file=firmware/OVMF_VARS_4M.fd ^
    -drive if=ide,format=raw,media=cdrom,readonly=on,file=Esvri.iso -boot order=d
if errorlevel 1 pause
popd
