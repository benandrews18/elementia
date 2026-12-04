"""Play the game on the desktop in a phone's or an iPad's shape.

  python godot/tools/view.py ipad        iPad / iPad Air (820 x 1180)
  python godot/tools/view.py ipad-mini   (744 x 1133)
  python godot/tools/view.py ipad-pro    iPad Pro 13" and older iPads, 3:4 (1024 x 1366)
  python godot/tools/view.py phone       the project's own size (390 x 844)

The game stretches to the window (canvas_items, expand), so the window's
shape decides the layout; it is shrunk to fit the screen, keeping that
shape. The window can be resized while it runs, unless --fixed is added (the
desktop shortcut: pythonw view.py ipad --fixed).
"""
import ctypes
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GODOT = "C:/Users/benan/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe"
SIZES = {"phone": (390, 844), "ipad": (820, 1180), "ipad-mini": (744, 1133), "ipad-pro": (1024, 1366)}


def main():
    name = sys.argv[1] if len(sys.argv) > 1 else "ipad"
    if name not in SIZES:
        sys.exit(f"unknown device {name!r}: one of {', '.join(SIZES)}")
    w, h = SIZES[name]
    ctypes.windll.user32.SetProcessDPIAware()
    screen_h = ctypes.windll.user32.GetSystemMetrics(1)
    k = min(1.0, (screen_h - 120) / h)  # room for the title bar and the taskbar
    size = f"{round(w * k)}x{round(h * k)}"
    print(f"{name}: {w}x{h}, shown at {size}")
    subprocess.Popen([GODOT, "--path", str(ROOT), "--resolution", size] + (["--", "--fixed"] if "--fixed" in sys.argv else []))


if __name__ == "__main__":
    main()
