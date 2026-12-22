# Handy, Web und Veröffentlichung

## Entschieden

- Mobile first im Browser, zunächst als Versuch

## Machbarkeit

Geprüft mit Godot 4.8 und einer Testszene (Joystick, Angriffsknopf) in Chromium
mit Handy-Emulation:

- Web-Export ohne Threads startet, braucht also keine besonderen Server-Header
  und läuft auf einfachem statischem Hosting
- Zwei Finger gleichzeitig (laufen und angreifen) funktionieren
- Der Download der leeren Engine ist komprimiert knapp 10 MB groß
  (unkomprimiert 32 MB)

Noch nicht geprüft: echte Handys, vor allem Safari auf dem iPhone, und die
Bildrate dort. Das ist das größte Risiko und kommt in Meilenstein 1 zuerst.

## Vorschlag: Steuerung

- Querformat
- Linker Daumen: Joystick, der dort erscheint, wo man aufsetzt
- Rechter Daumen: Angriff, Ausweichen, höchstens zwei Fähigkeiten
- **Zielhilfe**: Angriffe gehen auf den nächsten Gegner grob in Laufrichtung,
  sonst in Blickrichtung
- Tastatur und Gamepad laufen über dieselben Eingabeaktionen mit

Folgen für das Spiel: gut lesbare Figuren, deutliche Ankündigung von Angriffen,
kurze Dungeons und Speichern nach jedem Raum, weil der Browser die Seite
jederzeit beenden kann.

## Vorschlag: Veröffentlichung

Ein CI-Job exportiert bei jedem Push auf `main` und veröffentlicht die Dateien.

| Weg | Für uns |
|---|---|
| GitHub Pages | Code liegt schon hier. Private Repos brauchen einen Bezahltarif, öffentliche nicht. |
| GitLab Pages | Auch für private Projekte kostenlos, Zugriff einschränkbar. Der Code müsste umziehen oder gespiegelt werden. |
| itch.io | Für Spiele gemacht, Code bleibt privat. Gut für spätere Veröffentlichungen. |

## Offen

- GitHub Pages, GitLab Pages oder itch.io?
- Welche Handys müssen mindestens flüssig laufen?
