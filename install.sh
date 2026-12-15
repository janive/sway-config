#!/usr/bin/env bash
# Richtet die Sway-Configs per Symlink ein. Idempotent: beliebig oft
# ausführbar. Vorhandene Dateien/Verzeichnisse werden NICHT überschrieben,
# sondern nach <name>.bak-<datum> verschoben.
#
#   ./install.sh            Symlinks, Theme erzeugen, Verzeichnisse anlegen
#   ./install.sh --system   zusätzlich (sudo) den Sitzungseintrag anlegen und
#                           den Anmeldebildschirm einrichten: greetd + nwg-hello
#                           (Debian) bzw. greetd + ReGreet (Tumbleweed, dazu
#                           PAM für den Schlüsselbund und zypper-refresh.timer;
#                           Debian: Drop-in für apt-daily.timer)
#   ./install.sh --system --greetd
#                           zusätzlich den bisherigen Display-Manager (SDDM …)
#                           ab- und greetd einschalten (wirkt beim nächsten Neustart)
#   ./install.sh -n         Probelauf: nur anzeigen, was passieren würde
#
# Rechnerspezifisches liegt in hosts/<hostname>/ (kanshi-Profile, sway.d/).
# Rechner aus ~/git/sway-hosts (SWAY_HOSTS) werden verlinkt, sonst aus hosts/default/ kopiert.
# Persönliches (Tastaturlayout, Module wie Emacs) steht in
# ~/.config/sway-desktop/local.conf – beim ersten Lauf aus local.conf.example.
#
# Pakete installiert install-packages.sh (getrennt, braucht sudo).
set -euo pipefail

repo="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
# shellcheck source=config/sway/scripts/lib.sh
. "$repo/config/sway/scripts/lib.sh"   # SD_DISTRO, pkg_installed
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}/sway-desktop"
stamp="$(date +%Y%m%d-%H%M%S)"
# Rechnername bestimmt hosts/<name>/ (Monitorprofile, Laptop-Einstellungen …)
host="$(hostname -s)"

dry=0; system=0; use_greetd=0
for a in "$@"; do
    case "$a" in
        -n|--dry-run) dry=1 ;;
        --system)     system=1 ;;
        --greetd)     system=1; use_greetd=1 ;;
        *) echo "Unbekannte Option: $a" >&2; exit 2 ;;
    esac
done

run() { if (( dry )); then echo "  [probe] $*"; else "$@"; fi; }

# link <quelle> <ziel>: Ziel als Symlink auf Quelle; Vorhandenes sichern.
link() {
    local src="$1" dst="$2"
    if [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]]; then
        echo "  ok      ${dst/#$HOME/\~}"
        return
    fi
    run mkdir -p "$(dirname "$dst")"
    if [[ -e "$dst" || -L "$dst" ]]; then
        echo "  sichere ${dst/#$HOME/\~} → $(basename "$dst").bak-$stamp"
        run mv "$dst" "$dst.bak-$stamp"
    fi
    echo "  link    ${dst/#$HOME/\~} → ${src/#$HOME/\~}"
    run ln -s "$src" "$dst"
}

echo "== Theme erzeugen"
mode="$(cat "$state/mode" 2>/dev/null || echo light)"
run "$repo/config/sway/scripts/theme-gen" "$mode"
(( dry )) || { mkdir -p "$state"; [[ -e "$state/mode" ]] || echo "$mode" > "$state/mode"; }
echo "  Modus: $mode"

echo "== Configs aus dem Repo"
for d in sway waybar foot fuzzel; do
    link "$repo/config/$d" "$cfg/$d"
done

echo "== Rechnerspezifisches (hosts/$host)"
# hosts/<rechner> ist nicht im Repo (Monitor-Seriennummern, Hardware).
# Gibt es den Rechner im privaten Hosts-Repo, wird er verlinkt, sonst
# entsteht eine unversionierte Kopie der Vorlage hosts/default.
hosts_priv="${SWAY_HOSTS:-$(dirname "$repo")/sway-hosts}"
if [[ ! -e "$repo/hosts/$host" ]]; then
    if [[ -d "$hosts_priv/$host" ]]; then
        echo "  link    hosts/$host → ${hosts_priv/#$HOME/\~}/$host"
        run ln -s "$hosts_priv/$host" "$repo/hosts/$host"
    else
        echo "  neu     hosts/$host aus hosts/default angelegt (nicht im Repo;"
        echo "          zum Versionieren nach ${hosts_priv/#$HOME/\~}/$host verschieben)"
        run cp -r "$repo/hosts/default" "$repo/hosts/$host"
    fi
fi
# Alter Link aus früheren Versionen: ~/.config/kanshi → config/kanshi (gibt es nicht mehr)
if [[ -L "$cfg/kanshi" ]]; then
    echo "  entferne alten Link ~/.config/kanshi"
    run rm "$cfg/kanshi"
fi
link "$repo/hosts/$host"        "$cfg/sway-desktop/host"
link "$repo/hosts/$host/kanshi" "$cfg/kanshi/config"
# Nur die Sway-Datei – das Verzeichnis gehört allen Desktops
link "$repo/config/xdg-desktop-portal/sway-portals.conf" "$cfg/xdg-desktop-portal/sway-portals.conf"

echo "== Persönliches (~/.config/sway-desktop/local.conf, nicht im Repo)"
# Einmal aus local.conf.example anlegen, danach nie mehr anfassen.
# Emacs installiert → Emacs-Modul an. Tastaturlayout ≠ de → eintragen.
local_conf="$cfg/sway-desktop/local.conf"
emacs_module=0
if [[ -e "$local_conf" ]]; then
    echo "  ok      ${local_conf/#$HOME/\~} (bleibt, wie sie ist)"
    grep -qE '^[[:space:]]*include[[:space:]].*modules/emacs\.conf' "$local_conf" && emacs_module=1
else
    tmp="$(mktemp)"
    cp "$repo/local.conf.example" "$tmp"
    if command -v emacs >/dev/null 2>&1; then
        sed -i 's|^#include \(~/.config/sway/modules/emacs.conf\)|include \1|' "$tmp"
        emacs_module=1
        echo "  modul   emacs (Emacs ist installiert)"
    fi
    kb="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Layout: *//p')"
    kbv="$(localectl status 2>/dev/null | sed -n 's/^ *X11 Variant: *//p')"
    if [[ -n "$kb" && "$kb" != de ]]; then
        sed -i "s|^#set \$kb_layout  us|set \$kb_layout  $kb|; s|^#set \$kb_variant \"\"|set \$kb_variant \"$kbv\"|" "$tmp"
        echo "  layout  $kb${kbv:+ ($kbv)} (aus localectl)"
    fi
    echo "  neu     ${local_conf/#$HOME/\~}"
    run mkdir -p "$(dirname "$local_conf")"
    run install -m 644 "$tmp" "$local_conf"
    rm -f "$tmp"
fi

echo "== Erzeugte Dateien (Farben je nach Modus)"
link "$state/theme/swaylock-config" "$cfg/swaylock/config"
link "$state/theme/mako-config"     "$cfg/mako/config"
link "$state/theme/qt5ct.conf"      "$cfg/qt5ct/qt5ct.conf"
link "$state/theme/qt6ct.conf"      "$cfg/qt6ct/qt6ct.conf"

echo "== systemd-User-Units (Zeitsteuerung Hell/Dunkel, NICHT aktiviert)"
for u in "$repo"/systemd/*; do
    link "$u" "$cfg/systemd/user/$(basename "$u")"
done
(( dry )) || systemctl --user daemon-reload 2>/dev/null || true

echo "== Debians global aktivierte User-Units sperren (nur für diesen Benutzer)"
# waybar, mako und foot-server hängen per /etc/systemd/user/ an
# graphical-session.target und starten sonst in JEDER Sitzung – auch in
# Plasma – bzw. doppelt neben dem Autostart dieser Config.
for u in waybar.service mako.service foot-server.service foot-server.socket; do
    if [[ "$(systemctl --user is-enabled "$u" 2>/dev/null)" == masked ]]; then
        echo "  ok      $u (gesperrt)"
    else
        echo "  sperre  $u"
        run systemctl --user mask "$u"
    fi
done

echo "== Eigene Programmeinträge (~/.local/share/applications)"
apps="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
# Bisher nur Emacs (Dateien und mailto: im laufenden Emacs). Ohne Emacs-Modul
# nicht anlegen – sonst würde mime-defaults Text-Dateien darauf zeigen lassen.
(( emacs_module )) || echo "  übersprungen: Emacs-Modul ist aus (local.conf)"
for f in "$repo"/session/emacs-*.desktop.in; do
    (( emacs_module )) || break
    dst="$apps/$(basename "$f" .in)"
    tmp="$(mktemp)"
    sed "s|@SCRIPTS@|$cfg/sway/scripts|" "$f" > "$tmp"
    if cmp -s "$tmp" "$dst" 2>/dev/null; then
        echo "  ok      ${dst/#$HOME/\~}"
    else
        run mkdir -p "$apps"
        run install -m 644 "$tmp" "$dst"
        echo "  install ${dst/#$HOME/\~}"
    fi
    rm -f "$tmp"
done

echo "== Standardprogramme für xdg-open (config/mime-defaults.list)"
if (( dry )); then
    "$repo/config/sway/scripts/mime-defaults" -n
else
    "$repo/config/sway/scripts/mime-defaults"
fi

echo "== Verzeichnisse"
run xdg-user-dirs-update
pics="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Bilder")"
run mkdir -p "$pics/Bildschirmfotos"
echo "  ${pics/#$HOME/\~}/Bildschirmfotos"

# sysinst <quelle> <ziel>: nur installieren, wenn sich etwas geändert hat
sysinst() {
    if cmp -s "$1" "$2" 2>/dev/null; then
        echo "  ok      $2"
    else
        run sudo install -D -m 644 "$1" "$2"
        echo "  install $2"
    fi
}

if (( system )); then
    echo "== Sitzungseintrag (sudo)"
    tmp="$(mktemp)"
    sed "s|@SESSION@|$cfg/sway/scripts/session|" "$repo/session/sway.desktop.in" > "$tmp"
    if [[ $SD_DISTRO == opensuse ]]; then
        # Tumbleweed: kein dpkg-divert. Eigener Dateiname in /usr/share, weil
        # ReGreet nur /usr/share/wayland-sessions liest; der Eintrag des
        # sway-Pakets bleibt daneben stehen (Name dort: "Sway").
        dst=/usr/share/wayland-sessions/sway-desktop-repo.desktop
        sed -i 's|^Name=Sway$|Name=Sway (sway-desktop)|' "$tmp"
        sysinst "$tmp" "$dst"
    else
        # Genau EIN Eintrag "Sway" im Anmeldebildschirm: unser Eintrag in
        # /usr/local, der Debian-Eintrag wird per dpkg-divert beiseitegelegt
        # (übersteht Updates, rückgängig:
        # sudo dpkg-divert --rename --remove /usr/share/wayland-sessions/sway.desktop).
        dst=/usr/local/share/wayland-sessions/sway.desktop
        stock=/usr/share/wayland-sessions/sway.desktop
        sysinst "$tmp" "$dst"
        # Alter Name aus der ersten Version
        if [[ -e /usr/local/share/wayland-sessions/sway-desktop.desktop ]]; then
            run sudo rm -f /usr/local/share/wayland-sessions/sway-desktop.desktop
            echo "  entfernt sway-desktop.desktop (alter Eintrag)"
        fi
        if dpkg-divert --list "$stock" | grep -q .; then
            echo "  ok      $stock umgeleitet"
        else
            run sudo dpkg-divert --local --rename --divert "$stock.distrib" --add "$stock"
            echo "  umgeleitet $stock → $stock.distrib"
        fi
    fi
    rm -f "$tmp"
fi

# --- Anmeldebildschirm: greetd + Greeter -----------------------------------
# Debian: nwg-hello (Benutzer _greetd), Tumbleweed: ReGreet (Benutzer greeter)
if [[ $SD_DISTRO == opensuse ]]; then
    greeter=regreet; greeter_user=greeter; greeter_name=ReGreet
    pkg_hint="sudo zypper install greetd regreet"
else
    greeter=nwg-hello; greeter_user=_greetd; greeter_name=nwg-hello
    pkg_hint="sudo apt install greetd nwg-hello"
fi
greeter_ok=0
pkg_installed greetd && pkg_installed "$greeter" && greeter_ok=1

if (( use_greetd && ! greeter_ok )); then
    echo "Fehler: --greetd braucht die Pakete greetd und $greeter ($pkg_hint)." >&2
    exit 1
fi

if (( system && greeter_ok )); then
    echo "== Anmeldebildschirm greetd + $greeter_name (sudo)"
    # Stylesheet: Palette, immer dunkel (unabhängig vom eigenen Modus)
    gtmp="$(mktemp -d)"
    SD_THEME_OUT="$gtmp" "$repo/config/sway/scripts/theme-gen" dark >/dev/null

    if [[ $SD_DISTRO == opensuse ]]; then
        sysinst "$repo/system/greetd/config-opensuse.toml" /etc/greetd/config.toml
        sysinst "$repo/system/regreet/sway-config"         /etc/greetd/regreet-sway-config
        sysinst "$repo/system/regreet/regreet.toml"        /etc/greetd/regreet.toml
        sysinst "$gtmp/regreet.css"                        /etc/greetd/regreet.css
        # PAM mit gnome-keyring: Tumbleweeds /usr/lib/pam.d/greetd entsperrt
        # den Schlüsselbund nicht; /etc/pam.d/greetd hat Vorrang.
        sysinst "$repo/system/greetd/pam-opensuse"         /etc/pam.d/greetd
    else
        sysinst "$repo/system/greetd/config.toml"       /etc/greetd/config.toml
        sysinst "$repo/system/nwg-hello/sway-config"    /etc/nwg-hello/sway-config
        sysinst "$repo/system/nwg-hello/nwg-hello.json" /etc/nwg-hello/nwg-hello.json
        sysinst "$gtmp/nwg-hello.css"                   /etc/nwg-hello/nwg-hello.css
    fi
    rm -rf "$gtmp"

    # Hintergrundbild: der Anmeldebildschirm darf ~ nicht lesen → Kopie nach /usr/local
    wpline="$(grep -v '^[[:space:]]*\(#\|$\)' "$repo/config/sway/wallpaper" 2>/dev/null | head -n1 || true)"
    wp="${wpline%% *}"; wp="${wp/#\~/$HOME}"
    if [[ -n "$wp" && -r "$wp" ]]; then
        sysinst "$wp" /usr/local/share/backgrounds/sway-desktop/wallpaper.jpg
    fi

    # Debian-Paket: Cache gehört manchmal root – dann merkt sich nwg-hello
    # Benutzer und Sitzung nicht
    if [[ $SD_DISTRO != opensuse && "$(stat -c %U /var/cache/nwg-hello 2>/dev/null)" != _greetd ]]; then
        run sudo chown _greetd:_greetd /var/cache/nwg-hello
        echo "  chown   /var/cache/nwg-hello → _greetd"
    fi
    # Grafikzugriff für den Greeter-Benutzer (sicherheitshalber, wie upstream empfohlen)
    for g in video render; do
        if ! id -nG "$greeter_user" 2>/dev/null | tr ' ' '\n' | grep -qx "$g"; then
            run sudo usermod -aG "$g" "$greeter_user"
            echo "  gruppe  $greeter_user → $g"
        fi
    done
elif (( system )); then
    echo "== Anmeldebildschirm: greetd/$greeter nicht installiert – übersprungen"
fi

# --- Debian: apt-daily.timer auch bei kurzen Sitzungen laufen lassen (Update-Modul)
if (( system )) && [[ $SD_DISTRO == debian ]]; then
    echo "== apt-daily.timer: nach dem Booten, höchstens 1 h Verzögerung (sudo)"
    dropin=/etc/systemd/system/apt-daily.timer.d/override.conf
    if cmp -s "$repo/system/apt/apt-daily.timer.conf" "$dropin" 2>/dev/null; then
        echo "  ok      $dropin"
    else
        sysinst "$repo/system/apt/apt-daily.timer.conf" "$dropin"
        run sudo systemctl daemon-reload
        run sudo systemctl restart apt-daily.timer
    fi
fi

# --- Tumbleweed: Paketquellen regelmäßig aktualisieren (für das Update-Modul)
if (( system )) && [[ $SD_DISTRO == opensuse ]]; then
    echo "== zypper-refresh.timer (sudo)"
    sysinst "$repo/system/zypper/zypper-refresh.service" /etc/systemd/system/zypper-refresh.service
    sysinst "$repo/system/zypper/zypper-refresh.timer"   /etc/systemd/system/zypper-refresh.timer
    if systemctl is-enabled --quiet zypper-refresh.timer 2>/dev/null; then
        echo "  ok      zypper-refresh.timer aktiv"
    else
        run sudo systemctl daemon-reload
        run sudo systemctl enable --now zypper-refresh.timer
        echo "  aktiviert zypper-refresh.timer"
    fi
fi

if (( use_greetd )); then
    if [[ $SD_DISTRO == opensuse ]]; then
        echo "== Display-Manager → greetd (wirkt beim nächsten Neustart)"
        # greetd.service hat Alias=display-manager.service; --force ersetzt
        # den bisherigen Display-Manager (SDDM, GDM …) als display-manager.service.
        old_dm="$(readlink /etc/systemd/system/display-manager.service 2>/dev/null || true)"
        run sudo systemctl enable --force greetd.service
        run sudo systemctl set-default graphical.target
        echo "  vorher: ${old_dm:-keiner}"
        echo "  Zurück: sudo systemctl enable --force <sddm|gdm>.service"
    else
        echo "== Display-Manager: SDDM → greetd (wirkt beim nächsten Neustart)"
        if systemctl is-enabled --quiet sddm 2>/dev/null; then
            run sudo systemctl disable sddm
        fi
        run sudo systemctl enable greetd
        run sudo sh -c 'echo /usr/sbin/greetd > /etc/X11/default-display-manager'
        echo "  Zurück zu SDDM: sudo systemctl disable greetd && sudo systemctl enable sddm"
    fi
fi

echo
if (( use_greetd )); then
    echo "Fertig. Nach dem Neustart erscheint der Anmeldebildschirm $greeter_name."
else
    echo "Fertig. Beim nächsten Login die Sitzung 'Sway' wählen."
fi
(( system )) || echo "Systemteile (Sitzungseintrag, Anmeldebildschirm) mit './install.sh --system' (sudo)."
