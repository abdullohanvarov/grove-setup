# Grove Setup

Turns a fresh KDE Plasma 6 into this desktop with one click. Pick a theme, tick the parts you want, press **Apply**.

![Desktop](docs/desktop.jpg)

## Install

Download `grove-setup.run` from the [latest release](../../releases/latest), then:

```bash
bash grove-setup.run
```

No window, everything at once:

```bash
bash grove-setup.run --all
```

Log out and in once when it is done.

![The app](docs/window.png)

## Parts

| Part | What it does |
| --- | --- |
| Look | Six themes: Dune, Grove, Frost, Ember, Bloom, Ink. Switch later with `desktop-theme <name>` |
| Panel and dock | Slim top panel, floating dock |
| Control center | Wi-Fi, Bluetooth, sound and more in one popup |
| Search | Opens with the Meta key and replaces KRunner |
| Media player | In the panel while something plays |
| Animations | Short, light window and popup motion |
| Tiling | Meta + arrows, also across monitors |
| Dolphin | Cleaner toolbar and sidebar |
| Boot menu, boot animation, login screen | GRUB, Plymouth and SDDM in the Dune look. These ask for your password |

## Undo

Your settings are saved before the first change. Press **Undo everything** in the app, or run:

```bash
python3 ~/.local/share/grove-setup/engine/setup.py undo
```

## Tested on

Debian 13 with Plasma 6.3.6, using a blank KDE profile, and a throwaway copy of the system for the boot parts. Fedora, Arch and Ubuntu are supported in the code but not tested yet. Widgets that do not work on your Plasma version are replaced by the standard ones.

The boot parts change GRUB and the startup image. Have a way to recover before you use them on a computer you depend on.

## Build

```bash
./get-icons.sh
./build.sh
```

Credits are in [CREDITS](CREDITS).

Made by [Abdulloh Anvarov](https://anvarov.me). More about [Grove Setup](https://anvarov.me/grove-setup).
