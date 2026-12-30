import os
import sys
import time
import requests
from datetime import datetime, timezone

SUPABASE_URL = os.environ.get('SUPABASE_URL', 'https://ymddwehqifawycwlmtza.supabase.co').rstrip('/')
SUPABASE_KEY = os.environ.get('SUPABASE_KEY', '')

TCS_BBOX_URL = 'https://europe-west6-tcs-digitalbackend.cloudfunctions.net/benzinGetStationByBbox'
TCS_STATION_URL = 'https://europe-west6-tcs-digitalbackend.cloudfunctions.net/benzinGetStationById'

# Bounding box covering Laufenburg (CH), Kaisten, Sisseln, Sulz
PILOT_BBOX = [7.95, 47.52, 8.15, 47.60]

headers_supabase = {
    "apikey": SUPABASE_KEY,
    "Authorization": f"Bearer {SUPABASE_KEY}",
    "Content-Type": "application/json",
    "Prefer": "resolution=merge-duplicates"
}

# Zu überwachende Tankstellen im Pilotgebiet Hochrhein.
# tcs_id = feste TCS-Stations-ID (primärer Treffer, stabil auch bei Umbenennung).
# lat/lng = Koordinaten für den Fallback-Treffer über die Nähe, falls TCS die ID ändert.
# Hinweis: Coop Pronto Laufenburg, AVIA Laufenburg und Tamoil Kaisten liefert der
# TCS-Feed derzeit nicht. Sie bleiben deshalb auf ihrem letzten Stand (App zeigt "veraltet").
TARGET_STATIONS = [
    {"id": "ch_oil_laufenburg", "brand": "OIL! tank & go", "tcs_id": "dORXOcwbwe4OjrClgDRb", "lat": 47.55935, "lng": 8.05773, "street": "Baslerstrasse 17", "place": "5080 Laufenburg (CH)"},
    {"id": "ch_agrola_kaisten", "brand": "Agrola", "tcs_id": "ITrYRYRk7l2MLXJKPoGD", "lat": 47.53918, "lng": 8.04525, "street": "Dorfstrasse 15", "place": "5082 Kaisten (CH)"},
    {"id": "ch_socar_laufenburg", "brand": "SOCAR", "tcs_id": "ajughquYcI7phYBMlnMU", "lat": 47.55992, "lng": 8.05966, "street": "Baslerstrasse 11", "place": "5080 Laufenburg (CH)"},
    {"id": "ch_coop_laufenburg", "brand": "Coop Pronto", "tcs_id": None, "keywords": ["coop", "laufenburg"], "lat": 47.55877, "lng": 8.06211, "street": "Laufenburgerstrasse 1", "place": "5080 Laufenburg (CH)"},
    {"id": "ch_schraner_sulz", "brand": "Tankstelle Schraner", "tcs_id": "3r1hHma8OMVayO7vPwRH", "lat": 47.54374, "lng": 8.09641, "street": "Hauptstrasse 32", "place": "5085 Sulz (CH)"},
    {"id": "ch_bp_sisseln", "brand": "BP", "tcs_id": "sja1MNwOKEFqYiqrKmxF", "lat": 47.55318, "lng": 7.99112, "street": "Hauptstrasse 37", "place": "4334 Sisseln (CH)"},
    {"id": "ch_tamoil_kaisten", "brand": "Tamoil", "tcs_id": None, "keywords": ["tamoil", "kaisten"], "lat": 47.55103, "lng": 8.05177, "street": "Kaisterfeld 2", "place": "5082 Kaisten (CH)"},
    {"id": "ch_avia_laufenburg", "brand": "AVIA", "tcs_id": None, "keywords": ["avia", "laufenburg"], "lat": 47.55877, "lng": 8.06211, "street": "Laufenburgerstrasse 30", "place": "5080 Laufenburg (CH)"},
]


def post_json(url, payload, retries=3):
    last_error = None
    for attempt in range(retries):
        try:
            res = requests.post(url, json=payload, timeout=20)
            res.raise_for_status()
            return res
        except Exception as e:
            last_error = e
            if attempt < retries - 1:
                time.sleep(2 * (attempt + 1))
    raise last_error


def fetch_tcs_station_ids():
    """Fetch all non-cluster station IDs in the pilot bounding box from TCS."""
    payload = {
        "zoom": 15,
        "pixelRatio": 1,
        "bbox": PILOT_BBOX,
        "filters": {"fuel": "SP95", "brands": []}
    }
    res = post_json(TCS_BBOX_URL, payload)
    items = res.json()
    return [item["id"] for item in items if not item.get("cluster") and item.get("id")]


def fetch_tcs_station_details(station_id):
    """Fetch full fuel prices and metadata for a single TCS station."""
    res = post_json(TCS_STATION_URL, {"id": station_id})
    return res.json()


def extract_price(fuel_collection, fuel_key):
    """Extract displayPrice for a fuel type if present and not deleted."""
    entry = fuel_collection.get(fuel_key)
    if not entry or entry.get("isDeleted"):
        return None
    price = entry.get("displayPrice")
    return round(float(price), 2) if price is not None else None


def station_coords(detail):
    loc = detail.get("location") or {}
    lat = detail.get("lat", loc.get("lat"))
    lng = detail.get("lng", loc.get("lng"))
    try:
        return float(lat), float(lng)
    except (TypeError, ValueError):
        return None


def distance_km(a, b):
    import math
    lat1, lng1 = a
    lat2, lng2 = b
    dlat = math.radians(lat2 - lat1)
    dlng = math.radians(lng2 - lng1)
    h = math.sin(dlat / 2) ** 2 + math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) * math.sin(dlng / 2) ** 2
    return 6371.0 * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h))


def match_station(st, tcs_details):
    """Match a target station to a TCS station: id first, then keyword fallback."""
    if st.get("tcs_id"):
        for d in tcs_details:
            if str(d.get("id", "")) == st["tcs_id"]:
                return d
    keywords = st.get("keywords")
    if keywords:
        for d in tcs_details:
            haystack = f"{d.get('brand', '')} {d.get('displayName', '')} {d.get('formattedAddress', '')}".lower()
            if all(kw in haystack for kw in keywords):
                return d
    # Fallback: nächste TCS-Station innerhalb von 400 m mit gleichem Marken-Stichwort
    target_coords = (st["lat"], st["lng"])
    best = None
    best_dist = 0.4
    for d in tcs_details:
        coords = station_coords(d)
        if not coords:
            continue
        dist = distance_km(target_coords, coords)
        if dist <= best_dist:
            text = f"{d.get('brand', '')} {d.get('displayName', '')}".lower()
            first_word = st["brand"].split()[0].lower().replace("!", "")
            if first_word in text or (st.get("keywords") and all(kw in text for kw in st["keywords"])):
                best = d
                best_dist = dist
    return best


def sync_live():
    if not SUPABASE_KEY:
        print("❌ SUPABASE_KEY is not set.", file=sys.stderr)
        sys.exit(1)

    now_iso = datetime.now(timezone.utc).isoformat()

    print("Hole Stationen von TCS (benzinGetStationByBbox)...")
    station_ids = fetch_tcs_station_ids()
    print(f"Gefundene TCS-Stationen im Pilotgebiet: {len(station_ids)}")

    tcs_details = []
    for sid in station_ids:
        try:
            detail = fetch_tcs_station_details(sid)
            detail["id"] = detail.get("id") or sid
            tcs_details.append(detail)
        except Exception as e:
            print(f"⚠ Fehler beim Abruf von Station {sid}: {e}")

    if not tcs_details:
        print("❌ Keine Stationsdetails von TCS erhalten.", file=sys.stderr)
        sys.exit(1)

    url = f"{SUPABASE_URL}/rest/v1/swiss_stations?on_conflict=id"
    updated_count = 0
    missing = []

    for st in TARGET_STATIONS:
        matched = match_station(st, tcs_details)

        if not matched:
            missing.append(st["brand"])
            print(f"⚠ Keine Live-Daten bei TCS gefunden für: {st['brand']} ({st['place']})")
            continue

        fuels = matched.get("fuelCollection", {})
        e5_val = extract_price(fuels, "SP95")
        diesel_val = extract_price(fuels, "DIESEL")

        if e5_val is None and diesel_val is None:
            missing.append(st["brand"])
            print(f"⚠ Keine gültigen Preise bei TCS für: {st['brand']}")
            continue

        payload = {
            "id": st["id"],
            "brand": st["brand"],
            "street": st["street"],
            "place": st["place"],
            "is_open": True,
            "has_shop": st["brand"] in ["Coop Pronto", "SOCAR", "BP", "AVIA"],
            "updated_at": now_iso,
            # Immer beide Werte schreiben: fehlt ein Preis bei TCS, wird er auf null
            # gesetzt, damit kein alter Preis als frisch angezeigt wird.
            "e5_chf": e5_val,
            "diesel_chf": diesel_val,
        }

        res = requests.post(url, json=payload, headers=headers_supabase, timeout=20)
        if res.status_code in [200, 201]:
            updated_count += 1
            print(f"✓ {st['brand']} ({st['place']}): Bleifrei 95 = {e5_val} CHF | Diesel = {diesel_val} CHF")
        else:
            print(f"❌ Supabase-Fehler bei {st['brand']}: Status {res.status_code} - {res.text}", file=sys.stderr)

    print(f"Fertig: {updated_count}/{len(TARGET_STATIONS)} Tankstellen aktualisiert.")
    if missing:
        print(f"Ohne Live-Daten bei TCS: {', '.join(missing)}")
    if updated_count == 0:
        sys.exit(1)


if __name__ == "__main__":
    sync_live()
