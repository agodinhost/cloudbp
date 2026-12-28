@echo off
setlocal

set "BASH_EXE=C:\Program Files\Git\bin\bash.exe"
if not exist "%BASH_EXE%" set "BASH_EXE="
if not defined BASH_EXE for %%I in (bash.exe) do set "BASH_EXE=%%~$PATH:I"

if not defined BASH_EXE (
    echo ERROR: Git Bash is required.
    echo Install Git for Windows.
    exit /b 1
)

"%BASH_EXE%" "%~dp0cloudbp.sh" %*
exit /b %ERRORLEVEL%
