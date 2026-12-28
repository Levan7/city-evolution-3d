// SPDX-License-Identifier: GPL-2.0-or-later
// Small native launcher: start the supported OpenGL renderer once.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <filesystem>
#include <string>
#include <vector>

namespace fs = std::filesystem;
using Args = std::vector<std::wstring>;

// Windows command-line escaping, including paths ending in backslashes.
static std::wstring quote(const std::wstring& s) {
    std::wstring out=L"\"";
    size_t slashes=0;
    for(wchar_t c:s) {
        if(c==L'\\') { ++slashes; continue; }
        if(c==L'"') out.append(slashes*2+1,L'\\');
        else out.append(slashes,L'\\');
        slashes=0;
        out+=c;
    }
    out.append(slashes*2,L'\\');
    return out+L"\"";
}
static int launch(const fs::path& exe,const Args& before,const Args& after,bool separator) {
    std::wstring command=quote(exe.wstring());
    for(const auto& a:before) command+=L" "+quote(a);
    if(separator || !after.empty()) command+=L" --";
    for(const auto& a:after) command+=L" "+quote(a);
    STARTUPINFOW si{}; si.cb=sizeof(si);
    PROCESS_INFORMATION pi{};
    if(!CreateProcessW(exe.c_str(),command.data(),nullptr,nullptr,FALSE,0,nullptr,
                       exe.parent_path().c_str(),&si,&pi)) {
        MessageBoxW(nullptr,L"Could not start City Evolution. Keep the game executable, PCK and native DLLs together.",L"City Evolution",MB_OK|MB_ICONERROR);
        return 1;
    }
    CloseHandle(pi.hThread);
    WaitForSingleObject(pi.hProcess,INFINITE);
    DWORD status=1;
    GetExitCodeProcess(pi.hProcess,&status);
    CloseHandle(pi.hProcess);
    return static_cast<int>(status);
}
int WINAPI wWinMain(HINSTANCE,HINSTANCE,PWSTR,int) {
    wchar_t self[32768]{};
    const DWORD n=GetModuleFileNameW(nullptr,self,32768);
    if(!n || n>=32768) return 1;
    const fs::path exe=fs::path(self).parent_path()/L"CityEvolution3D-game.exe";
    int argc=0;
    LPWSTR* argv=CommandLineToArgvW(GetCommandLineW(),&argc);
    if(!argv) return 1;
    Args before={L"--rendering-method", L"gl_compatibility", L"--rendering-driver", L"opengl3"},after;
    bool separator=false;
    for(int i=1;i<argc;++i) {
        std::wstring arg=argv[i];
        if(separator) {
            after.push_back(arg); continue;
        }
        if(arg==L"--") { separator=true; continue; }
        // An old shortcut may still request Vulkan. Do not forward its API flags.
        if(arg==L"--rendering-method" || arg==L"--rendering-driver") {
            if(i+1<argc) ++i;
            continue;
        }
        if(arg.rfind(L"--rendering-method=",0)==0 || arg.rfind(L"--rendering-driver=",0)==0)
            continue;
        before.push_back(arg);
    }
    LocalFree(argv);
    return launch(exe,before,after,separator);
}
