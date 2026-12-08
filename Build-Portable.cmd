@echo off
setlocal
where cargo.exe >nul 2>&1 || (echo Install Rust using rustup. & exit /b 1)
where cl.exe >nul 2>&1 || (echo Open an x64 Native Tools Command Prompt for Visual Studio. & exit /b 1)
set "RUSTFLAGS="
set "CARGO_ENCODED_RUSTFLAGS="
set "CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS="
set "CL="
set "_CL_="
set "CFLAGS="
set "CXXFLAGS="
pushd "%~dp0source\larp-fall" || exit /b 1
cargo build --locked --release --target x86_64-pc-windows-msvc --bin larp
set "result=%errorlevel%"
popd
if not "%result%"=="0" exit /b %result%
pushd "%~dp0source\meshemu" || exit /b 1
call build.cmd
set "result=%errorlevel%"
popd
exit /b %result%