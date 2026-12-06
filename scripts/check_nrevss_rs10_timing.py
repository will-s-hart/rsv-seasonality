#!/usr/bin/env python3
"""Compare centered PCR detection timing with the 2014–2017 CDC MMWR table."""

import argparse
import csv
from datetime import date, timedelta
from hashlib import file_digest
from pathlib import Path
import sys

import check_surveillance_sources as surveillance


WEEK = timedelta(days=7)
SEASONS = (
    ("2014–15", date(2014, 7, 5), date(2015, 6, 27)),
    ("2015–16", date(2015, 7, 4), date(2016, 7, 2)),
    ("2016–17", date(2016, 7, 9), date(2017, 7, 1)),
)
# CDC MMWR 2018 Table 1, matching regional footprints only. Each entry
# contains onset, peak and offset week endings and the printed duration.
# https://www.cdc.gov/mmwr/volumes/67/wr/mm6702a4.htm#T1_down
PUBLISHED = {
    1: ("2014-10-25 2015-02-14 2015-06-06 33", "2015-11-21 2016-02-06 2016-05-14 26",
        "2016-11-05 2017-01-14 2017-05-06 27"),
    3: ("2014-11-15 2015-01-10 2015-04-25 24", "2015-11-07 2016-02-06 2016-05-07 27",
        "2016-10-15 2017-01-07 2017-04-29 29"),
    5: ("2014-10-25 2015-02-14 2015-05-16 30", "2015-10-10 2016-02-20 2016-05-28 34",
        "2016-10-22 2017-01-14 2017-04-22 27"),
    6: ("2014-10-11 2015-01-10 2015-04-18 28", "2015-10-10 2016-01-23 2016-05-07 31",
        "2016-10-01 2016-12-31 2017-05-06 32"),
    7: ("2014-10-25 2015-02-21 2015-05-16 30", "2015-11-14 2016-02-27 2016-05-21 34",
        "2016-10-01 2017-02-04 2017-04-22 30"),
    8: ("2014-11-29 2015-02-14 2015-04-25 22", "2015-12-05 2016-02-20 2016-05-14 24",
        "2016-11-12 2017-02-11 2017-05-06 26"),
    10: ("2014-11-15 2015-01-31 2015-04-18 23", "2015-11-21 2016-02-13 2016-05-07 25",
         "2016-11-05 2017-01-21 2017-04-22 25"),
}


def centered_timing(detections, first, last, adjacent=False):
    left, right = (first, last) if adjacent else (first + 2 * WEEK, last - 2 * WEEK)
    centers = [left + i * WEEK for i in range((right - left) // WEEK + 1)]
    sums = [sum(detections[center + i * WEEK] for i in range(-2, 3)) for center in centers]
    peak = max(range(len(sums)), key=sums.__getitem__)
    maximum = sums[peak]
    # Multiplying by 100 compares slopes to 10 after normalization to 1000.
    increases = [100 * (after - before) > maximum for before, after in zip(sums, sums[1:])]
    onset = next((i for i in range(2, peak) if increases[i - 2] and increases[i - 1]), None)
    if onset is None:
        raise ValueError(f"no two consecutive qualifying slopes before the peak for {first} to {last}")
    offset = max(i for i in range(peak, len(sums)) if sums[i] > sums[onset])
    return centers[onset], centers[peak], centers[offset]


def comparison_rows(groups):
    for region, references in PUBLISHED.items():
        detections = {week: outcome[0] for week, outcome in groups["PCR", region].items()}
        for (season, first, last), reference in zip(SEASONS, references):
            *dates, duration = reference.split()
            published = tuple(date.fromisoformat(day) for day in dates)
            contained = centered_timing(detections, first, last)
            adjacent = centered_timing(detections, first, last, adjacent=True)
            differences = tuple((replay - reported) // WEEK for replay, reported in zip(contained, published))
            printed_interval = (published[2] - published[0]) // WEEK + 1
            replay_interval = (contained[2] - contained[0]) // WEEK + 1
            yield (region, season, (last - first) // WEEK + 1, *published, *contained, *differences,
                   int(duration), printed_interval, replay_interval, adjacent == contained)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="local directory containing pinned nrevss.csv")
    args = parser.parse_args()
    try:
        expected = surveillance.load_pins()[surveillance.CDC_EXPORT]
        with (args.directory / surveillance.CDC_EXPORT).open("rb") as stream:
            if file_digest(stream, "sha256").hexdigest() != expected:
                raise ValueError("historical NREVSS SHA-256 mismatch")
        groups, _, _ = surveillance.read_nrevss(args.directory)
        rows = list(comparison_rows(groups))
    except (ValueError, OSError) as error:
        parser.exit(1, f"{error}\n")
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("hhs_region", "season", "source_weeks", "published_onset", "published_peak", "published_offset",
                     "replay_onset", "replay_peak", "replay_offset", "onset_difference_weeks", "peak_difference_weeks",
                     "offset_difference_weeks", "published_duration", "duration_from_published_dates",
                     "replay_duration", "adjacent_window_same_triplet"))
    writer.writerows(rows)


if __name__ == "__main__":
    main()
