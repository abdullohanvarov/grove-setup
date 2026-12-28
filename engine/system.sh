#!/bin/bash
# system.sh apply|undo grub,plymouth,sddm,widgets     Boot menu, boot animation, login screen. Runs as root.
set -e; cd "$(dirname "$0")/../data/boot"; export PATH=$PATH:/usr/sbin:/sbin LC_ALL=C.UTF-8
[ "$(id -u)" = 0 ] || { echo "Needs root" >&2; exit 1; }
echo STARTED; B=/var/backups/grove-setup; mkdir -p $B; chmod 755 $B; touch $B/parts; has(){ [[ ",$P," == *",$1,"* ]]; }; P=$2
MK=$(command -v grub-mkconfig || command -v grub2-mkconfig || true); G=/boot/grub; [ -d /boot/grub2 ] && G=/boot/grub2
CHECK=$(command -v grub-script-check || command -v grub2-script-check || true)
deb(){ [ -e /etc/debian_version ]; }
keep(){ [ -e "$B/files$1" ] || [ -e "$B/files$1.absent" ] || { mkdir -p "$B/files$(dirname "$1")"; if [ -e "$1" ]; then cp -a "$1" "$B/files$1"; else touch "$B/files$1.absent"; fi; }; }
back(){ if [ -e "$B/files$1" ]; then cp -a "$B/files$1" "$1"; elif [ -e "$B/files$1.absent" ]; then rm -f "$1"; fi; rm -f "$B/files$1" "$B/files$1.absent"; }
opts(){ # name, text: boot settings, as an own file where the system reads those
  if deb; then mkdir -p /etc/default/grub.d; printf '%s\n' "$2" > /etc/default/grub.d/zz-grove-$1.cfg
  else keep /etc/default/grub; unopts $1; printf '# grove-%s start\n%s\n# grove-%s end\n' $1 "$2" $1 >> /etc/default/grub; fi; }
unopts(){ rm -f /etc/default/grub.d/zz-grove-$1.cfg; [ -e /etc/default/grub ] && sed -i "/^# grove-$1 start$/,/^# grove-$1 end$/d" /etc/default/grub; true; }
menu(){ # writes the boot menu only if the new one passes its checks
  [ -n "$MK" ] && [ -e $G/grub.cfg ] || return 0
  $MK -o $B/new.cfg >$B/log 2>&1 || { tail -2 $B/log >&2; return 1; }
  local old new; old=$(grep -cE '^[[:space:]]*(menuentry|blscfg)' $G/grub.cfg || true); new=$(grep -cE '^[[:space:]]*(menuentry|blscfg)' $B/new.cfg || true)
  [ -z "$CHECK" ] || $CHECK $B/new.cfg || return 1
  [ "$new" -gt 0 ] && [ "$new" -ge "$old" ] || { echo "The new boot menu had $new entries instead of $old, so the old one was kept" >&2; return 1; }
  cat $B/new.cfg > $G/grub.cfg; }
initrd(){ if command -v update-initramfs >/dev/null; then update-initramfs -u -k "$(uname -r)" >$B/log 2>&1
  elif command -v dracut >/dev/null; then dracut -f >$B/log 2>&1
  elif command -v mkinitcpio >/dev/null; then mkinitcpio -P >$B/log 2>&1; fi || { tail -2 $B/log >&2; return 1; }; }
undo_grub(){ unopts menu; rm -rf $G/themes/grove-dune /etc/grub.d/10_grove; for f in 10_linux 05_debian_theme; do [ -e $B/x-$f ] && { chmod +x /etc/grub.d/$f; rm -f $B/x-$f; }; done; true; }
undo_plymouth(){ unopts splash; back /etc/plymouth/plymouthd.conf; rm -rf /usr/share/plymouth/themes/dune; }
undo_sddm(){ rm -rf /etc/sddm.conf.d/zz-grove-setup.conf /usr/share/sddm/themes/dune; back /etc/sddm.conf; }
if [ "$1" = undo ]; then
  grep -qx sddm $B/parts && undo_sddm; m=; i=
  grep -qx grub $B/parts && { undo_grub; m=1; }; grep -qx plymouth $B/parts && { undo_plymouth; m=1; i=1; }
  [ -z "$m" ] || menu; [ -z "$i" ] || initrd; rm -f $B/parts; exit 0
fi
install_pkgs(){ [ $# -gt 0 ] || return 0
  if command -v apt-get >/dev/null; then DEBIAN_FRONTEND=noninteractive timeout 600 apt-get install -y --no-install-recommends "$@"
  elif command -v dnf >/dev/null; then timeout 600 dnf install -y "$@"
  elif command -v pacman >/dev/null; then timeout 600 pacman -S --needed --noconfirm "$@"; else return 1; fi >$B/pkg.log 2>&1 || echo "NOTE Some packages could not be installed (no internet?): $*"; }
any(){ local f; for f in "$@"; do [ -e "$f" ] && return 0; done; return 1; }
qml(){ any /usr/lib/*/qt6/qml/org/kde/$1 /usr/lib*/qt6/qml/org/kde/$1; }
script_so(){ any /usr/lib/*/plymouth/script.so /usr/lib*/plymouth/script.so; }
need=(); if has widgets; then
  qml plasma/networkmanagement || need+=(plasma-nm); qml plasma/private/volume || need+=(plasma-pa); qml plasma/private/battery || need+=(powerdevil); qml bluezqt || need+=(bluedevil); qml milou || need+=(milou)
  /usr/bin/python3 -c 'import dbus, gi' 2>/dev/null || { if command -v pacman >/dev/null; then need+=(python-dbus python-gobject); elif command -v dnf >/dev/null; then need+=(python3-dbus python3-gobject); else need+=(python3-dbus python3-gi); fi; }
fi
if has plymouth && ! script_so; then need+=(plymouth); command -v dnf >/dev/null && need+=(plymouth-plugin-script); fi
install_pkgs "${need[@]}"
done_part(){ grep -qx $1 $B/parts || echo $1 >> $B/parts; }
m=; i=; trap 'e=$?; [ $e = 0 ] || { [ -z "$g1" ] || undo_grub; [ -z "$p1" ] || undo_plymouth; }' EXIT
if has sddm; then
  if [ -e /etc/sddm.conf.d/50-dune.conf ]; then echo "NOTE The login screen is already set up on this computer."
  elif ! command -v sddm-greeter-qt6 >/dev/null; then echo "NOTE The login screen was skipped: this system does not use SDDM for Qt 6."
  else mkdir -p /usr/share/sddm/themes/dune /etc/sddm.conf.d; cp sddm/* /usr/share/sddm/themes/dune/; chmod -R a+rX /usr/share/sddm/themes/dune
    if [ -e /etc/sddm.conf ] && grep -q '^Current=' /etc/sddm.conf; then keep /etc/sddm.conf; sed -i 's/^Current=.*/Current=dune/' /etc/sddm.conf; fi
    printf '[General]\nInputMethod=\n\n[Theme]\nCurrent=dune\n' > /etc/sddm.conf.d/zz-grove-setup.conf; done_part sddm; fi
fi
if has grub; then
  if [ -e /etc/grub.d/10_dune ]; then echo "NOTE The boot menu is already set up on this computer."
  elif [ -z "$MK" ] || [ ! -e $G/grub.cfg ]; then echo "NOTE The boot menu was skipped: this system does not start with GRUB."
  else g1=1; mkdir -p $G/themes/grove-dune; cp -r grub/* $G/themes/grove-dune/
    opts menu "GRUB_THEME=$G/themes/grove-dune/theme.txt
GRUB_GFXMODE=1920x1080,auto
GRUB_GFXPAYLOAD_LINUX=keep
GRUB_TERMINAL_OUTPUT=gfxterm
GRUB_TIMEOUT_STYLE=menu
[ \"\${GRUB_TIMEOUT:-0}\" -gt 0 ] 2>/dev/null || GRUB_TIMEOUT=5"
    if deb; then   # same entries, without the "Loading Linux" text and the stock picture flashing first
      for f in 10_linux 05_debian_theme; do [ -x /etc/grub.d/$f ] && { chmod -x /etc/grub.d/$f; touch $B/x-$f; }; done
      printf '#!/bin/sh\n# Grove Setup: the usual entries without the loading messages\nset -e\nout=$(sh /etc/grub.d/10_linux)\nprintf "%%s\\n" "$out" | sed -E "/^[[:space:]]*echo[[:space:]]/d"\n' > /etc/grub.d/10_grove; chmod 755 /etc/grub.d/10_grove; fi
    m=1; fi
fi
if has plymouth; then
  if [ -e /etc/default/grub.d/50-dune.cfg ]; then echo "NOTE The boot animation is already set up on this computer."
  elif ! script_so; then echo "NOTE The boot animation was skipped: Plymouth is not installed."
  else p1=1; keep /etc/plymouth/plymouthd.conf; mkdir -p /usr/share/plymouth/themes/dune /etc/plymouth; cp plymouth/* /usr/share/plymouth/themes/dune/
    printf '[Daemon]\nTheme=dune\nShowDelay=0\nDeviceTimeout=8\n' > /etc/plymouth/plymouthd.conf
    if [ -n "$MK" ]; then opts splash 'for w in quiet splash loglevel=3 udev.log_level=3 vt.global_cursor_default=0; do case " $GRUB_CMDLINE_LINUX_DEFAULT " in *" $w "*) ;; *) GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT $w";; esac; done'
    else echo "NOTE Add \"quiet splash\" to your boot options to see the boot animation."; fi
    if command -v mkinitcpio >/dev/null && ! grep -q '^HOOKS=.*plymouth' /etc/mkinitcpio.conf; then echo "NOTE Add plymouth to HOOKS in /etc/mkinitcpio.conf to see the boot animation."; fi
    m=1; i=1; fi
fi
[ -z "$m" ] || menu; [ -z "$i" ] || initrd
[ -z "$g1" ] || done_part grub; [ -z "$p1" ] || done_part plymouth
