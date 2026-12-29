#!/usr/bin/env python3
"""Download yesterday's App Store Connect sales and subscription reports.

Reads ~/.appstoreconnect/config.env (never commit that file or the .p8 key):

    ASC_ISSUER_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
    ASC_KEY_ID=XXXXXXXXXX
    ASC_PRIVATE_KEY=/Users/you/.appstoreconnect/AuthKey_XXXXXXXXXX.p8
    ASC_VENDOR_NUMBER=94498624
    ASC_REPORT_DIR=/Users/you/Downloads/asc-reports

Usage:
    python3 scripts/download_asc_reports.py
    python3 scripts/download_asc_reports.py --date 2026-12-02
"""

from __future__ import annotations

import argparse
import base64
import gzip
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

API = "https://api.appstoreconnect.apple.com/v1/salesReports"
PT = ZoneInfo("America/Los_Angeles")

# Versions match the files Apple was serving as of Dec 2026.
REPORTS = [
    ("SALES", "SUMMARY", "1_1", "S_D_{vendor}_{ymd}_V1_1.txt"),
    ("SUBSCRIPTION", "SUMMARY", "1_4", "Subscription_{vendor}_{ymd}_V1_4.txt"),
    ("SUBSCRIPTION_EVENT", "SUMMARY", "1_4", "Subscription_Event_{vendor}_{ymd}_V1_4.txt"),
    ("SUBSCRIBER", "DETAILED", "1_3", "Subscriber_{vendor}_{ymd}_V1_3.txt"),
    ("WIN_BACK_ELIGIBILITY", "SUMMARY", "1_0", "Win_Back_Eligibility_Report_{vendor}_{ymd}_V1_0.txt"),
]


def load_config() -> dict[str, str]:
    path = Path(os.environ.get("ASC_CONFIG", Path.home() / ".appstoreconnect" / "config.env"))
    values: dict[str, str] = {}
    if path.exists():
        for line in path.read_text().splitlines():
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            values[key.strip()] = value.strip().strip('"').strip("'")
    for key in (
        "ASC_ISSUER_ID",
        "ASC_KEY_ID",
        "ASC_PRIVATE_KEY",
        "ASC_VENDOR_NUMBER",
        "ASC_REPORT_DIR",
    ):
        if os.environ.get(key):
            values[key] = os.environ[key]
    values.setdefault("ASC_VENDOR_NUMBER", "94498624")
    values.setdefault("ASC_REPORT_DIR", str(Path.home() / "Downloads" / "asc-reports"))
    missing = [k for k in ("ASC_ISSUER_ID", "ASC_KEY_ID", "ASC_PRIVATE_KEY") if not values.get(k)]
    if missing:
        sys.exit(
            "Missing App Store Connect API credentials: "
            + ", ".join(missing)
            + "\n\nCreate ~/.appstoreconnect/config.env with:\n"
            "  ASC_ISSUER_ID=\n"
            "  ASC_KEY_ID=\n"
            "  ASC_PRIVATE_KEY=/Users/you/.appstoreconnect/AuthKey_XXXXXXXXXX.p8\n"
            "  ASC_VENDOR_NUMBER=94498624\n"
            "  ASC_REPORT_DIR=/Users/you/Downloads/asc-reports\n\n"
            "The .p8 is downloaded once from App Store Connect → Users and Access → Integrations → App Store Connect API."
        )
    key_path = Path(values["ASC_PRIVATE_KEY"]).expanduser()
    if not key_path.exists():
        sys.exit(f"Private key not found: {key_path}")
    values["ASC_PRIVATE_KEY"] = str(key_path)
    return values


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def der_ecdsa_to_raw(der: bytes) -> bytes:
    def read_len(buf: bytes, index: int) -> tuple[int, int]:
        n = buf[index]
        index += 1
        if n & 0x80:
            nbytes = n & 0x7F
            n = int.from_bytes(buf[index : index + nbytes], "big")
            index += nbytes
        return n, index

    if der[0] != 0x30:
        raise ValueError("OpenSSL signature was not a DER sequence")
    _, index = read_len(der, 1)

    def read_int(buf: bytes, index: int) -> tuple[int, int]:
        if buf[index] != 0x02:
            raise ValueError("OpenSSL signature missing integer")
        index += 1
        length, index = read_len(buf, index)
        value = int.from_bytes(buf[index : index + length], "big")
        return value, index + length

    r, index = read_int(der, index)
    s, _ = read_int(der, index)
    return r.to_bytes(32, "big") + s.to_bytes(32, "big")


def make_token(issuer_id: str, key_id: str, key_path: str) -> str:
    now = int(time.time())
    header = b64url(json.dumps({"alg": "ES256", "kid": key_id, "typ": "JWT"}, separators=(",", ":")).encode())
    payload = b64url(
        json.dumps(
            {"iss": issuer_id, "iat": now, "exp": now + 19 * 60, "aud": "appstoreconnect-v1"},
            separators=(",", ":"),
        ).encode()
    )
    signing_input = f"{header}.{payload}".encode()
    signed = subprocess.run(
        ["openssl", "dgst", "-sha256", "-sign", key_path],
        input=signing_input,
        capture_output=True,
        check=True,
    )
    return signing_input.decode() + "." + b64url(der_ecdsa_to_raw(signed.stdout))


def download(token: str, vendor: str, report_type: str, subtype: str, version: str, report_date: str) -> tuple[int, bytes]:
    query = urllib.parse.urlencode(
        {
            "filter[vendorNumber]": vendor,
            "filter[reportType]": report_type,
            "filter[reportSubType]": subtype,
            "filter[frequency]": "DAILY",
            "filter[reportDate]": report_date,
            "filter[version]": version,
        }
    )
    request = urllib.request.Request(
        f"{API}?{query}",
        headers={"Authorization": f"Bearer {token}", "Accept": "application/a-gzip"},
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.status, response.read()
    except urllib.error.HTTPError as error:
        return error.code, error.read()


def gunzip(payload: bytes) -> bytes:
    if payload[:2] == b"\x1f\x8b":
        return gzip.decompress(payload)
    return payload


def fetch_day(config: dict[str, str], token: str, report_day) -> tuple[int, int]:
    ymd = report_day.strftime("%Y%m%d")
    iso = report_day.isoformat()
    out_dir = Path(config["ASC_REPORT_DIR"]).expanduser() / ymd
    out_dir.mkdir(parents=True, exist_ok=True)
    vendor = config["ASC_VENDOR_NUMBER"]
    pending = 0
    saved = 0

    print(f"Reports for {iso} → {out_dir}")
    for report_type, subtype, version, name_template in REPORTS:
        filename = name_template.format(vendor=vendor, ymd=ymd)
        destination = out_dir / filename
        if destination.exists() and destination.stat().st_size > 0:
            print(f"  skip {filename}")
            continue
        status, body = download(token, vendor, report_type, subtype, version, iso)
        if status != 200:
            message = body.decode("utf-8", errors="replace")[:400]
            print(f"  not ready {report_type} {version}: HTTP {status} {message}")
            pending += 1
            continue
        text = gunzip(body)
        destination.write_bytes(text)
        print(f"  saved {filename} ({len(text)} bytes)")
        saved += 1
    return saved, pending


def main() -> int:
    parser = argparse.ArgumentParser(description="Download CatXapp App Store Connect daily reports.")
    parser.add_argument("--date", help="Report date YYYY-MM-DD (default: the last 3 Pacific Time days)")
    args = parser.parse_args()

    config = load_config()
    token = make_token(config["ASC_ISSUER_ID"], config["ASC_KEY_ID"], config["ASC_PRIVATE_KEY"])
    if args.date:
        days = [datetime.strptime(args.date, "%Y-%m-%d").date()]
    else:
        today = datetime.now(PT).date()
        days = [today - timedelta(days=offset) for offset in (1, 2, 3)]

    saved = pending = 0
    for report_day in days:
        day_saved, day_pending = fetch_day(config, token, report_day)
        saved += day_saved
        pending += day_pending

    print(f"Done. saved={saved} pending={pending}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
