@echo off
rem Builds VestaLaunch.exe (Windows CE, ARMv4) and VestaLaunchPC.exe (desktop x86, for testing)
rem with Visual Studio 2005 (Smart Device support + Pocket PC 2003 SDK).
setlocal

if "%VS8%"=="" set VS8=C:\Program Files (x86)\Microsoft Visual Studio 8
set VC=%VS8%\VC
set SDK=%VS8%\SmartDevices\SDK\PocketPC2003
set PATH=%VS8%\Common7\IDE;%VC%\bin;%PATH%
set SRC=launch.cpp
set OUT=..\VestaLaunch

cd /d "%~dp0"

rem VestaCore (shared with VestaHome, OSMapsCE): a working copy of the VestaCore repo next to this repo if there
rem is one (development: its latest code), otherwise the submodule core\ (a clone from GitHub)
set CORE=%~dp0..\..\VestaCore
if not exist "%CORE%\vtask.cpp" set CORE=%~dp0..\core
if not exist "%CORE%\vtask.cpp" goto nocore
echo === VestaCore: %CORE%
set SRC=%SRC% "%CORE%\vtask.cpp" "%CORE%\vrvc.cpp" "%CORE%\vlogfile.cpp" "%CORE%\vappwait.cpp"

if not exist obj\arm mkdir obj\arm
if not exist obj\pc  mkdir obj\pc
if not exist "%OUT%" mkdir "%OUT%"

rem the started program's window (VestaCore vappwait): its test first
call "%CORE%\test_vappwait.bat"
if errorlevel 1 goto fail

echo === icon (app.rc, same .res for both builds)
rc /fo obj\app.res app.rc
if errorlevel 1 goto fail

echo === ARM (Windows CE)
"%VC%\ce\bin\x86_arm\cl.exe" /nologo /O2 /W3 /GS- /TP /c %SRC% /Foobj\arm\ ^
  /DUNICODE /D_UNICODE /DUNDER_CE=0x420 /D_WIN32_WCE=0x420 /DWINCE /DARM /D_ARM_ /DARMV4 /DNDEBUG ^
  /I"%SDK%\Include" /I"%VC%\ce\include" /I"%CORE%"
if errorlevel 1 goto fail
"%VC%\ce\bin\x86_arm\link.exe" /nologo /SUBSYSTEM:WINDOWSCE,4.20 /MACHINE:ARM /OUT:"%OUT%\VestaLaunch.exe" ^
  obj\arm\*.obj obj\app.res /LIBPATH:"%SDK%\Lib\armv4" /LIBPATH:"%VC%\ce\lib\armv4" ^
  coredll.lib corelibc.lib /NODEFAULTLIB:oldnames.lib
if errorlevel 1 goto fail

echo === x86 (desktop test build)
"%VC%\bin\cl.exe" /nologo /O2 /W3 /MT /TP /c %SRC% /Foobj\pc\ ^
  /DUNICODE /D_UNICODE /DWIN32 /DNDEBUG /D_CRT_SECURE_NO_WARNINGS ^
  /I"%VC%\include" /I"%VC%\PlatformSDK\Include" /I"%CORE%"
if errorlevel 1 goto fail
"%VC%\bin\link.exe" /nologo /SUBSYSTEM:WINDOWS /OUT:"%OUT%\VestaLaunchPC.exe" obj\pc\*.obj obj\app.res ^
  /LIBPATH:"%VC%\lib" /LIBPATH:"%VC%\PlatformSDK\Lib" user32.lib gdi32.lib kernel32.lib shell32.lib
if errorlevel 1 goto fail

echo === OK
exit /b 0
:nocore
echo === VestaCore not found: git submodule update --init (core\) or the sibling repo ..\..\VestaCore
:fail
echo === BUILD FAILED
exit /b 1
