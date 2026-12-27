import os
import sys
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

# Zu überwachende Tankstellen im Pilotgebiet Hochrhein
TARGET_STATIONS = [
    {"id": "ch_oil_laufenburg", "brand": "OIL! tank & go", "keywords": ["oil", "baslerstr"], "street": "Baslerstrasse 17", "place": "5080 Laufenburg (CH)"},
    {"id": "ch_agrola_kaisten", "brand": "Agrola", "keywords": ["agrola", "kaisten"], "street": "Dorfstrasse 15", "place": "5082 Kaisten (CH)"},
    {"id": "ch_socar_laufenburg", "brand": "SOCAR", "keywords": ["socar", "laufenburg"], "street": "Baslerstrasse 11", "place": "5080 Laufenburg (CH)"},
    {"id": "ch_coop_laufenburg", "brand": "Coop Pronto", "keywords": ["coop", "laufenburg"], "street": "Laufenburgerstrasse 1", "place": "5080 Laufenburg (CH)"},
    {"id": "ch_schraner_sulz", "brand": "Tankstelle Schraner", "keywords": ["schraner", "sulz"], "street": "Hauptstrasse 32", "place": "5085 Sulz (CH)"},
    {"id": "ch_bp_sisseln", "brand": "BP", "keywords": ["bp", "sisseln"], "street": "Sisslerstrasse 1", "place": "4334 Sisseln (CH)"},
    {"id": "ch_tamoil_kaisten", "brand": "Tamoil", "keywords": ["tamoil", "kaisten"], "street": "Kaisterfeld 2", "place": "5082 Kaisten (CH)"},
    {"id": "ch_avia_laufenburg", "brand": "AVIA", "keywords": ["avia", "laufenburg"], "street": "Laufenburgerstrasse 30", "place": "5080 Laufenburg (CH)"},
]


def fetch_tcs_station_ids():
    """Fetch all non-cluster station IDs in the pilot bounding box from TCS."""
    payload = {
        "zoom": 15,
        "pixelRatio": 1,
        "bbox": PILOT_BBOX,
        "filters": {"fuel": "SP95", "brands": []}
    }
    res = requests.post(TCS_BBOX_URL, json=payload, timeout=15)
    res.raise_for_status()
    items = res.json()
    return [item["id"] for item in items if not item.get("cluster") and item.get("id")]


def fetch_tcs_station_details(station_id):
    """Fetch full fuel prices and metadata for a single TCS station."""
    res = requests.post(TCS_STATION_URL, json={"id": station_id}, timeout=15)
    res.raise_for_status()
    return res.json()


def extract_price(fuel_collection, fuel_key):
    """Extract displayPrice for a fuel type if present and not deleted."""
    entry = fuel_collection.get(fuel_key)
    if not entry or entry.get("isDeleted"):
        return None
    price = entry.get("displayPrice")
    return round(float(price), 2) if price is not None else None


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
            tcs_details.append(detail)
        except Exception as e:
            print(f"⚠ Fehler beim Abruf von Station {sid}: {e}")

    if not tcs_details:
        print("❌ Keine Stationsdetails von TCS erhalten.", file=sys.stderr)
        sys.exit(1)

    url = f"{SUPABASE_URL}/rest/v1/swiss_stations?on_conflict=id"
    updated_count = 0

    for st in TARGET_STATIONS:
        matched = None
        for detail in tcs_details:
            haystack = f"{detail.get('brand', '')} {detail.get('displayName', '')} {detail.get('formattedAddress', '')}".lower()
            if all(kw in haystack for kw in st["keywords"]):
                matched = detail
                break

        if not matched:
            print(f"⚠ Keine Live-Daten bei TCS gefunden für: {st['brand']} ({st['place']})")
            continue

        fuels = matched.get("fuelCollection", {})
        e5_val = extract_price(fuels, "SP95")
        diesel_val = extract_price(fuels, "DIESEL")

        if e5_val is None and diesel_val is None:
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
        }
        if e5_val is not None:
            payload["e5_chf"] = e5_val
        if diesel_val is not None:
            payload["diesel_chf"] = diesel_val

        res = requests.post(url, json=payload, headers=headers_supabase, timeout=15)
        if res.status_code in [200, 201]:
            updated_count += 1
            print(f"✓ {st['brand']} ({st['place']}): Bleifrei 95 = {e5_val} CHF | Diesel = {diesel_val} CHF")
        else:
            print(f"❌ Supabase-Fehler bei {st['brand']}: Status {res.status_code} - {res.text}", file=sys.stderr)
            res.raise_for_status()

    print(f"Fertig: {updated_count}/{len(TARGET_STATIONS)} Tankstellen aktualisiert.")
    if updated_count == 0:
        sys.exit(1)


if __name__ == "__main__":
    sync_live()
