# Play Store – Startpaket für grenzi.

Stand: 30.12.2026 · Version 1.2.0 (Build 3)

## 1. Was schon fertig ist

- **Paketname:** `de.grenzi.grenzblick` (nicht mehr ändern)
- **Release-Signatur:** eigener Upload-Schlüssel erstellt
  - Keystore: `android/app/upload-keystore.jks`
  - Zugangsdaten: `android/key.properties`
  - Beide Dateien sind per `.gitignore` vom Git ausgeschlossen.
  - **Wichtig:** Beide Dateien sicher backuppen (z. B. USB-Stick oder Passwortmanager). Ohne Schlüssel sind Updates nur über den Play-Support möglich.
- **App Bundle:** mit `flutter build appbundle --release` gebaut → `build/app/outputs/bundle/release/app-release.aab`
- **APK zum direkten Testen:** `build/app/outputs/flutter-apk/app-release.apk`
- **Datenschutz-URL:** `https://grenzi-w0rcd7.freebuff.site/datenschutz`
- **Webseite:** `https://grenzi-w0rcd7.freebuff.site`
- **Store-Grafiken:** App-Symbol, Feature-Bild und 5 Handy-Screenshots liegen fertig in `store/` (siehe Abschnitt 4).
- **Internet-Berechtigung:** nur `INTERNET` in `AndroidManifest.xml`

## 2. Store-Eintrag (Texte zum Kopieren)

**App-Name (max. 30 Zeichen):**
```
grenzi. – Tanken, Deals, Zoll
```

**Kurzbeschreibung (max. 80 Zeichen):**
```
Tankenpreise, Deals, Prospekte, Zoll & Stau – Schweiz und Deutschland.
```

**Vollständige Beschreibung:**
```
grenzi. ist dein Begleiter für den Alltag an der Grenze zwischen Schweiz und Deutschland.

TANKEN VERGLEICHEN
Sieh dir die aktuellen Preise für Benzin E5 und Diesel bei Tankstellen in der Schweiz und in Deutschland an. grenzi. rechnet die Preise in deine Wunschwährung um (CHF oder EUR) und aktualisiert die Schweizer Preise automatisch im Hintergrund. Du erkennst sofort, auf welcher Seite der Grenze du günstiger tankst.

TOP-DEALS & PROSPEKTE
Die besten Schweizer Deals der Woche live von aktionis.ch plus ausgewählte Aktionen aus dem deutschen Prospekt. Mit Preis, Rabatt und direktem Link. Dazu alle wichtigen Prospekte von Coop, Migros, Denner, Lidl, ALDI, Penny, EDEKA und vielen mehr – die Links öffnen automatisch die neueste Ausgabe.

ZOLL CHECKEN
Freimengen für Fleisch, Alkohol und Tabak verständlich erklärt. Mit dem Einkaufsrechner siehst du auf einen Blick, ob sich der Einkauf in Deutschland nach Steuern und Freigrenze lohnt. Dazu die Öffnungszeiten der Zollämter am Hochrhein.

STAU & GRENZÜBERGÄNGE
Aktuelle Verkehrsmeldungen für den Hochrhein – von Rheinfelden bis Kaiserstuhl. Mit allen Rheinbrücken und direkter Route in Google Maps.

FEIERTAGE & SILVESTER-ZEITEN
Die nächsten Feiertage in Aargau und Baden-Württemberg sowie typische Öffnungszeiten über Weihnachten, Silvester und Neujahr.

DEINE REGION
Postleitzahl eingeben oder Standort nutzen – grenzi. zeigt Tankstellen und Meldungen in deiner Nähe. Alles funktioniert ohne Konto und ohne Registrierung.

Preise ohne Gewähr. Schau vor dem Losfahren immer noch einmal auf die Anzeige oder den Prospekt.
```

**Kategorie:** Reisen & Lokales (Travel & Local)

**Kontakt-E-Mail:** kingbouchair@googlemail.com

**Datenschutz-URL:** https://grenzi-w0rcd7.freebuff.site/datenschutz

## 3. Play Console – Formulare

- **App-Zugriff:** Alle Inhalte sind ohne Login nutzbar. Keine Zugangsdaten nötig.
- **Werbung:** Nein (aktuell keine Werbung im Code).
- **Zielgruppe:** 18 Jahre und älter (keine spezielle Kinderfreigabe nötig).
- **Datensicherheit:**
  - Standort: In der Android-App wird kein Standort abgefragt (nur Postleitzahl). In der Web-App ist der Browser-Standort optional. Für das Play-Formular: „Kein Standort erhoben“.
  - Keine personenbezogenen Daten wie Name, E-Mail oder Telefonnummer werden von der App gespeichert.
  - Keine Finanzdaten, keine Nachrichten, keine Fotos.
  - Daten werden bei Drittanbietern nur für die Preisabfrage und Kartendienste übertragen: Tankerkönig, Supabase, aktionis.ch (über eigenen Proxy), MobiData BW, exchangerate-api.com, zippopotam.us.
  - Übertragung verschlüsselt (HTTPS): Ja.
  - Datenlöschung: App-Daten in den Android-Einstellungen löschen oder App deinstallieren.
- **Inhaltsfreigabe:** Fragebogen IARC ausfüllen (voraussichtlich „Alle Altersgruppen“ oder „Ab 12“).
- **Behörden/Kategorien:** Keine Nachrichten-App, keine Regierungs-App.
- **Länder:** Schweiz, Deutschland (zuerst), später Österreich.

## 4. Grafiken (fertig im store-Ordner)

Alle Dateien liegen als PNG direkt im Ordner `store/` und können so in die Play Console hochgeladen werden:

- **Feature-Grafik 1024×500:** `store/feature_graphic_1024x500.png` – dunkler Hintergrund, Logo, Maskottchen, Schriftzug „Tanken, Deals & Zoll. Eine App. Beide Seiten.“ und Funktions-Chips.
- **Telefon-Screenshots (5 Stück, je 1080×1920, Portrait 9:16):** aufgenommen aus der Live-Web-App mit PLZ 5080:
  1. `store/screenshot_01_angebote.png` – Top-Deals mit Live-Stand, Preis und Rabatt
  2. `store/screenshot_02_prospekte.png` – Prospekte aller Händler für Schweiz und Deutschland
  3. `store/screenshot_03_zoll.png` – Einkaufs-Check, Waren-Check, Zollämter, Feiertage & Silvester-Zeiten
  4. `store/screenshot_04_stau.png` – Stau, Grenzübergänge und Filter am Hochrhein
  5. `store/screenshot_05_tanken.png` – Tankenpreise CH/DE, Wechselkurs und günstigste Preise
- **Reihenfolge im Store:** Angebote → Prospekte → Zoll → Stau → Tanken (so benennen die Dateinummern).
- **App-Symbol 512×512:** `store/icon_512x512.png` – aus `assets/grenzi_app_icon.png` (1024×1024) hochwertig auf 512×512 px verkleinert, ohne Beschnitt.
- **Tablet-Screenshots:** optional, können später mit demselben Browser-Ablauf ergänzt werden.

Hinweis: Die Screenshots zeigen den Stand vom 30.12.2026. Bei einer späteren Veröffentlichung können sie mit der aktuellen Web-App neu aufgenommen werden.

## 5. Ablauf im Play Console

1. Konto auf https://play.google.com/console anlegen (einmalig 25 USD) und Identität verifizieren.
2. „App erstellen“ → Name `grenzi.`, Sprache Deutsch, App, kostenlos.
3. Store-Eintrag mit den Texten oben ausfüllen, Datenschutz-URL eintragen, Grafiken hochladen.
4. „App-Inhalte“ ausfüllen: Datensicherheit, Inhaltsfreigabe, Zielgruppe, Werbung.
5. Release → Test → **Interner Test**: `app-release.aab` hochladen, sich selbst als Tester hinzufügen und auf dem Handy installieren.
6. Wenn der Test läuft: Produktion → Länder Schweiz und Deutschland auswählen → „Zur Prüfung senden“.
7. Nach jeder neuen Version `version:` in `pubspec.yaml` erhöhen (z. B. `1.2.0+3` → `1.2.1+4`) und neu bauen.

## 6. Apple App Store (später)

- Geht nur auf einem Mac mit Xcode.
- Apple Developer Program kostet 99 USD pro Jahr.
- `flutter create --platforms=ios .` auf dem Mac ausführen, Signierung in Xcode einrichten.
- In App Store Connect: Datenschutz-Erklärung („App-Datenschutz“), Altersfreigabe, Screenshots (6,7", 6,5", 5,5"), Beschreibung wie oben.
- Datenschutz-URL ist dieselbe.
- Mindestens ein Test auf einem echten iPhone und TestFlight einplanen.
