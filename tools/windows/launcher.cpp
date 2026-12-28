// SPDX-License-Identifier: GPL-2.0-or-later
// Small native launcher: select saved graphics API before creating Godot.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

namespace fs = std::filesystem;
using Args = std::vector<std::wstring>;

static std::string trim(const std::string& s) {
    const auto a=s.find_first_not_of(" \t\r\n");
    if(a==std::string::npos) return {};
    return s.substr(a,s.find_last_not_of(" \t\r\n")-a+1);
}
static bool wants_vulkan(const fs::path& path) {
    std::ifstream f(path);
    std::string line, section, choice;
    while(std::getline(f,line)) {
        line=trim(line);
        if(!line.empty() && line.front()=='[') section=line;
        else if(section=="[video]") {
            const auto i=line.find('=');
            if(i!=std::string::npos && trim(line.substr(0,i))=="renderer")
                choice=trim(line.substr(i+1));
        }
    }
    return choice=="\"forward_plus\"" || choice=="forward_plus";
}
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
static Args with_renderer(const Args& before,bool vulkan) {
    Args result={L"--rendering-method",vulkan?L"forward_plus":L"gl_compatibility",
                 L"--rendering-driver",vulkan?L"vulkan":L"opengl3"};
    result.insert(result.end(),before.begin(),before.end());
    return result;
}
static bool write_text(const fs::path& file,const char* value) {
    std::ofstream f(file,std::ios::trunc);
    f<<value;
    f.close();
    return bool(f);
}
static bool reached_title(const fs::path& file) {
    std::ifstream f(file);
    std::string result;
    return bool(f>>result) && result=="ready";
}
int WINAPI wWinMain(HINSTANCE,HINSTANCE,PWSTR,int) {
    wchar_t self[32768]{}, appdata[32768]{};
    const DWORD n=GetModuleFileNameW(nullptr,self,32768);
    if(!n || n>=32768) return 1;
    const fs::path exe=fs::path(self).parent_path()/L"CityEvolution3D-game.exe";
    const DWORD appn=GetEnvironmentVariableW(L"APPDATA",appdata,32768);
    const fs::path profile=appn && appn<32768 ?
        fs::path(appdata)/L"Godot"/L"app_userdata"/L"City Evolution 3D Alpha" : fs::path{};
    int argc=0;
    LPWSTR* argv=CommandLineToArgvW(GetCommandLineW(),&argc);
    if(!argv) return 1;
    Args before,after;
    bool separator=false,explicit_renderer=false,headless=false,safe=false;
    for(int i=1;i<argc;++i) {
        std::wstring arg=argv[i];
        if(separator) {
            if(arg==L"--ce-safe-renderer") safe=true;
            after.push_back(arg); continue;
        }
        if(arg==L"--") { separator=true; continue; }
        if(arg==L"--rendering-method" || arg.rfind(L"--rendering-method=",0)==0 ||
           arg==L"--rendering-driver" || arg.rfind(L"--rendering-driver=",0)==0)
            explicit_renderer=true;
        if(arg==L"--headless" || arg==L"--display-driver=headless" ||
           (arg==L"--display-driver" && i+1<argc && std::wstring(argv[i+1])==L"headless")) headless=true;
        before.push_back(arg);
    }
    LocalFree(argv);
    if(explicit_renderer || headless) return launch(exe,before,after,separator);
    if(safe) return launch(exe,with_renderer(before,false),after,true);
    if(profile.empty() || !wants_vulkan(profile/L"preferences.cfg"))
        return launch(exe,before,after,separator);
    const std::wstring token=std::to_wstring(GetCurrentProcessId())+L"-"+std::to_wstring(GetTickCount64());
    const fs::path receipt=profile/(L"renderer-handoff-"+token+L".txt");
    std::error_code ec;
    fs::create_directories(profile,ec);
    int status=1;
    bool ready=false;
    if(!ec && write_text(receipt,"pending")) {
        Args boot=after;
        boot.push_back(L"--ce-renderer-boot="+token);
        boot.push_back(L"--ce-renderer-target=forward_plus");
        status=launch(exe,with_renderer(before,true),boot,true);
        ready=reached_title(receipt);
        fs::remove(receipt,ec);
        if(status==0 || ready) return status;
    }
    // Only retry a failure prior to game initialization, once.
    after.push_back(L"--ce-safe-renderer");
    return launch(exe,with_renderer(before,false),after,true);
}
