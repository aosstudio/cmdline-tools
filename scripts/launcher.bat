@echo off
setlocal
for %%I in ("%~dp0..") do set "tools_dir=%%~fI"
set "java=java.exe"
if defined JAVA_HOME set "java=%JAVA_HOME%\bin\java.exe"
set "shared=%tools_dir%\lib\shared\*"
set "analysis=%tools_dir%\lib\analysis\*"
set "r8_lib=%tools_dir%\r8\lib\*;%tools_dir%\r8\lib\r8-runtime\*"

if /i "%~n0"=="sdkmanager" goto sdkmanager
if /i "%~n0"=="avdmanager" goto avdmanager
if /i "%~n0"=="apkanalyzer" goto apkanalyzer
if /i "%~n0"=="lint" goto lint
if /i "%~n0"=="profgen" goto profgen
if /i "%~n0"=="resourceshrinker" goto resourceshrinker
if /i "%~n0"=="screenshot2" goto screenshot2
if /i "%~n0"=="d8" goto d8
if /i "%~n0"=="r8" goto r8
if /i "%~n0"=="retrace" goto retrace
echo Unknown command: %~n0 1>&2
exit /b 2

:sdkmanager
call :repository
if errorlevel 1 exit /b 1
"%java%" "-Dcom.android.sdklib.toolsdir=%tools_dir%" -cp "%shared%" com.android.sdklib.tool.sdkmanager.SdkManagerCli %*
exit /b %errorlevel%

:avdmanager
call :repository
if errorlevel 1 exit /b 1
"%java%" "-Dcom.android.sdkmanager.toolsdir=%tools_dir%" -cp "%shared%" com.android.sdklib.tool.AvdManagerCli %*
exit /b %errorlevel%

:apkanalyzer
"%java%" "-Dcom.android.sdklib.toolsdir=%tools_dir%" -cp "%shared%;%analysis%" com.android.tools.apk.analyzer.ApkAnalyzerCli %*
exit /b %errorlevel%

:lint
"%java%" -Djava.awt.headless=true -cp "%shared%;%analysis%;%tools_dir%\lib\lint\*" com.android.tools.lint.Main %*
exit /b %errorlevel%

:profgen
"%java%" -cp "%shared%;%analysis%" com.android.tools.profgen.cli.MainKt %*
exit /b %errorlevel%

:resourceshrinker
set "common=%tools_dir%\lib\shared\common-@LIBRARY_VERSION@.jar"
set "sdk_common=%tools_dir%\lib\analysis\sdk-common-@LIBRARY_VERSION@.jar"
"%java%" "-Dcom.android.sdklib.toolsdir=%tools_dir%" -cp "%common%;%sdk_common%;%tools_dir%\lib\shrinker\*;%r8_lib%" com.android.build.shrinker.ResourceShrinkerCli %*
exit /b %errorlevel%

:screenshot2
"%java%" "-Dcom.android.sdklib.toolsdir=%tools_dir%" -cp "%shared%;%analysis%" com.android.screenshot.Screenshot %*
exit /b %errorlevel%

:d8
"%java%" -cp "%r8_lib%" com.android.tools.r8.D8 %*
exit /b %errorlevel%

:r8
"%java%" -cp "%r8_lib%" com.android.tools.r8.R8 %*
exit /b %errorlevel%

:retrace
"%java%" -cp "%r8_lib%" com.android.tools.r8.retrace.Retrace %*
exit /b %errorlevel%

:repository
if not defined SDK_TEST_BASE_URL goto host_catalog
if not "%SDK_TEST_BASE_URL:~-1%"=="/" set "SDK_TEST_BASE_URL=%SDK_TEST_BASE_URL%/"
exit /b 0

:host_catalog
set "arch=%PROCESSOR_ARCHITECTURE%"
if defined PROCESSOR_ARCHITEW6432 set "arch=%PROCESSOR_ARCHITEW6432%"
set "host="
if /i "%arch%"=="AMD64" set "host=x86_64-windows"
if /i "%arch%"=="ARM64" set "host=aarch64-windows"
if not defined host (
    echo Unsupported SDK host 1>&2
    exit /b 1
)
set "SDK_TEST_BASE_URL=https://github.com/aosstudio/sdk/releases/download/latest/%host%-"
exit /b 0
