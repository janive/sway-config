#!/usr/bin/env bash
# Installiert alle Pakete der Sway-Umgebung. Idempotent: mehrfaches
# Ausführen schadet nicht. Erkennt die Distribution an /etc/os-release.
#
# Debian 13 Trixie:
#   packages/apt-install.txt (+ hosts/<hostname>/apt-install.txt), danach
#   'apt-mark manual'. In der Rechnerliste erlaubt: "paket/trixie-backports",
#   "paket:i386" (schaltet i386 ein).
#
# openSUSE Tumbleweed:
#   packages/opensuse/zypper-install.txt (+ hosts/<hostname>/zypper-install.txt),
#   danach Flathub und packages/opensuse/flatpak-install.txt
#   (+ hosts/<hostname>/flatpak-install.txt).
#
#   ./install-packages.sh          # installieren (fragt apt/zypper wie gewohnt)
#   ./install-packages.sh -s       # nur Probelauf
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")"
# shellcheck source=config/sway/scripts/lib.sh
. config/sway/scripts/lib.sh
host="$(hostname -s)"
probe=0; [[ "${1:-}" == "-s" ]] && probe=1

readlists() { sed -e 's/#.*//' -e 's/[[:space:]]//g' "$@" | grep -v '^$' || true; }

# ===========================================================================
install_debian() {
    local lists=(packages/apt-install.txt)
    local host_list="hosts/$host/apt-install.txt"
    [[ -f "$host_list" ]] && lists+=("$host_list")

    local pkgs names
    mapfile -t pkgs < <(readlists "${lists[@]}")
    # apt-mark kennt kein "/release"
    mapfile -t names < <(printf '%s\n' "${pkgs[@]}" | sed 's|/.*||')

    local need_i386=0
    if printf '%s\n' "${names[@]}" | grep -q ':i386$' \
       && ! dpkg --print-foreign-architectures | grep -qx i386; then
        need_i386=1
    fi

    echo "Paketlisten: ${lists[*]}"

    if (( probe )); then
        if (( need_i386 )); then
            echo "Hinweis: i386 ist nicht aktiviert – würde 'dpkg --add-architecture i386' ausführen."
            echo "Ohne i386 kann apt die :i386-Pakete im Probelauf nicht auflösen."
        fi
        apt-get -s install "${pkgs[@]}"
        return 0
    fi

    if (( need_i386 )); then
        echo "Schalte 32-Bit-Architektur i386 ein (für ${host_list})."
        sudo dpkg --add-architecture i386
    fi

    sudo apt-get update
    sudo apt-get install "${pkgs[@]}"
    sudo apt-mark manual "${names[@]}" >/dev/null
    echo "Fertig: ${#pkgs[@]} Pakete installiert und als manuell markiert."
}

# ===========================================================================
install_opensuse() {
    local lists=(packages/opensuse/zypper-install.txt)
    local host_list="hosts/$host/zypper-install.txt"
    [[ -f "$host_list" ]] && lists+=("$host_list")
    local flists=(packages/opensuse/flatpak-install.txt)
    [[ -f "hosts/$host/flatpak-install.txt" ]] && flists+=("hosts/$host/flatpak-install.txt")

    local pkgs apps
    mapfile -t pkgs < <(readlists "${lists[@]}")
    mapfile -t apps < <(readlists "${flists[@]}")
    echo "Paketlisten: ${lists[*]}"
    echo "Flatpak-Listen: ${flists[*]}"

    # Steam liegt in non-oss – bei Tumbleweed normalerweise aktiv
    if printf '%s\n' "${pkgs[@]}" | grep -qx steam \
       && ! zypper --non-interactive lr -E 2>/dev/null | grep -qi 'non-oss'; then
        echo "Warnung: Repo 'non-oss' ist nicht aktiv – steam lässt sich so nicht installieren."
        echo "         Aktivieren mit: sudo zypper mr -e repo-non-oss"
    fi

    if (( probe )); then
        sudo zypper --non-interactive install --dry-run "${pkgs[@]}"
        echo
        echo "Flatpaks (Flathub): ${apps[*]}"
        return 0
    fi

    sudo zypper refresh
    sudo zypper install "${pkgs[@]}"

    if (( ${#apps[@]} )) && command -v flatpak >/dev/null; then
        sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
        sudo flatpak install --noninteractive flathub "${apps[@]}"
    fi
    echo "Fertig: ${#pkgs[@]} Pakete und ${#apps[@]} Flatpaks."
}

case "$SD_DISTRO" in
    debian)   install_debian ;;
    opensuse) install_opensuse ;;
    *) echo "Unbekannte Distribution (siehe /etc/os-release) – unterstützt: Debian, openSUSE Tumbleweed." >&2
       exit 1 ;;
esac
