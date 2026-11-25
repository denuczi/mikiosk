# Desktop branding

Mikiosk uses the owner-supplied symbol, not a store profile logo. The shared
`MikioskBrand` widget is used in the workspace, first-run setup and About.
A symmetric internal navigation gutter keeps the logo and destinations aligned;
Settings is pinned and has the same width as the scrolling destinations.
The thumb fades when not in use. The original cart icons retain their meaning.

## Linux

The GTK window loads `data/mikiosk.png` relative to the actual executable.
The CMake bundle includes a desktop entry and hicolor icons. A portable bundle
is not automatically registered with the operating system. To register a
specific existing bundle for the current user (no sudo), run:

```sh
python3 tool/register_linux_desktop.py --bundle build/linux/x64/debug/bundle
```

For a release use its actual stable bundle path instead. Re-run registration
if the bundle moves. KDE/GNOME may cache launcher icons; an existing pinned
shortcut may need to be removed and pinned again. Distribution packaging should
install the supplied desktop entry and hicolor resources in the standard XDG
locations, and make the `mikiosk` executable available at its declared path.
Do not register a temporary debug bundle as a permanent release launcher.

## Windows

The existing runner resource `app_icon.ico` now contains the official symbol
at 16, 24, 32, 48, 64, 128 and 256 pixels. The runner already references it.
Verify the rebuilt executable, title bar and taskbar on Windows. Cached pinned
icons may need to be refreshed. No database or Flutter dependency changes.

Native icons are derived from the supplied original transparent PNG. The
white rounded backing preserves contrast on light and dark desktop panels.
