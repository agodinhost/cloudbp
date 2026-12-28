@echo off
setlocal EnableExtensions

rem Run from the project root, where bin\ exists.
set "ROOT=%CD%"
set "VERSION_FILE=%ROOT%\VERSION"
if not exist "%VERSION_FILE%" (
    echo ERROR: Missing VERSION 1>&2
    exit /b 1
)
if not exist "%ROOT%\bin\cloudbp.cmd" (
    echo ERROR: Missing bin\cloudbp.cmd 1>&2
    exit /b 1
)
where tar.exe >nul 2>&1
if errorlevel 1 (
    echo ERROR: tar.exe not found 1>&2
    exit /b 1
)

set /p "VERSION=" < "%VERSION_FILE%"
if not defined VERSION (
    echo ERROR: Empty VERSION file 1>&2
    exit /b 1
)

set "DIST=%ROOT%\dist"
if not exist "%DIST%" mkdir "%DIST%"
set "ZIP=%DIST%\cloudbp-%VERSION%.zip"

rem Include bin/ as the top-level directory inside the archive.
tar.exe -a -c -f "%ZIP%" -C "%ROOT%" bin
if errorlevel 1 (
    echo ERROR: Failed to create ZIP 1>&2
    exit /b 1
)
echo Created: %ZIP%
tar.exe -tf "%ZIP%"
exit /b 0
