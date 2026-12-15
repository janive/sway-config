# Sway – Tastenkürzel                        q schließt · / sucht

Mod-Taste ist `Super`. Richtungen: `h j k l` oder Pfeiltasten.

## Programme

`Super+Enter`              Terminal (foot)
`Super+Shift+Enter`        Editor (Emacs, sonst $EDITOR im Terminal)
`Super+D`                  Programmstarter (fuzzel)
`Super+E`                  Dateimanager (Thunar)
`Super+?`                  diese Übersicht

## Menüs

`Super+V`                  Zwischenablage-Verlauf
`Super+Shift+V`            Eintrag aus dem Verlauf löschen
`Super+,`                  Emoji-Picker
`Super+Shift+S`            SSH-Menü (Hosts aus ~/.ssh/config)
`Super+Shift+F`            Dateisuche im Home
`Super+Shift+W`            Fenster-Menü (alle offenen Fenster)
`Super+P`                  Monitorprofil, wdisplays, Anordnung speichern
`Super+T`                  Hell / Dunkel / Nachtlicht
`Super+Shift+T`            Hell/Dunkel direkt umschalten
`Super+Shift+E`            Power-Menü (Abmelden, Neustart …)
`Super+Escape`             Bildschirm sperren

## Benachrichtigungen

`Super+N`                  schließen
`Super+Shift+N`            alle schließen
`Super+Strg+N`             letzte wieder zeigen
`Super+Alt+N`              Historie (Auswahl springt zur App)

## Fenster

`Super+Shift+Q`            Fenster schließen
`Super+h/j/k/l`            Fokus bewegen (auch Pfeiltasten)
`Super+Shift+h/j/k/l`      Fenster verschieben (auch Pfeiltasten)
`Super+Strg+Shift+←/→`     Arbeitsbereich auf anderen Monitor
`Super+linke Maustaste`    Fenster ziehen
`Super+rechte Maustaste`   Fenstergröße ändern
`Super+R`                  Modus „Größe“: Richtungen, Enter/Esc beendet
`Super+Shift+C`            Sway-Config neu laden

## Arbeitsbereiche  (1:web · 2:emacs · 9:chat · 10:music, Rest frei)

(Emacs-Kürzel nur mit dem Emacs-Modul, siehe local.conf)

`Super+I`                  Firefox (springen oder starten) → 1:web
`Super+O`                  Emacs (springen oder starten) → 2:emacs
`Super+C`                  Chat: Element/Discord/Signal → 9:chat

`Super+1 … 0`              Arbeitsbereich 1–10 (nochmal: zurück zum vorigen)
`Super+Shift+1 … 0`        Fenster auf Arbeitsbereich 1–10
`Super+Tab`                zurück zum vorigen Arbeitsbereich
`Super+Bild↑/Bild↓`        voriger / nächster Arbeitsbereich (dieser Monitor)
`Super+Shift+Bild↑/Bild↓`  Fenster dorthin mitnehmen (legt ggf. neuen an)

## Marken  (Fenster per Buchstabe merken)

`Super+Shift+M`, `a–z`     aktuelles Fenster markieren
`Super+Shift+M`, `⌫`       Marken des Fensters löschen
`Super+M`, `a–z`           zum markierten Fenster springen
                           Waybar zeigt die Marke vor dem Fenstertitel

## Layout

`Super+B`                  nächstes Fenster horizontal teilen
`Super+Shift+B`            nächstes Fenster vertikal teilen
`Super+S`                  gestapelt
`Super+W`                  Tabs
`Super+X`                  Teilung umschalten
`Super+F`                  Vollbild
`Super+Shift+Leertaste`    Floating an/aus
`Super+Leertaste`          Fokus Floating ↔ gekachelt
`Super+A`                  Fokus auf Elterncontainer

## Scratchpad

`Super+Shift+Minus`        Fenster ins Scratchpad
`Super+Minus`              Scratchpad zeigen (wiederholt: durchschalten)
`Super+^`                  Dropdown-Terminal
`Super+Strg+P`             KeePassXC
`Super+Strg+A`             Lautstärkeregler (pavucontrol)
`Super+Strg+O`             Org-Capture (Emacs-Frame, schließt sich selbst)
                           jeweils: zeigen / verstecken / starten

## Screenshots  (~/Bilder/Bildschirmfotos + Zwischenablage)

`Druck`                    Bereich
`Shift+Druck`              ganzer Monitor
`Super+Druck`              aktives Fenster
`Strg+…`                   wie oben, danach in swappy bearbeiten

## Sondertasten  (auch im Sperrbildschirm)

Lautstärke, Mikro, Helligkeit   mit OSD (swayosd)
Medientasten                    Play/Pause, Weiter, Zurück (playerctl)
