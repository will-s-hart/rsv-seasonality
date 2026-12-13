#!/usr/bin/env python3
"""Compare Ontario's February 2016 facility and report-week revision margins."""

import argparse
from datetime import date, datetime, timedelta
from hashlib import sha256
import json
from pathlib import Path

from lxml import html

from audit_canada_rvdss_2016_17_figure_vintages import detection_bounds
from check_canada_rvdss_early_regions import SUBSET, html_table, normalized
from check_canada_rvdss_lab_crosswalk import csv_rows, label_map
from check_canada_rvdss_ontario_vintages import CUMULATIVE_PINS, ONTARIO, SEASON_START, cumulative_rows, ontario_pairs
from check_surveillance_sources import mmwr_week_code, require


ISSUES = tuple(date(2016, 2, day) for day in (6, 13, 20, 27))
FIGURE_PINS = (
    "0e71ad5baabe89b3e32967663ac5ee9ecf9c65b99fca71dcdf6d41781bf8273f",
    "317b795867dc05d622fee64a760d37042533d278ede59619c67935b640304def",
    "e84241e9589670591f3039048233e227f861fc6bb42d42e482f3970cd2c7abe3",
    "dd54e7673c7a311f3982ef19494fade4724dc786cc7c04df2878c23bb44cdea2",
)
FRENCH_LABELS = {
    "Province de Québec": "Province of Québec",
    "Province de l'Ontario": ONTARIO,
    "HEEO - Ottawa": "CHEO - Ottawa",
}


def provincial_figure(table, issue):
    headers = [normalized(cell.text_content()) for cell in table.xpath("./thead/tr/th")]
    index = headers.index("ON Tests")
    require(headers[index + 1] == "RSV%", f"{issue}: unexpected Ontario Figure 2 columns")
    counts = {}
    for row in table.xpath("./tbody/tr"):
        cells = [normalized(cell.text_content()) for cell in row.xpath("./td")]
        offset = len(counts)
        week = SEASON_START + timedelta(days=6, weeks=offset)
        date_format = "%Y-%m-%d" if issue == ISSUES[-1] else "%d-%m-%Y"
        printed = datetime.strptime(cells[1], date_format).date()
        code = str(int(mmwr_week_code(week)[2:]))
        require(printed == week and cells[0] == code, f"{issue}: unexpected Figure 2 week")
        tests = int(cells[index])
        low, high = detection_bounds(tests, cells[index + 1])
        require(low is not None and low == high, f"{issue} {week}: ambiguous Figure 2 detections")
        counts[week] = (tests, low)
    require(counts and max(counts) == issue, f"{issue}: incomplete Figure 2 date range")
    return counts


def load_issues(directory):
    labels, provinces = label_map()
    aliases = {spelling: label for spelling, label in labels.items() if provinces[label] == "Ontario"}
    weekly_pins = {row["week_end"]: row for row in csv_rows(SUBSET / "sources.csv")}
    cumulative_pins = {row["week_end"]: row["table2_sha256"] for row in csv_rows(CUMULATIVE_PINS)}
    for issue, figure_pin in zip(ISSUES, FIGURE_PINS, strict=True):
        stamp = issue.isoformat()
        pin = weekly_pins[stamp]
        path = directory / pin["filename"]
        contents = path.read_bytes()
        printed, code, weekly_rows = html_table(path, contents, pin["table1_sha256"])
        require(printed == issue and code == "20" + mmwr_week_code(issue), f"{issue}: Table 1 date mismatch")
        total_rows = cumulative_rows(path, contents, cumulative_pins[stamp], issue)
        weekly = ontario_pairs(weekly_rows, aliases, f"{issue} Table 1")
        total = ontario_pairs(total_rows, aliases, f"{issue} Table 2")
        document = html.fromstring(contents, parser=html.HTMLParser(encoding="utf-8"))
        figure, = document.xpath('//table[@id="g2"]')
        digest = sha256(html.tostring(figure, encoding="utf-8", with_tail=False)).hexdigest()
        require(digest == figure_pin, f"{issue}: Figure 2 SHA-256 mismatch")
        graph = provincial_figure(figure, issue)
        require(graph[issue] == weekly[ONTARIO], f"{issue}: same-week province pairs differ")

        french = html.fromstring((directory / f"{issue}-fr.html").read_bytes(),
                                 parser=html.HTMLParser(encoding="utf-8"))
        for number, pairs in enumerate((weekly, total), start=1):
            table, = french.xpath(f'//details[starts-with(normalize-space(summary), "Tableau {number}")]')
            rows = [[normalized(cell.text_content()) for cell in row.xpath("./th|./td")]
                    for row in table.xpath(".//table//tr")]
            for row in rows:
                row[0] = FRENCH_LABELS.get(row[0], row[0])
            require(ontario_pairs(rows, aliases, f"{issue} French Tableau {number}") == pairs,
                    f"{issue}: French Tableau {number} RSV pairs differ")
        french_figure, = french.xpath('//table[@id="g2"]')
        require(provincial_figure(french_figure, issue) == graph, f"{issue}: French Figure 2 RSV pairs differ")

        for table in (weekly, total):
            require(all(tests is not None for tests, _ in table.values()), f"{issue}: unavailable Ontario pair")
            numeric_rows = [pair for label, pair in table.items() if label != ONTARIO]
            require(tuple(map(sum, zip(*numeric_rows))) == table[ONTARIO],
                    f"{issue}: contributor sums differ from province")
        yield issue, weekly, total, graph


def subtract(pair, *previous):
    return tuple(value - sum(columns) for value, *columns in zip(pair, *previous, strict=True))


def detection_margin_bounds(by_facility, by_week):
    """Sharp single-cell bounds assuming nonnegative detection revisions."""
    total = sum(by_facility.values())
    require(total == sum(by_week.values()), "detection margins disagree")
    require(min(*by_facility.values(), *by_week.values()) >= 0, "negative detection margin")
    return {label: {week: (max(0, amount + revision - total), min(amount, revision))
                    for week, revision in by_week.items()}
            for label, amount in by_facility.items()}


def audit(directory):
    editions = []
    cumulative_changes = {}
    graph_changes = {}
    previous = None
    for issue, weekly, total, graph in load_issues(directory):
        graph_sum = tuple(map(sum, zip(*graph.values())))
        record = {"issue": issue.isoformat(), "report_weeks": len(graph),
                  "figure_total": graph_sum, "cumulative_total": total[ONTARIO],
                  "cumulative_minus_figure": subtract(total[ONTARIO], graph_sum)}
        if previous is not None:
            old_total, old_graph = previous
            require(weekly.keys() == total.keys() == old_total.keys(), f"{issue}: contributor roster changed")
            by_lab = {label: subtract(current, old_total[label], weekly[label])
                      for label, current in total.items() if label != ONTARIO}
            by_week = {day.isoformat(): subtract(graph[day], old_pair) for day, old_pair in old_graph.items()}
            record["laboratory_changes"] = {label: pair for label, pair in by_lab.items() if any(pair)}
            record["earlier_figure_changes"] = {week: pair for week, pair in by_week.items() if any(pair)}
            if issue in ISSUES[-2:]:
                for label, (_, positives) in by_lab.items():
                    cumulative_changes[label] = cumulative_changes.get(label, 0) + positives
                for week, (_, positives) in by_week.items():
                    graph_changes[week] = graph_changes.get(week, 0) + positives
        editions.append(record)
        previous = total, graph
    bounds = detection_margin_bounds(
        {label: amount for label, amount in cumulative_changes.items() if amount},
        {week: amount for week, amount in graph_changes.items() if amount},
    )
    return {"pair_order": ["tests", "detections"], "editions": editions,
            "additive_detection_bounds_20_and_27_feb": bounds}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phac", type=Path, help="four matching English and French PHAC issue pages")
    args = parser.parse_args()
    try:
        receipt = audit(args.phac)
    except (OSError, ValueError, IndexError, KeyError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(json.dumps(receipt, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
