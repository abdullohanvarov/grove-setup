#!/bin/bash
# Builds the single-file installer grove-setup.run from engine/, gui/ and data/
cd "$(dirname "$0")"; rm -rf engine/__pycache__; O=${1:-grove-setup.run}
[ -d data/icons/Papirus ] || { echo "Run get-icons.sh first"; exit 1; }
cat > "$O" <<'H'
#!/bin/bash
# Grove Setup: run with  bash grove-setup.run            opens the app
#                        bash grove-setup.run --all      sets everything up without the window
set -e; me=$(readlink -f "$0"); D=${XDG_DATA_HOME:-$HOME/.local/share}
[ "$(id -u)" != 0 ] || { echo "Run this as your normal user, without sudo."; exit 1; }
for t in xz tar python3 plasmashell; do command -v $t >/dev/null || { echo "This needs $t, which is not installed."; exit 1; }; done
echo "Unpacking..."; T=$(mktemp -d "${D%/}/.grove-setup.XXXX" 2>/dev/null || { mkdir -p "$D"; mktemp -d "$D/.grove-setup.XXXX"; }); trap 'rm -rf "$T"' EXIT
tail -n +$(($(grep -an -m1 '^#PAYLOAD$' "$me" | cut -d: -f1) + 1)) "$me" | xz -d | tar -C "$T" -x
rm -rf "$D/grove-setup" "$D/plasma/plasmoids/org.grove.setup"; mkdir -p "$D/plasma/plasmoids" "$D/applications"
mv "$T/gui" "$D/plasma/plasmoids/org.grove.setup"; mkdir "$D/grove-setup"; mv "$T/engine" "$T/data" "$D/grove-setup/"
printf '[Desktop Entry]\nType=Application\nName=Grove Setup\nComment=Set up the whole desktop look\nExec=plasmawindowed org.grove.setup\nIcon=preferences-desktop-theme-global\nCategories=Qt;KDE;Settings;\n' > "$D/applications/grove-setup.desktop"
kbuildsycoca6 >/dev/null 2>&1 || true; rm -rf "$T"
if [ "$1" = --all ]; then exec python3 "$D/grove-setup/engine/setup.py" apply "${@:2}"; fi
echo "Ready. It is also in your app list as Grove Setup."
if [ -n "$WAYLAND_DISPLAY$DISPLAY" ] && [ "$1" != --no-open ]; then setsid -f plasmawindowed org.grove.setup >/dev/null 2>&1; fi
exit 0
#PAYLOAD
H
tar --sort=name --owner=0 --group=0 --exclude=preview.jpg -c engine gui data | xz -T4 -3 >> "$O"; chmod +x "$O"; ls -la "$O"
