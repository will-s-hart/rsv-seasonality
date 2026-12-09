#!/usr/bin/env python3
"""Replay the original CDC response dates and numeric table edges preserved by Wayback."""

import argparse
from collections import Counter
import csv
from datetime import date, datetime, timedelta
from decimal import Decimal, InvalidOperation
from email.utils import parsedate_to_datetime
from hashlib import sha256
import json
from pathlib import Path
from zoneinfo import ZoneInfo

from lxml import html


MANIFEST = Path(__file__).resolve().parents[1] / "data/nrevss-hhs-pcr-dashboard-timing.csv"
UTC_STAMP = "%Y-%m-%dT%H:%M:%SZ"
DISPLAY_TIME_ZONE = ZoneInfo("America/New_York")


def read_origin_headers(path):
    lines = path.read_bytes().decode("iso-8859-1").splitlines()
    # curl may record proxy and redirect responses before the archived response.
    final = next(index for index in reversed(range(len(lines))) if lines[index].startswith("HTTP/"))
    if lines[final].split()[1] != "200":
        raise ValueError(f"{path.name}: the final archive response was not HTTP 200")
    headers = {}
    for line in lines[final + 1:]:
        if not line:
            break
        key, value = line.split(":", maxsplit=1)
        headers.setdefault(key.casefold(), []).append(value.strip())
    names = ("memento-datetime", "x-archive-orig-last-modified", "x-archive-orig-date")
    if any(len(headers.get(name, ())) != 1 for name in names):
        raise ValueError(f"{path.name}: missing or duplicate archive date headers")
    return tuple(parsedate_to_datetime(headers[name][0]) for name in names)


def table_edge(body, source):
    page = html.fromstring(body)
    if f'HHS Region {source["hhs_region"]} - ' not in page.xpath("string(//title)"):
        raise ValueError(f'{source["capture_utc"]}: unexpected table region')
    rows = page.xpath("//table/tr[td]")
    if len(rows) != 52:
        raise ValueError(f'{source["capture_utc"]}: expected 52 displayed labels')
    precise = source["kind"] == "decimal_table"
    cells = rows[-1].xpath("./td")
    label_index, date_format = (1, "%m/%d/%y") if precise else (0, "%m/%d/%Y")
    latest = datetime.strptime(cells[label_index].text_content(), date_format).date()
    if latest != date.fromisoformat(source["latest_table_label"]) or latest.weekday() != 5:
        raise ValueError(f'{source["capture_utc"]}: unexpected final week label')
    if not precise:
        return latest, {}
    counts = [Decimal(row.xpath("string(./td[5])")) for row in rows]
    # A three-week mean of integer counts must be within half a displayed unit of a multiple of 1/3.
    thirds = [abs(3 * count - round(3 * count)) <= Decimal("0.00000015") for count in counts]
    return latest, {"latest_tests": str(counts[-1]), "latest_can_be_three_week_mean": thirds[-1],
                    "interior_thirds_compatible": sum(thirds[1:-1]), "interior_rows": len(counts) - 2}


def read_capture(directory, source):
    stamp = source["capture_utc"]
    body = (directory / f"{stamp}.body").read_bytes()
    if sha256(body).hexdigest() != source["sha256"]:
        raise ValueError(f"{stamp}: unexpected archive body SHA-256")
    capture, modified, response = read_origin_headers(directory / f"{stamp}.headers")
    actual = (capture.strftime("%Y%m%d%H%M%S"), modified.strftime(UTC_STAMP), response.strftime(UTC_STAMP))
    expected = source["capture_utc"], source["origin_last_modified_utc"], source["origin_date_utc"]
    if actual != expected or modified > response or abs((capture - response).total_seconds()) > 1:
        raise ValueError(f"{stamp}: unexpected original or archival response dates")
    out = {"capture_utc": stamp, "region": int(source["hhs_region"]), "kind": source["kind"],
           "modified_eastern": modified.astimezone(DISPLAY_TIME_ZONE).isoformat()}
    if source["kind"] != "graphic":
        latest, details = table_edge(body, source)
        days_later = (modified.date() - latest).days
        out.update(latest_table_label=str(latest), days_after_label=days_later,
                   modified_before_following_saturday=modified.date() < latest + timedelta(days=7), **details)
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="local decoded archive bodies and response headers")
    args = parser.parse_args()
    try:
        with MANIFEST.open(newline="", encoding="utf-8") as manifest:
            captures = [read_capture(args.directory, source) for source in csv.DictReader(manifest)]
    except (OSError, ValueError, InvalidOperation, StopIteration) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    tables = [entry for entry in captures if entry["kind"] != "graphic"]
    weekdays = Counter(datetime.fromisoformat(entry["modified_eastern"]).strftime("%A") for entry in tables)
    print(json.dumps({"captures": captures, "table_modification_weekdays": weekdays}, indent=2))


if __name__ == "__main__":
    main()
