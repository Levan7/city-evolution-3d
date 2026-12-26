# Reproduce the Windows Alpha 4 DLL

Use the same LLVM-MinGW 20250613 UCRT Linux x86-64 toolchain used for this cross-build. Set `LLVM_MINGW_ROOT` to its extracted directory, then run `bash tools/windows-cross/build.sh` in Port.

The import definitions were extracted from the project's own Preview 24 Windows package: libxml2.dll (2.12.9) and libzlib.dll (1.3.1). The available libxml headers were 2.14.6, so the compile-time CE_LIBXML2_LEGACY_DLL define selects the native engine's existing pre-2.13 XML writer finalization path. zlib headers are 1.3.1. No old simulation is linked. Include the two dependency DLLs already supplied with the executable, or rebuild against matching headers/dependencies using the CMake workflow. Dependency licenses are in Port/licenses and the Windows distribution's licenses directory.

The source tests now use the actual scenario import path so they also work with the exported PCK. Windows execution was not available in the build environment.
