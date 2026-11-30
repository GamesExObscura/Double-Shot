#requires -Version 7.2
param(
    [Parameter(Mandatory)][string]$SDL2IncludeDirectory,
    [Parameter(Mandatory)][string]$SDL2Runtime,
    [string]$OutputDirectory = "$PSScriptRoot/build",
    [switch]$BuildAudioTest
)
$ErrorActionPreference='Stop'
$source=Join-Path $PSScriptRoot 'src'
foreach($path in "$SDL2IncludeDirectory/SDL.h",$SDL2Runtime){
    if(!(Test-Path -LiteralPath $path -PathType Leaf)){throw "Missing SDL2 dependency: $path"}
}
if(!(Get-Command cl.exe -ErrorAction SilentlyContinue)){
    $vswhere=Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
    if(!(Test-Path -LiteralPath $vswhere)){throw 'Install Visual Studio 2022 with Desktop development with C++.'}
    $vs=& $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if(!$vs){throw 'Visual Studio x64 C++ tools were not found.'}
    $vars=& $env:ComSpec /d /s /c "`"$vs/VC/Auxiliary/Build/vcvars64.bat`" >nul && set"
    foreach($line in $vars){if($line -match '^([^=]+)=(.*)$'){[Environment]::SetEnvironmentVariable($Matches[1],$Matches[2])}}
}
[void][IO.Directory]::CreateDirectory($OutputDirectory)
$saved=@{};foreach($name in 'CL','_CL_','LINK'){$saved[$name]=[Environment]::GetEnvironmentVariable($name);[Environment]::SetEnvironmentVariable($name,$null)}
Push-Location $OutputDirectory
try{
    & lib.exe /nologo "/def:$source/SDL2.def" /machine:x64 /out:SDL2.lib
    if($LASTEXITCODE){throw 'SDL2 import-library generation failed.'}
    Copy-Item "$source/DoubleShot.ico","$source/DoubleShot.rc" . -Force
    & rc.exe /nologo /foDoubleShot.res DoubleShot.rc
    if($LASTEXITCODE){throw 'Resource build failed.'}
    $features=@('/DCEMUX_ALLY_CLEAN_MIC','/DCEMUX_ALLY_AMIIBO','/DCEMUX_ALLY_SDL2',
        '/DCEMUX_ALLY_DS4','/DCEMUX_ALLY_HOST_PROFILE','/DCEMUX_ALLY_OVERLAY',
        '/DCEMUX_ALLY_DOUBLE_SHOT','/DCEMUX_ALLY_DOUBLE_SHOT_TUNED','/DCEMUX_ALLY_CAMERA','/DDOUBLE_SHOT_AZAHAR')
    $flags=@('/nologo','/O2','/MT','/EHsc','/std:c++20','/W4','/DUNICODE','/D_UNICODE',
        '/Z7','/experimental:deterministic',"/pathmap:$PSScriptRoot=C:\Build\DoubleShot",
        "/pathmap:$SDL2IncludeDirectory=C:\Build\SDL2\include","/I$source","/I$SDL2IncludeDirectory")
    $libraries=@('user32.lib','gdi32.lib','msimg32.lib','comctl32.lib','shell32.lib','ole32.lib','uuid.lib',
        'ws2_32.lib','bcrypt.lib','crypt32.lib','winmm.lib','xinput.lib','mfplat.lib','mf.lib','mfuuid.lib',
        'wmcodecdspuuid.lib','windowsapp.lib','hid.lib','setupapi.lib','cabinet.lib','SDL2.lib')
    & cl.exe @flags @features "$source/AllyReceiver.cpp" "$source/AllyLan.cpp" DoubleShot.res '/Fe:Double Shot.exe' @libraries `
        /link /SUBSYSTEM:WINDOWS /ENTRY:wmainCRTStartup /DEBUG:NONE /INCREMENTAL:NO /Brepro
    if($LASTEXITCODE){throw 'Double Shot receiver build failed.'}
    Copy-Item -LiteralPath $SDL2Runtime -Destination ./SDL2.dll -Force
    if($BuildAudioTest){
        & cl.exe @flags @features "$PSScriptRoot/tests/audio-playout.cpp" "$source/AllyLan.cpp" /Fe:audio-playout.exe @libraries `
            /link /DEBUG:NONE /INCREMENTAL:NO /Brepro
        if($LASTEXITCODE){throw 'Audio regression-test build failed.'}
    }
}finally{
    Pop-Location
    foreach($name in $saved.Keys){[Environment]::SetEnvironmentVariable($name,$saved[$name])}
}
Write-Output 'PASS Double Shot receiver built for CemuX, AzaharX and melonDSX. Package only the allowlisted runtime files.'
