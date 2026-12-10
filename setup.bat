@echo off
rem MARK LVIII - one-time setup (Windows).
rem
rem Creates the project's virtual environment (.venv) and installs everything into
rem it - never into your system Python:
rem   1. picks a Python 3.11-3.13 and creates .venv
rem   2. installs requirements.txt (pip skips the other systems' lines by itself)
rem   3. downloads the Playwright browsers for web automation (not fatal if it fails)
rem
rem Safe to run again: it keeps .venv and only installs what is missing, so it is
rem also how you update the dependencies.
rem
rem   setup.bat                          use the newest Python 3.11-3.13 it finds
rem   setup.bat C:\path\to\python.exe    use this interpreter instead
rem
rem Run it from a terminal (cmd or PowerShell) in this folder, so the messages
rem stay on screen. macOS / Linux: setup.sh
setlocal EnableExtensions
cd /d "%~dp0"
set "VENV=.venv"
set "PY="

echo [..] MARK LVIII setup - Windows

rem -- 1. Python and the virtual environment ------------------------------------
if not "%~1"=="" (
    set PY="%~1"
) else (
    rem The "py" launcher picks an installed version by number.
    for %%V in (3.13 3.12 3.11) do (
        if not defined PY (
            py -%%V -c "import sys" >nul 2>&1 && set "PY=py -%%V"
        )
    )
)

if not defined PY (
    rem None of the tested versions found. Newer is a warning, not a wall - but
    rem an older or missing one is a stop.
    python -c "import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
    if not errorlevel 1 set "PY=python"
)

if not defined PY (
    echo [X] No Python 3.11 or newer found.
    echo     Install Python 3.13 from https://www.python.org/downloads/ and run this again.
    echo     Tick "Add python.exe to PATH" in the installer.
    exit /b 1
)

%PY% -c "import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
if errorlevel 1 (
    echo [X] That Python is missing or older than 3.11 - this needs 3.11 or newer.
    exit /b 1
)

%PY% -c "import sys; sys.exit(0 if sys.version_info[:2] <= (3, 13) else 1)" >nul 2>&1
if errorlevel 1 (
    echo [!] This Python is newer than the 3.13 this is tested on. Continuing - if a
    echo     package has no wheel for it yet, install Python 3.13 and run:
    echo       rmdir /s /q %VENV%  and then  setup.bat
)

if exist "%VENV%\Scripts\python.exe" (
    echo [OK] %VENV% already exists - keeping it.
    echo      To start over:  rmdir /s /q %VENV%  and run setup.bat again.
) else (
    echo [..] Creating %VENV% ...
    %PY% -m venv "%VENV%"
    if errorlevel 1 (
        echo [X] Could not create the virtual environment.
        exit /b 1
    )
)

rem From here on only the venv's own interpreter is used, so nothing can end up
rem in the system Python.
set "VPY=%VENV%\Scripts\python.exe"

"%VPY%" -m pip --version >nul 2>&1
if errorlevel 1 (
    echo [X] %VENV% has no pip, so nothing could be installed into it.
    echo     Delete it with  rmdir /s /q %VENV%  and run setup.bat again.
    exit /b 1
)

rem -- 2. Dependencies -----------------------------------------------------------
echo.
echo [..] Installing Python dependencies - OS-specific extras auto-filtered ...
"%VPY%" -m pip install -r requirements.txt
if errorlevel 1 (
    echo.
    echo [X] Installing the dependencies failed - see the pip output above.
    echo     Fix the cause and run setup.bat again; it picks up where it stopped.
    exit /b 1
)

rem -- 3. Playwright browsers ----------------------------------------------------
rem Chromium covers Chrome/Edge/Opera/Brave/Vivaldi; Firefox for Firefox. Not
rem fatal: a few hundred megabytes from a CDN that a corporate network or a flaky
rem connection can refuse; everything except browser automation works without them.
echo.
echo [..] Installing Playwright browsers - chromium + firefox ...
"%VPY%" -m playwright install chromium firefox
if errorlevel 1 (
    echo.
    echo [!] Playwright browsers were not installed.
    echo     Everything except browser automation works. Retry later with:
    echo     %VPY% -m playwright install chromium firefox
)

rem -- 4. Checks and notes -------------------------------------------------------
rem The avatar's face is a shipped file; a truncated clone should say so.
set "FACESIZE=0"
if exist "core\face_model.obj" for %%F in ("core\face_model.obj") do set "FACESIZE=%%~zF"
if %FACESIZE% LSS 4096 (
    echo.
    echo [!] core\face_model.obj is missing or truncated - the avatar will fall back
    echo     to the plain glowing core. Re-clone the repository, or fetch that file again.
)

rem pywin32 needs a post-install step on some machines; desktop-shortcut creation
rem uses a slower fallback without it.
"%VPY%" -c "import win32com.client" >nul 2>&1
if errorlevel 1 (
    echo.
    echo [!] pywin32 did not register correctly - desktop-shortcut creation will use a
    echo     slower fallback. To fix it, run:
    echo       %VPY% -m pip install --force-reinstall pywin32
    echo       %VPY% %VENV%\Scripts\pywin32_postinstall.py -install
)

echo.
echo [OK] Setup complete! Everything was installed into %CD%\%VENV%
echo    1) Launch it:   %VENV%\Scripts\activate    then    python main.py
echo                    or without activating:  %VPY% main.py
echo                    PowerShell activation:  %VENV%\Scripts\Activate.ps1
echo    2) Paste your free Gemini API key when the setup screen appears.
echo    3) Optional: enable "Hey Jarvis" from the gear menu - WAKE WORD.
endlocal
