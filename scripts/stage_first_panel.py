#!/usr/bin/env python3
"""Stage the four-location RSV pilot's weekly observations and daily demography."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import sha256
from io import StringIO
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import tomllib

import check_surveillance_sources as audit
import export_weekly_observations as export


ROOT = Path(__file__).resolve().parents[1]
DEMOGRAPHY = ROOT / "data/pilots/demography"
LOCATIONS = {
    ("NESID", "01"): "JP-01",
    ("NESID", "47"): "JP-47",
    ("NREVSS:52kb-ccu2", "1"): "hhs1",
    ("NREVSS:52kb-ccu2", "5"): "hhs5",
}


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def verify_demography():
    pins = {}
    for line in (DEMOGRAPHY / "SHA256SUMS").read_text().splitlines():
        checksum, name = line.split()
        pins[name] = checksum
    verified = {}
    for country in ("jp", "us"):
        for kind in ("population", "births"):
            name = f"{country}-{kind}.csv"
            actual = digest(DEMOGRAPHY / name)
            if actual != pins.get(name):
                raise ValueError(f"{name}: pilot demography SHA-256 mismatch")
            verified[name] = actual
    return verified


def stage_weekly(surveillance, destination):
    with StringIO(newline="") as source:
        export.write_observations(surveillance, source, panel_regions={1, 5})
        source.seek(0)
        reader = csv.DictReader(source)
        columns = [*reader.fieldnames, "location_id", "first_model_day", "last_model_day"]
        rows = {location: [] for location in LOCATIONS.values()}
        for row in reader:
            location = LOCATIONS.get((row["source_id"], row["region_id"]))
            if location is not None:
                rows[location].append(row)

    windows = {}
    with destination.open("w", encoding="utf-8", newline="") as output:
        writer = csv.DictWriter(output, fieldnames=columns, lineterminator="\n")
        writer.writeheader()
        for location, weeks in rows.items():
            if len(weeks) != 365:
                raise ValueError(f"{location}: expected 365 source weeks")
            weeks.sort(key=lambda row: row["week_start"])
            start = date.fromisoformat(weeks[0]["week_start"])
            for index, row in enumerate(weeks):
                first = start + timedelta(days=7 * index)
                last = first + timedelta(days=6)
                if row["week_start"] != first.isoformat() or row["week_end"] != last.isoformat():
                    raise ValueError(f"{location}: source weeks do not tile the model window")
                writer.writerow({**row, "location_id": location, "first_model_day": 7 * index + 1,
                                 "last_model_day": 7 * index + 7})
            windows[location] = (start, last)
    return windows


def stage_panel(surveillance, output):
    output = output.parent.resolve() / output.name
    if output.exists() or output.is_symlink():
        raise ValueError(f"{output}: choose a new output directory")
    demography_pins = verify_demography()
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".first-panel-", dir=output.parent) as temporary:
        bundle = Path(temporary)
        weekly = bundle / "weekly.csv"
        windows = stage_weekly(surveillance, weekly)
        locations = {}
        for location, (start, end) in windows.items():
            country = "jp" if location.startswith("JP-") else "us"
            population = f"{country}-population.csv"
            births = f"{country}-births.csv"
            daily = bundle / "demography" / f"{location}.csv"
            subprocess.run([
                "julia", "--startup-file=no", f"--project={ROOT}",
                str(ROOT / "scripts/build_daily_demography.jl"),
                "--population", str(DEMOGRAPHY / population),
                "--births", str(DEMOGRAPHY / births),
                "--locations", location, "--start", start.isoformat(), "--end", end.isoformat(),
                "--burn-in", "flat", "--output", str(daily),
            ], check=True, stdout=subprocess.DEVNULL)
            daily_sha256 = digest(daily)
            with daily.with_suffix(".csv.toml").open("rb") as sidecar:
                hashes = tomllib.load(sidecar)
            if (hashes["population_sha256"], hashes["births_sha256"], hashes["output_sha256"]) != (
                demography_pins[population], demography_pins[births], daily_sha256,
            ):
                raise ValueError(f"{location}: daily demography hashes changed during the build")
            locations[location] = {
                "first_model_date": start.isoformat(),
                "last_model_date": end.isoformat(),
                "terminal_population_date": (end + timedelta(days=1)).isoformat(),
                "demography_file": daily.relative_to(bundle).as_posix(),
                "demography_sha256": daily_sha256,
            }
        manifest = {
            "weekly_file": weekly.name,
            "weekly_sha256": digest(weekly),
            "primary_split": "strict_period",
            "sensitivity_split": "label_period",
            "population_outside_anchors": "flat",
            "surveillance_input_sha256": audit.load_pins(),
            "demography_input_sha256": demography_pins,
            "locations": locations,
        }
        (bundle / "manifest.json").write_text(
            json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8",
        )
        bundle.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("surveillance", type=Path, help="directory of pinned JIHS and NREVSS files")
    parser.add_argument("--output", type=Path, required=True, help="new directory for the panel bundle")
    args = parser.parse_args()
    stage_panel(args.surveillance, args.output)
    print(f"Staged the four-location panel in {args.output}")


if __name__ == "__main__":
    main()
