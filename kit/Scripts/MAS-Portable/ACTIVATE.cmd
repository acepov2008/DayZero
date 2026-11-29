@echo off
setlocal EnableExtensions EnableDelayedExpansion
title Activate Windows + Office

rem ============================================================
rem  Portable Windows 10/11 + Office activator.
rem  Location independent. Safe to re-run. Self-elevating.
rem  Args: --offline  --force  --fetch  /nopause
rem  Exit: 0 ok | 10 win fail | 20 office fail | 30 both
rem        97 engine unreadable | 98 hash mismatch | 99 engine missing
rem ============================================================

set "BASE=%~dp0"
set "MAS_URL=https://dev.azure.com/massgrave/Microsoft-Activation-Scripts/_apis/git/repositories/Microsoft-Activation-Scripts/items?path=/MAS/All-In-One-Version-KL/MAS_AIO.cmd&download=true"
set "FORCEOFF=0"
set "FORCEACT=0"
set "ALLOWFETCH=0"
set "QUIET=0"

:args
if "%~1"=="" goto :argsdone
if /i "%~1"=="--offline" set "FORCEOFF=1"
if /i "%~1"=="--force"   set "FORCEACT=1"
if /i "%~1"=="--fetch"   set "ALLOWFETCH=1"
if /i "%~1"=="/nopause"  set "QUIET=1"
shift
goto :args

:argsdone

rem ---------- pick a writable work folder ----------
set "WORK=%BASE%_work"
echo %BASE% | find "\\" >nul
if not "%errorlevel%"=="0" set "WORK=%TEMP%\MASPortable"
mkdir "%WORK%" >nul 2>&1
echo x>"%WORK%\.wtest" 2>nul
if not exist "%WORK%\.wtest" set "WORK=%TEMP%\MASPortable"
mkdir "%WORK%" >nul 2>&1
if not exist "%WORK%" (
    echo ERROR: no writable work folder.
    endlocal & exit /b 97
)
del /f /q "%WORK%\.wtest" >nul 2>&1

set "MAS=%WORK%\MAS_AIO.cmd"
set "LOG=%WORK%\activation-log.txt"
set "LOGBAK=%BASE%activation-log.txt"

rem ---------- elevation ----------
net session >nul 2>&1
if not "%errorlevel%"=="0" (
    echo Requesting administrator rights...
    powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -ArgumentList '%~1 %~2 %~3' -Verb RunAs" 2>nul
    endlocal & exit /b 0
)

cls
powershell -NoProfile -ExecutionPolicy Bypass -Command "Add-MpPreference -ExclusionPath '%BASE%'" 2>nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "Add-MpPreference -ExclusionPath '%WORK%'" 2>nul

call :log "=== Activation started ==="
call :log "Host: %COMPUTERNAME% / User: %USERNAME%"
call :log "Source: %BASE%"
call :log "Work: %WORK%"

rem ---------- stage engine ----------
call :stageEngine
if not "%errorlevel%"=="0" (
    set "RC=%errorlevel%"
    goto :finish
)

rem ---------- environment ----------
call :getBuild
call :getPType
call :getCaption
if not defined BUILD set "BUILD=0"
if not defined PTYPE set "PTYPE=1"
call :log "OS: %CAPTION% (build %BUILD%, type %PTYPE%)"

set "ONLINE=0"
if "%FORCEOFF%"=="0" (
    call :checknet
    if "%errorlevel%"=="0" set "ONLINE=1"
)
if "%ONLINE%"=="1" (call :log "Network: online") else (call :log "Network: offline")

set "WINFAIL=0"
set "OFFFAIL=0"

rem ============================================================
rem  WINDOWS
rem ============================================================
call :winLicensed
if "%errorlevel%"=="0" if "%FORCEACT%"=="0" (
    call :log "Windows already licensed, skipping."
    goto :office
)

if not "%PTYPE%"=="1" (
    call :log "Server SKU - TSforge."
    call "%MAS%" /Z-Windows /S
    call :pollwin
    goto :wincheck
)
if "%ONLINE%"=="0" (
    call :log "Offline - TSforge ZeroCID."
    call "%MAS%" /Z-Windows /S
    call :pollwin
    goto :wincheck
)
if %BUILD% LSS 10240 (
    call :log "Pre-Windows 10 - TSforge."
    call "%MAS%" /Z-Windows /S
    call :pollwin
    goto :wincheck
)

call :log "HWID attempt..."
call "%MAS%" /HWID /S
call :pollwin
if "%errorlevel%"=="0" goto :wincheck

call :log "HWID failed, trying TSforge..."
call "%MAS%" /Z-Windows /S
call :pollwin
if "%errorlevel%"=="0" goto :wincheck

call :log "TSforge failed, trying Online KMS..."
call "%MAS%" /K-Windows /S
call :pollwin

:wincheck
call :winLicensed
if "%errorlevel%"=="0" (
    call :log "RESULT: Windows ACTIVATED."
) else (
    call :log "RESULT: Windows FAILED."
    set "WINFAIL=1"
)

:office
rem ============================================================
rem  OFFICE
rem ============================================================
call :officePresent
if not "%errorlevel%"=="0" (
    call :log "No Office detected, skipping."
    goto :verify
)
call :officeLicensed
if "%errorlevel%"=="0" if "%FORCEACT%"=="0" (
    call :log "Office already licensed, skipping."
    goto :verify
)

call :log "Ohook attempt..."
call "%MAS%" /Ohook /S
call :polloff
if "%errorlevel%"=="0" goto :offcheck

call :log "Ohook failed, trying TSforge..."
call "%MAS%" /Z-Office /S
call :polloff
if "%errorlevel%"=="0" goto :offcheck

if "%ONLINE%"=="1" (
    call :log "TSforge failed, trying Online KMS..."
    call "%MAS%" /K-Office /S
    call :polloff
)

:offcheck
call :officeLicensed
if "%errorlevel%"=="0" (
    call :log "RESULT: Office ACTIVATED."
) else (
    call :log "RESULT: Office FAILED."
    set "OFFFAIL=1"
)

:verify
call :log "--- Final ---"
call :winLicensed
if "%errorlevel%"=="0" (call :log "Windows: licensed") else (call :log "Windows: NOT licensed")
call :officeLicensed
if "%errorlevel%"=="0" (call :log "Office: licensed") else (call :log "Office: NOT licensed")

set "RC=0"
if "%WINFAIL%%OFFFAIL%"=="10" set "RC=10"
if "%WINFAIL%%OFFFAIL%"=="01" set "RC=20"
if "%WINFAIL%%OFFFAIL%"=="11" set "RC=30"

:finish
call :log "=== Finished, code %RC% ==="
if exist "%BASE%." copy /y "%LOG%" "%LOGBAK%" >nul 2>&1
echo.
if "%RC%"=="0" (echo Activation complete.) else (echo Failed - code %RC%, see the log)
echo Log: %LOG%
if "%QUIET%"=="0" pause
endlocal & exit /b %RC%

rem ============================================================
rem  STAGE ENGINE
rem ============================================================
:stageEngine
set "SRC="
if exist "%BASE%MAS_AIO.cmd" set "SRC=%BASE%MAS_AIO.cmd"
if not defined SRC if exist "%BASE%bin\MAS_AIO.cmd" set "SRC=%BASE%bin\MAS_AIO.cmd"
if not defined SRC if exist "%MAS%" set "SRC=%MAS%"

if not defined SRC (
    if "%ALLOWFETCH%"=="1" goto :stagefetch
    call :checknet
    if not "%errorlevel%"=="0" (
        call :log "ERROR: engine missing and no network."
        exit /b 99
    )
    :stagefetch
    call :log "Engine missing, downloading..."
    if exist "%MAS%" del /f /q "%MAS%" >nul 2>&1
    curl.exe -L -s -m 120 -o "%MAS%" "%MAS_URL%" 2>nul
    if not exist "%MAS%" (
        call :log "ERROR: download failed."
        exit /b 99
    )
    set "SRC=%MAS%"
)

if /i not "%SRC%"=="%MAS%" (
    copy /y "%SRC%" "%MAS%" >nul 2>&1
    if not "%errorlevel%"=="0" (
        call :log "ERROR: cannot read engine (write-protected or dehydrated?)."
        exit /b 97
    )
)

for %%A in ("%MAS%") do (
    if %%~zA LSS 700000 (
        call :log "ERROR: engine too small (%%~zA bytes)."
        exit /b 97
    )
)

set "HASHFILE="
if exist "%BASE%MAS_AIO.sha256.txt" set "HASHFILE=%BASE%MAS_AIO.sha256.txt"
if not defined HASHFILE if exist "%WORK%\MAS_AIO.sha256.txt" set "HASHFILE=%WORK%\MAS_AIO.sha256.txt"
if defined HASHFILE (
    call :verifyhash
    if not "%errorlevel%"=="0" (
        call :log "ERROR: engine hash mismatch."
        exit /b 98
    )
    call :log "Engine hash verified."
)

call :log "Engine staged."
exit /b 0

:verifyhash
set "EXP="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "(Select-String -Path '%HASHFILE%' -Pattern '^[0-9A-Fa-f]{64}$').Line" 2^>nul`) do set "EXP=%%a"
if not defined EXP exit /b 0
set "GOT="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "(Get-FileHash '%MAS%' -Algorithm SHA256).Hash" 2^>nul`) do set "GOT=%%a"
if /i "%GOT%"=="%EXP%" exit /b 0
exit /b 1

rem ============================================================
rem  DETECTION
rem ============================================================
:getBuild
set "BUILD="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "(Get-CimInstance Win32_OperatingSystem).BuildNumber" 2^>nul`) do set "BUILD=%%a"
if not defined BUILD for /f "tokens=2 delims==" %%a in ('wmic os get BuildNumber /value 2^>nul ^| find "="') do set "BUILD=%%a"
set "BUILD=%BUILD: =%"
exit /b 0

:getPType
set "PTYPE="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "(Get-CimInstance Win32_OperatingSystem).ProductType" 2^>nul`) do set "PTYPE=%%a"
if not defined PTYPE for /f "tokens=2 delims==" %%a in ('wmic os get ProductType /value 2^>nul ^| find "="') do set "PTYPE=%%a"
set "PTYPE=%PTYPE: =%"
exit /b 0

:getCaption
set "CAPTION="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "(Get-CimInstance Win32_OperatingSystem).Caption" 2^>nul`) do set "CAPTION=%%a"
if not defined CAPTION set "CAPTION=unknown"
exit /b 0

:checknet
where curl.exe >nul 2>&1
if not "%errorlevel%"=="0" goto :netping
curl.exe -s -m 5 -o nul https://massgrave.dev 2>nul
if "%errorlevel%"=="0" exit /b 0
:netping
ping -n 1 -w 1500 1.1.1.1 >nul 2>&1
if "%errorlevel%"=="0" exit /b 0
exit /b 1

:winLicensed
set "L="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$p=Get-CimInstance SoftwareLicensingProduct -Filter 'ApplicationId=''55c92734-d682-4d71-983e-d6ec3f16059f'' AND LicenseStatus=1 AND PartialProductKey IS NOT NULL'; if($p){'Y'}" 2^>nul`) do set "L=%%a"
if not defined L for /f "tokens=2 delims==" %%a in ('wmic path SoftwareLicensingProduct where "PartialProductKey is not null and LicenseStatus=1 and ApplicationId='55c92734-d682-4d71-983e-d6ec3f16059f'" get LicenseStatus /value 2^>nul ^| find "="') do set "L=1"
if "%L%"=="Y" exit /b 0
if "%L%"=="1" exit /b 0
exit /b 1

:officeLicensed
set "L="
for /f "usebackq delims=" %%a in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$p=Get-CimInstance SoftwareLicensingProduct -Filter 'PartialProductKey IS NOT NULL AND LicenseStatus=1'; if(($p ^| Where-Object {$_.Name -match 'Office'}).Count -gt 0){'Y'}" 2^>nul`) do set "L=%%a"
if not defined L for /f "tokens=2 delims==" %%a in ('wmic path SoftwareLicensingProduct where "PartialProductKey is not null and LicenseStatus=1 and Name like '%%Office%%'" get LicenseStatus /value 2^>nul ^| find "="') do set "L=1"
if "%L%"=="Y" exit /b 0
if "%L%"=="1" exit /b 0
exit /b 1

:officePresent
if exist "%ProgramFiles%\Microsoft Office\root\Office16\ospp.vbs" exit /b 0
if exist "%ProgramFiles(x86)%\Microsoft Office\root\Office16\ospp.vbs" exit /b 0
if exist "%ProgramFiles%\Microsoft Office\Office16\ospp.vbs" exit /b 0
if exist "%ProgramFiles(x86)%\Microsoft Office\Office16\ospp.vbs" exit /b 0
if exist "%ProgramFiles%\Microsoft Office\Office15\ospp.vbs" exit /b 0
if exist "%ProgramFiles(x86)%\Microsoft Office\Office15\ospp.vbs" exit /b 0
reg query "HKLM\SOFTWARE\Microsoft\Office\ClickToRun" >nul 2>&1 && exit /b 0
reg query "HKLM\SOFTWARE\WOW6432Node\Microsoft\Office\ClickToRun" >nul 2>&1 && exit /b 0
exit /b 1

rem ============================================================
rem  POLLING
rem ============================================================
:pollwin
set /a _t=0
:pollwinloop
call :winLicensed
if "%errorlevel%"=="0" exit /b 0
set /a _t+=10
if %_t% GEQ 180 exit /b 1
timeout /t 10 /nobreak >nul
goto :pollwinloop

:polloff
set /a _t=0
:polloffloop
call :officeLicensed
if "%errorlevel%"=="0" exit /b 0
set /a _t+=10
if %_t% GEQ 180 exit /b 1
timeout /t 10 /nobreak >nul
goto :polloffloop

:log
echo [%date% %time%] %~1
>>"%LOG%" echo [%date% %time%] %~1
exit /b 0