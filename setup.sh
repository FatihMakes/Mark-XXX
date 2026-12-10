#!/usr/bin/env bash
# MARK LVIII — one-time setup (macOS / Linux).
#
# Creates the project's virtual environment (.venv) and installs everything into
# it — never into your system Python:
#   1. picks a Python 3.11-3.13 and creates .venv
#   2. installs requirements.txt (pip skips the Windows-only lines by itself)
#   3. downloads the Playwright browsers for web automation (not fatal if it fails)
#
# Safe to run again: it keeps .venv and only installs what is missing, so it is
# also how you update the dependencies.
#
#   ./setup.sh                        use the newest Python 3.11-3.13 it finds
#   ./setup.sh /path/to/python3.13    use this interpreter instead
#
# Two things it deliberately does NOT install:
#   * the optional local wake word ("Hey Jarvis") — one-click, opt-in, from
#     ⚙ → WAKE WORD inside the app;
#   * anything for the avatar — the holographic head renders in software on the
#     PyQt6 and numpy already listed. No GPU, no OpenGL, no extra packages.
#
# Windows: setup.bat
set -euo pipefail

cd "$(dirname "$0")"
VENV=".venv"

# True when interpreter $1 is at least Python 3.11 (the floor this app needs).
at_least_3_11() { "$1" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)' 2>/dev/null; }
# "3.12" for interpreter $1; empty when it does not run.
short_version() { "$1" -c 'import sys; print("%d.%d" % sys.version_info[:2])' 2>/dev/null || true; }

echo "⚙  MARK LVIII setup — detected OS: $(uname -s)"

# ── 1. Python and the virtual environment ─────────────────────────────────────
PY="${1:-}"

if [ -z "$PY" ]; then
    for candidate in python3.13 python3.12 python3.11; do
        if command -v "$candidate" >/dev/null 2>&1; then
            PY="$(command -v "$candidate")"
            break
        fi
    done
fi

if [ -z "$PY" ]; then
    # None of the tested versions is installed. Newer is a warning, not a wall —
    # turning away someone who installed today's Python is a worse first
    # impression than a version that turns out to work. Older or missing: stop.
    if command -v python3 >/dev/null 2>&1 && at_least_3_11 python3; then
        PY="$(command -v python3)"
    else
        echo "❌ No Python 3.11 or newer found."
        echo "   Install one (3.13 is the one this is tested on) and run this again:"
        echo "     macOS:         brew install python@3.13"
        echo "     Debian/Ubuntu: sudo apt install python3 python3-venv"
        exit 1
    fi
fi

VER="$(short_version "$PY")"
if [ -z "$VER" ]; then
    echo "❌ '$PY' does not run as a Python interpreter."
    exit 1
fi
if ! at_least_3_11 "$PY"; then
    echo "❌ $PY is Python $VER — this needs 3.11 or newer."
    exit 1
fi
case "$VER" in
    3.11|3.12|3.13) ;;
    *) echo "⚠️  Python $VER is newer than the 3.13 this is tested on. Continuing — if a"
       echo "   package has no wheel for it yet, install Python 3.13 and run:"
       echo "     rm -rf $VENV && ./setup.sh /path/to/python3.13" ;;
esac

if [ -x "$VENV/bin/python" ]; then
    echo "✅ $VENV already exists ($("$VENV/bin/python" --version 2>&1)) — keeping it."
    echo "   To start over:  rm -rf $VENV && ./setup.sh"
else
    echo "▶ Creating $VENV with $PY (Python $VER)…"
    "$PY" -m venv "$VENV"
fi

# A venv without pip (Debian/Ubuntu without python3-venv leaves one behind when
# it fails) would send the install to the system pip — stop here instead.
if ! "$VENV/bin/python" -m pip --version >/dev/null 2>&1; then
    echo "❌ $VENV has no pip, so nothing could be installed into it."
    echo "   Debian/Ubuntu: sudo apt install python3-venv"
    echo "   Then:          rm -rf $VENV && ./setup.sh"
    exit 1
fi

# From here on only the venv's own interpreter is used, so nothing can end up
# in the system Python.
VPY="$VENV/bin/python"

# ── 2. Dependencies ───────────────────────────────────────────────────────────
echo
echo "▶ Installing Python dependencies (OS-specific extras auto-filtered)…"
if ! "$VPY" -m pip install -r requirements.txt; then
    echo
    echo "❌ Installing the dependencies failed — see the pip output above."
    echo "   Fix the cause and run ./setup.sh again; it picks up where it stopped."
    exit 1
fi

# ── 3. Playwright browsers ────────────────────────────────────────────────────
# Chromium covers Chrome/Edge/Opera/Brave/Vivaldi; Firefox for Firefox. Not
# fatal: these are a few hundred megabytes from a CDN that a corporate network
# or a flaky connection can refuse, and everything except browser automation
# works without them. Failing the whole install there would send a user away
# from a working app.
echo
echo "▶ Installing Playwright browsers (chromium + firefox)…"
if ! "$VPY" -m playwright install chromium firefox; then
    echo
    echo "⚠️  Playwright browsers were not installed."
    echo "    Everything except browser automation works. Retry later with:"
    echo "    $VPY -m playwright install chromium firefox"
fi

# ── 4. Checks and notes ───────────────────────────────────────────────────────
# The avatar's face is a shipped file; a truncated clone should say so.
FACE="core/face_model.obj"
if [ ! -f "$FACE" ] || [ "$(wc -c < "$FACE" | tr -d ' ')" -lt 4096 ]; then
    echo
    echo "⚠️  $FACE is missing or truncated — the avatar will fall back to the plain glowing core."
    echo "    Re-clone the repository, or fetch that one file again."
fi

case "$(uname -s)" in
    Darwin)
        echo
        echo "ℹ️  macOS note — volume, brightness and reminders use the built-in 'osascript' /"
        echo "    LaunchAgents, so no extra tools are required."
        echo "    Accessibility and Screen Recording must be granted under System Settings →"
        echo "    Privacy & Security, or typing, clicking and seeing the screen do nothing."
        echo "    For Safari automation only: python -m playwright install webkit"
        ;;
    Linux)
        echo
        echo "ℹ️  Linux note — a few voice-controlled OS actions shell out to native tools."
        echo "    Install the ones you'll use via your package manager:"
        echo "      • volume      → pulseaudio-utils   (pactl)"
        echo "      • brightness  → brightnessctl"
        echo "      • reminders   → systemd (systemd-run) or 'at'"
        echo "      • open URLs   → xdg-utils          (xdg-open)"
        ;;
esac

echo
echo "✅ Setup complete! Everything was installed into $(pwd)/$VENV"
echo "   1) Launch it:  source $VENV/bin/activate && python main.py"
echo "                  (or without activating:  $VENV/bin/python main.py)"
echo "   2) Paste your free Gemini API key when the setup screen appears."
echo "   3) (Optional) Enable 'Hey Jarvis' from ⚙ → WAKE WORD."
