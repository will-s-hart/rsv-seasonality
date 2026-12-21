"""Exercise the documented paired evaluation report with synthetic score output."""

import csv
from hashlib import sha256
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from verify_pilot_training_keys import CSV_FIELDS


ROOT = Path(__file__).resolve().parents[1]
GUIDE = ROOT / "notes/pilot/pilot-geographic-holdouts.md"
REPORT = GUIDE.read_text(encoding="utf-8").split("### Report paired scores by fold and location", 1)[1]
COMMAND = REPORT.split("<<'PY'\n", 1)[1].split("\nPY\n", 1)[0]
WEEKS = {
    "JP-01": [("2018-01-01", "2018-01-07"), ("2018-12-31", "2019-01-06")],
    "JP-47": [("2018-01-01", "2018-01-07"), ("2018-12-31", "2019-01-06")],
    "hhs1": [("2018-01-07", "2018-01-13"), ("2018-12-30", "2019-01-05"), ("2019-01-06", "2019-01-12")],
    "hhs5": [("2018-01-07", "2018-01-13"), ("2018-12-30", "2019-01-05")],
}


def write_rows(path, header, rows):
    with path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(header)
        writer.writerows(rows)


class EvaluationReportTests(unittest.TestCase):
    def report(self, gaps, *, target="none", primary=True, published=True):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory)
            roles = ("baseline", "comparison")
            directories = [output / role for role in roles]
            observations = output / "observations.csv"
            observation_rows, baseline_rows, comparison_rows = [], [], []
            for location, gap in gaps.items():
                japan = location.startswith("JP-")
                source = "NESID" if japan else "NREVSS:52kb-ccu2"
                denominator = "paediatric_sentinel_sites" if japan else "reported_tests"
                by_week = gap if isinstance(gap, tuple) else (gap, 0, 0)
                for (start, end), difference in zip(WEEKS[location], by_week):
                    key = location, start, end
                    observation_rows.append((*key, source, denominator, "10"))
                    baseline = -max(difference, 0) if difference is not None else "-Inf"
                    comparison = min(difference, 0) if difference is not None else "-Inf"
                    baseline_rows.append((target, *key, baseline))
                    comparison_rows.append((target, *key, comparison))
            write_rows(observations, (*CSV_FIELDS[1:], "source_id", "denominator_kind", "denominator"),
                       observation_rows)
            pins = []
            for role, score_dir, rows in zip(roles, directories, (baseline_rows, comparison_rows), strict=True):
                score_dir.mkdir()
                producer = f"synthetic {role} producer"
                pins.append(sha256(producer.encode()).hexdigest())
                if not published:
                    producer += " with common dispersion"
                config = (ROOT / f"configs/frozen/score-temporal-{role}.toml").read_bytes()
                settings = config.decode("utf-8").replace('target = "none"', f'target = "{target}"')
                record = (
                    f'prediction_run_sha256 = "{sha256(producer.encode()).hexdigest()}"\n'
                    f'run_configuration_sha256 = "{sha256(settings.encode()).hexdigest()}"\n'
                    f"[run_configuration]\n{settings}"
                )
                (score_dir / "run.toml").write_text(record, encoding="utf-8")
                write_rows(score_dir / "weekly-scores.csv", (*CSV_FIELDS, "log_mass"), rows)
            options = ["--primary-temporal", *pins] if primary else []
            return subprocess.run(
                [sys.executable, "-B", "-", *directories, observations, *options],
                cwd=ROOT, env={**os.environ, "PYTHONPATH": str(ROOT / "python")},
                input=COMMAND, text=True, capture_output=True,
            )

    def test_classifies_total_and_reports_midpoint_years_and_location_benchmarks(self):
        result = self.report({"JP-01": (-1, 2), "JP-47": 0.1, "hhs1": 1, "hhs5": 0.1})
        self.assertEqual(result.returncode, 0, result.stderr)
        lines = result.stdout.splitlines()
        cells = [line.strip("|").split("|") for line in lines if line.startswith("|")]
        totals = {row[2].strip(): float(row[-1]) for row in cells if row[4].strip() == "All"}
        self.assertEqual(totals, {location: 6.14 * len(weeks) / 52 for location, weeks in WEEKS.items()})
        years = {row[4].strip(): float(row[-2]) for row in cells
                 if row[2].strip() == "JP-01" and row[4].strip() != "All"}
        self.assertEqual(years, {"2018": -1.0, "2019": 2.0})
        self.assertEqual(lines[-1], "**Shared climate response supported**")

    def test_strict_country_thresholds_and_impossible_scores(self):
        benchmark = 6.14 * 2 / 52
        one = "**Supported in one country only**"
        neither = "**Not supported**"
        for values, expected in (
            ((1, 0.1, 0, 1), one),
            ((0, 1, 1, 0.1), one),
            ((1, 0.1, 0.1, benchmark), one),
            ((benchmark, 0.1, 0.1, benchmark), neither),
            ((1, 0, 1, 0), neither),
            ((float("inf"), 0.1, None, 1), one),
            ((1, 0.1, 1, -float("inf")), one),
        ):
            with self.subTest(values=values):
                result = self.report(dict(zip(WEEKS, values, strict=True)))
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.stdout.splitlines()[-1], expected)

    def test_generic_reports_and_primary_scope(self):
        gaps = dict.fromkeys(WEEKS, 1)
        for kwargs in ({"published": False}, {"target": "JP-01"}, {}):
            test_gaps = {"JP-01": 1} if kwargs.get("target") else gaps
            generic = self.report(test_gaps, primary=False, **kwargs)
            self.assertEqual(generic.returncode, 0, generic.stderr)
            self.assertTrue(all(len(line.split("|")) == 13 for line in generic.stdout.splitlines()))
            if kwargs:
                scoped = self.report(test_gaps, **kwargs)
                self.assertNotEqual(scoped.returncode, 0)
                self.assertIn("published primary producer digests", scoped.stderr)
                self.assertEqual(scoped.stdout, "")
        incomplete = self.report({"JP-01": 1})
        self.assertNotEqual(incomplete.returncode, 0)
        self.assertIn("all four pilot locations and both midpoint years", incomplete.stderr)


if __name__ == "__main__":
    unittest.main()
