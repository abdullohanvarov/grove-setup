#!/bin/bash
# sudo asks for the password through this window. It goes straight to sudo and is kept nowhere.
m="Grove Setup needs your password for the boot menu, boot animation and login screen"
if command -v kdialog >/dev/null; then exec kdialog --title "Grove Setup" --password "$m"
elif command -v ksshaskpass >/dev/null; then exec ksshaskpass "$m"; else exit 1; fi
