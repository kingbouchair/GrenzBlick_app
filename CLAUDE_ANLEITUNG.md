# Grenzi Asset-Paket – Anleitung für Claude / Projekt-Einbau

## 1. ZIP entpacken
Entpacke den Inhalt dieses ZIP-Archivs direkt in den **Hauptordner (Root)** deines Flutter-Projekts (also genau dort, wo `pubspec.yaml` liegt). Vorhandene Dateien in `assets/` oder `lib/` werden nicht gelöscht – die neuen Dateien werden ergänzt:

- `assets/grenzi_app_icon.png` (App-Icon / Favicon, 1024×1024, vollflächig)
- `assets/grenzi_welcome.png` (Start-/Onboarding-Screen, transparentes PNG)
- `assets/grenzi_welcome_blink.png` (Blink-Frame für Start-Screen, transparentes PNG)
- `assets/grenzi_tipp.png` (Tipp-Banner, transparentes PNG)
- `assets/grenzi_tipp_wink.png` (Zwinker-Frame für Tipp-Banner, transparentes PNG)
- `assets/grenzi_angebote.png` (Tab: Angebote, transparentes PNG)
- `assets/grenzi_tanken.png` (Tab: Tanken, transparentes PNG)
- `assets/grenzi_zoll.png` (Tab: Zoll & Info, transparentes PNG)
- `assets/grenzi_verkehr.png` (Tab: Verkehr, transparentes PNG)
- `assets/grenzi_idle.png` (Lade- / Leerzustand, transparentes PNG)
- `assets/grenzi_logo_wordmark.png` (Wortmarke-Logo, transparentes PNG)
- `lib/widgets/grenzi_animated_mascot.dart` (fertiges Animations-Widget für Blink-/Zwinker-Wechsel + Atembewegung)

## 2. `pubspec.yaml` prüfen
Stelle sicher, dass `assets/` direkt unter `flutter:` mit korrekter YAML-Einrückung (je 2 Leerzeichen) eingetragen ist:

```yaml
flutter:
  assets:
    - assets/
```

Hinweis: `assets/` bindet nur Dateien direkt im Ordner `assets/` ein (keine Unterordner).

## 3. Fertiger Prompt zum Kopieren für Claude / Claude Code

```text
Ich habe alle neuen Grenzi-PNGs (grenzi_app_icon.png, grenzi_welcome.png, grenzi_welcome_blink.png, grenzi_tipp.png, grenzi_tipp_wink.png, grenzi_angebote.png, grenzi_tanken.png, grenzi_zoll.png, grenzi_verkehr.png, grenzi_idle.png, grenzi_logo_wordmark.png) in den Ordner assets/ gelegt und lib/widgets/grenzi_animated_mascot.dart angelegt.

Bitte binde sie nur in die UI ein (Datenlogik, Supabase und sync_swiss_prices.py NICHT anfassen!):
1. Prüfe in pubspec.yaml, dass `assets/` korrekt unter `flutter: -> assets:` eingebunden ist.
2. Tipp-Banner (z. B. grenzi_tip_carousel.dart): Nutze GrenziAnimatedMascot mit passender Pose pro Tab/Slide (z. B. grenzi_tipp.png + grenzi_tipp_wink.png mit altDuration: Duration(milliseconds: 380) für ein freundliches Zwinkern, sowie grenzi_angebote.png, grenzi_tanken.png, grenzi_zoll.png, grenzi_verkehr.png). Die PNGs sind bereits transparent freigestellt – die Ohren dürfen oben leicht über die Karte hinausragen.
3. Start-/Onboarding-Screen: Nutze GrenziAnimatedMascot mit baseAsset: 'assets/grenzi_welcome.png' und altFrameAsset: 'assets/grenzi_welcome_blink.png'.
4. Lade- und Leerzustände: Nutze assets/grenzi_idle.png.
5. Web-/App-Icon: Binde assets/grenzi_app_icon.png als Favicon / Launcher-Icon ein (und optional assets/grenzi_logo_wordmark.png im Header/Branding, falls passend).
6. Führe danach `flutter pub get` und `flutter analyze` aus und starte den Webserver sauber neu.
```
