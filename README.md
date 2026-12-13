# Sway-Konfiguration

Meine Desktop-Konfiguration für **Sway** (Wayland) unter **Debian 13 (Trixie)**,
mit Teilen für openSUSE Tumbleweed.

Enthalten sind:
- Sway-Config (aufgeteilt in `config.d/`) und Hilfsskripte
- Waybar (mit Wetter, Ort nur in der privaten `local.conf`), foot, fuzzel, mako, swaylock, btop und ncdu
- Hell/Dunkel-Umschaltung mit erzeugten Farbvorlagen; btop und ncdu starten
  über `btop-launch` bzw. `ncdu-launch` passend zum Modus
- kanshi-Monitorprofile
- Paketlisten, Installationsskripte und die Anmeldung mit greetd/ReGreet

Die ausführliche Dokumentation (Aufbau, Installation, Tastenkürzel) steht in
[`README.org`](README.org).

Rechnerspezifisches (`hosts/<hostname>/`) ist nicht enthalten, nur die
Vorlage `hosts/default/`.

## Hinweis

**Persönliche Konfiguration – keine Beiträge, Issues oder Pull Requests.
Nutzung auf eigene Gefahr.**

Lizenz: 0BSD (siehe [`LICENSE`](LICENSE)).
