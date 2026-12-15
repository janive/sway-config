# shellcheck shell=bash
# Gemeinsame Einstellungen für alle Menü-Skripte.
# Wird per 'source' eingebunden, nicht direkt ausgeführt.

# ---------------------------------------------------------------------------
# DMENU: der EINE Ort für den Menübefehl.
# Liest Einträge zeilenweise von stdin, gibt die Auswahl auf stdout aus.
# Erstes Argument (optional) ist die Eingabeaufforderung.
#
# Später auf rofi wechseln:  DMENU_CMD=(rofi -dmenu -i -p)
# ---------------------------------------------------------------------------
DMENU_CMD=(fuzzel --dmenu --prompt)

dmenu() {
    local prompt="${1:-› }"
    shift || true
    "${DMENU_CMD[@]}" "$prompt" "$@"
}

# DMENU_MONO: wie DMENU, aber in Festbreitenschrift – für Listen mit Spalten
# (z. B. SSH-Hosts), damit sie sauber untereinander stehen.
#
# Später auf rofi wechseln:  DMENU_MONO_CMD=(rofi -dmenu -i -theme-str 'configuration { font: "JetBrains Mono 11"; }' -p)
DMENU_MONO_CMD=(fuzzel --dmenu --font "JetBrains Mono:size=11" --width 60 --prompt)

dmenu_mono() {
    local prompt="${1:-› }"
    shift || true
    "${DMENU_MONO_CMD[@]}" "$prompt" "$@"
}

# DINPUT: freie Texteingabe ohne Liste (z. B. für Namen).
# Gibt den eingegebenen Text auf stdout aus.
#
# Später auf rofi wechseln:  DINPUT_CMD=(rofi -dmenu -p)
DINPUT_CMD=(fuzzel --dmenu --prompt-only)

dinput() {
    "${DINPUT_CMD[@]}" "${1:-› }" </dev/null
}

# Zustandsverzeichnis (Hell/Dunkel-Modus, erzeugte Theme-Dateien)
SD_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/sway-desktop"
SD_SCRIPTS="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
export SD_STATE SD_SCRIPTS

notify() {
    if command -v notify-send >/dev/null; then notify-send -a sway "$@" || true; fi
}

# ---------------------------------------------------------------------------
# Distribution: "debian" oder "opensuse" (Tumbleweed). Alles, was sich
# zwischen beiden unterscheidet (Paketverwaltung, Updates), fragt hier nach.
# ---------------------------------------------------------------------------
sd_distro() {
    local id="" like=""
    if [[ -r /etc/os-release ]]; then
        id="$(. /etc/os-release && echo "${ID:-}")"
        like="$(. /etc/os-release && echo "${ID_LIKE:-}")"
    fi
    case " $id $like " in
        *" debian "*|*" ubuntu "*)            echo debian ;;
        *" opensuse"*|*" suse "*|*" sles "*)  echo opensuse ;;
        *)                                    echo unknown ;;
    esac
}
SD_DISTRO="${SD_DISTRO:-$(sd_distro)}"
export SD_DISTRO

# pkg_installed <paket>: ist das Paket installiert?
pkg_installed() {
    case "$SD_DISTRO" in
        debian)   dpkg-query -W -f='${db:Status-Abbrev}' "$1" 2>/dev/null | grep -q '^ii' ;;
        opensuse) rpm -q --quiet "$1" 2>/dev/null ;;
        *)        return 1 ;;
    esac
}

# ---------------------------------------------------------------------------
# mako: Historie als Zeilen "Desktop-Eintrag<Tab>App-Name<Tab>Text", neueste
# zuerst. Text ist einzeilig "App · Titel – Inhalt" (ohne Markup), gekürzt auf
# ${1:-120} Zeichen. makoctl history zeigt den Inhalt nicht, daher D-Bus.
# Leer, wenn mako nicht läuft.
# ---------------------------------------------------------------------------
mako_history() {
    busctl --user --json=short call org.freedesktop.Notifications \
        /fr/emersion/Mako fr.emersion.Mako ListHistory 2>/dev/null \
    | jq -r --argjson max "${1:-120}" '
        def clean: gsub("<[^>]*>"; "") | gsub("[⁨⁩*]"; "")
                   | gsub("\\s+"; " ") | ltrimstr(" ") | rtrimstr(" ");
        .data[0][]
        | (."app-name".data | clean) as $app
        | (.summary.data | clean) as $sum
        | (.body.data | clean) as $body
        | ([$app, $sum] | map(select(. != "")) | join(" · ")) as $kopf
        | (if $body == "" then $kopf else "\($kopf) – \($body)" end) as $t
        | [ ."desktop-entry".data, $app,
            (if ($t | length) > $max then $t[0:$max - 1] + "…" else $t end) ]
        | join("\t")' 2>/dev/null
}

# mako: ist "Nicht stören" an?
mako_dnd() { makoctl mode 2>/dev/null | grep -qx do-not-disturb; }
