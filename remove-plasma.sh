#!/usr/bin/env bash
# Plasma entfernen – VORBEREITET, standardmäßig nur Probelauf.
#
#   ./remove-plasma.sh            Probelauf: zeigt, was entfernt würde (apt -s),
#                                 und warnt, falls etwas Wichtiges dabei ist.
#   ./remove-plasma.sh --list     nur die direkt zu entfernenden Pakete auflisten
#   ./remove-plasma.sh --mark     markiert alles Behaltenswerte als "manuell"
#                                 (sudo, harmlos, jederzeit wiederholbar)
#   ./remove-plasma.sh --wirklich entfernt Plasma tatsächlich (sudo, fragt apt)
#
# Ablauf beim echten Entfernen: erst --mark, dann Probelauf lesen,
# dann --wirklich. Vorher in der Sway-Sitzung alles getestet haben!
# Ausführlich: README.org, Abschnitt "Plasma entfernen".
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

# Nur Debian: unter openSUSE Tumbleweed wird ohne Plasma installiert
# (README.org, Abschnitt "openSUSE Tumbleweed").
# shellcheck source=config/sway/scripts/lib.sh
. config/sway/scripts/lib.sh
if [[ $SD_DISTRO != debian ]]; then
    echo "remove-plasma.sh ist nur für Debian. Unter $SD_DISTRO: ohne Desktop installieren," >&2
    echo "dann ./install-packages.sh – siehe README.org." >&2
    exit 1
fi
export LANG=C LC_ALL=C

readlist() { sed -e 's/#.*//' -e 's/[[:space:]]//g' "$1" | grep -v '^$' || true; }

# Behalten: Sway-Pakete, keep-Liste und rechnerspezifische Pakete
# (hosts/<rechner>/apt-install.txt, z. B. Steam und Grafik auf dem Gaming-PC)
host_list="hosts/$(hostname -s)/apt-install.txt"
mapfile -t keep < <(
    readlist packages/apt-install.txt
    readlist packages/keep-after-plasma.txt
    if [[ -f $host_list ]]; then readlist "$host_list"; fi
)

# Muster (plasma-*, kde-*) gegen INSTALLIERTE Pakete auflösen
installed="$(dpkg-query -W -f='${db:Status-Abbrev} ${binary:Package}\n' | awk '$1=="ii"{sub(/:.*/,"",$2); print $2}')"
mapfile -t remove < <(
    readlist packages/plasma-remove.txt | while read -r pat; do
        # Glob → Regex
        re="^$(printf '%s' "$pat" | sed -e 's/[.+]/\\&/g' -e 's/\*/.*/g')\$"
        grep -E "$re" <<<"$installed" || true
    done | sort -u
)

# Nichts entfernen, was ausdrücklich behalten werden soll
mapfile -t remove < <(comm -23 <(printf '%s\n' "${remove[@]}" | sort -u) <(printf '%s\n' "${keep[@]}" | sort -u))

if [[ ${#remove[@]} -eq 0 ]]; then
    echo "Keine Plasma-Pakete mehr installiert."
    exit 0
fi

case "${1:-}" in
    --mark)
        mapfile -t keep_inst < <(comm -12 <(printf '%s\n' "${keep[@]}" | sort -u) <(sort -u <<<"$installed"))
        sudo apt-mark manual "${keep_inst[@]}"
        echo "${#keep_inst[@]} Pakete als manuell markiert."
        exit 0 ;;
    --wirklich)
        echo "Entferne ${#remove[@]} Pakete (plus autoremove). apt fragt gleich nach."
        sudo apt-get purge --autoremove "${remove[@]}"
        echo
        echo "Fertig. Prüfen: Sway-Sitzung starten, README.org → 'Nach dem Entfernen'."
        exit 0 ;;
    --list)
        printf '%s\n' "${remove[@]}"
        exit 0 ;;
    ""|-s|--probe)
        ;;
    *)
        echo "Aufruf: $0 [--mark | --wirklich]" >&2; exit 2 ;;
esac

# --- Probelauf --------------------------------------------------------------
echo "== Probelauf: apt-get -s purge --autoremove (${#remove[@]} Pakete direkt)"
sim="$(apt-get -s purge --autoremove "${remove[@]}")"
mapfile -t gone < <(awk '/^Purg |^Remv /{print $2}' <<<"$sim" | sed 's/:.*//' | sort -u)
echo "Würde insgesamt ${#gone[@]} Pakete entfernen."
echo

# Wichtiges dabei? (Behalten-Liste ∩ würde entfernt)
mapfile -t danger < <(comm -12 <(printf '%s\n' "${gone[@]}") <(printf '%s\n' "${keep[@]}" | sort -u))
if [[ ${#danger[@]} -gt 0 ]]; then
    echo "!! ACHTUNG – diese Pakete aus den Behalten-Listen würden mit entfernt:"
    printf '   %s\n' "${danger[@]}"
    echo "!! Vorher './remove-plasma.sh --mark' ausführen und erneut prüfen."
    echo "!! Bleiben sie trotzdem in der Liste, hängen sie hart an Plasma –"
    echo "!! dann Ursache suchen mit: apt-cache rdepends --installed <paket>"
    echo
else
    echo "OK: Nichts aus packages/apt-install.txt oder keep-after-plasma.txt betroffen."
    echo
fi

# Ungeplante Kandidaten zeigen (weder in plasma-remove.txt noch offensichtlich KDE)
echo "== Zusätzlich per autoremove entfernt (bitte durchsehen):"
comm -23 <(printf '%s\n' "${gone[@]}") <(printf '%s\n' "${remove[@]}") \
    | grep -Ev '^(lib|kf6-|kf5-|qml6?-module|qt6?-|gir1\.2-|kio|kde|plasma|breeze|k)' \
    | column -c "${COLUMNS:-100}" || true
echo
echo "(Bibliotheken, KF/Qt-Module und k*-Pakete ausgeblendet – vollständig:"
echo " apt-get -s purge --autoremove \$(./remove-plasma.sh --list))"
exit 0
