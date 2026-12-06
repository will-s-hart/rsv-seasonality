from copy import deepcopy
import csv
from decimal import Decimal
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from check_japan_era5_allocation import reconcile_controls, verify_receipt


PUBLISHED_OWNERSHIP = {
    "010010001": "010010001", "010010002": "010010001", "010010003": "",
    "010020001": "010020001", "010020002": "010020002", "470010001": "470010001", "47": "",
}
PUBLISHED_COUNTS = {"010010001": 100, "010020001": 0, "010020002": 0, "470010001": 60}
MUNICIPAL_CONTROLS = {"01001": 100, "01002": 0, "47001": 60}
PREFECTURE_CONTROLS = {"01": 100, "47": 60}


class JapanAllocationReceiptTests(unittest.TestCase):
    def setUp(self):
        work = TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.ownership = [
            {"boundary_key": key, "owner_key": owner}
            for key, owner in PUBLISHED_OWNERSHIP.items()
        ]
        self.ledger = [
            dict(zip(("owner_key", "latitude", "longitude", "owner_area_m2",
                      "overlap_area_m2", "allocated_residents"), row))
            for row in (
                ("010010001", "43.5", "141", "20", "7.5", "37.5"),
                ("010010001", "43.75", "141", "20", "12.5", "62.5"),
                ("010020001", "", "", "0", "0", "0"),
                ("010020002", "", "", "0", "0", "0"),
                ("470010001", "26", "127.25", "20", "20", "60"),
            )
        ]
        self.cells = [
            dict(zip(("prefecture_code", "latitude", "longitude", "clock",
                      "allocated_residents", "population_share"), row))
            for row in (
                ("01", "43.50", "141.0", "Asia/Tokyo", "37.5", "0.375"),
                ("01", "43.75", "141.0", "Asia/Tokyo", "62.5", "0.625"),
                ("47", "26", "127.25", "Asia/Tokyo", "60", "1"),
            )
        ]

    def verify(self, *, area_atol="0", residents_atol="0", share_atol="0"):
        paths = [self.root / f"{table}.csv" for table in ("owners", "ledger", "cells")]
        for path, rows in zip(paths, (self.ownership, self.ledger, self.cells)):
            with path.open("w", encoding="utf-8", newline="") as stream:
                writer = csv.DictWriter(stream, fieldnames=rows[0])
                writer.writeheader()
                writer.writerows(rows)
        with patch("check_japan_era5_allocation.pinned_ownership", return_value=(
            PUBLISHED_OWNERSHIP, PUBLISHED_COUNTS, MUNICIPAL_CONTROLS, PREFECTURE_CONTROLS,
        )):
            return verify_receipt(self.root, *paths, area_atol=Decimal(area_atol),
                                  residents_atol=Decimal(residents_atol), share_atol=Decimal(share_atol))

    def test_order_independent_receipt_conserves_published_counts(self):
        self.ledger.reverse()
        self.ownership.reverse()
        receipt = self.verify()
        self.assertEqual(receipt["published_owners"], 4)
        self.assertEqual(receipt["municipality_ward_controls"], 3)
        self.assertEqual(receipt["unassigned_boundary_keys"], 2)
        self.assertEqual(receipt["positive_cells_by_prefecture"], {"01": 2, "47": 1})
        self.assertEqual(receipt["population_by_prefecture"], PREFECTURE_CONTROLS)

    def test_wrong_mapping_cannot_allocate_no_count_piece(self):
        self.ownership[2]["owner_key"] = "010010001"
        with self.assertRaisesRegex(ValueError, "boundary ownership differs"):
            self.verify()

    def test_nonfinite_negative_and_off_grid_values(self):
        original = deepcopy(self.ledger)
        for field, bad, message in (
            ("owner_area_m2", "NaN", "finite nonnegative"),
            ("overlap_area_m2", "-7.5", "finite nonnegative"),
            ("allocated_residents", "Infinity", "finite nonnegative"),
            ("latitude", "43.6", "quarter-degree"),
            ("longitude", "360", "quarter-degree"),
        ):
            with self.subTest(field=field, bad=bad):
                self.ledger = deepcopy(original)
                self.ledger[0][field] = bad
                with self.assertRaisesRegex(ValueError, message):
                    self.verify()

    def test_area_and_allocation_are_separately_checked(self):
        self.ledger[0]["allocated_residents"] = "35"
        with self.assertRaisesRegex(ValueError, "allocation: residual"):
            self.verify()
        self.ledger[0]["overlap_area_m2"] = "7"
        with self.assertRaisesRegex(ValueError, "area closure: residual"):
            self.verify()

    def test_reported_tolerances_apply_to_aggregate_residuals(self):
        self.ledger[0]["allocated_residents"] = "37.49"
        self.ledger[1]["allocated_residents"] = "62.49"
        with self.assertRaisesRegex(ValueError, "population closure: residual"):
            self.verify(residents_atol="0.01")
        self.cells[0]["allocated_residents"] = "37.49"
        self.cells[1]["allocated_residents"] = "62.49"
        report = self.verify(residents_atol="0.02", share_atol="0.0001")
        self.assertEqual(Decimal(report["population_residuals_by_prefecture"]["01"]), Decimal("-0.02"))

    def test_missing_owner_and_duplicate_cell_fail(self):
        self.ledger.pop(2)
        with self.assertRaisesRegex(ValueError, "ledger owners: 1 missing"):
            self.verify()
        self.ledger.append({"owner_key": "010020001", "latitude": "", "longitude": "",
                            "owner_area_m2": "0", "overlap_area_m2": "0", "allocated_residents": "0"})
        self.ledger.append(dict(self.ledger[0]))
        with self.assertRaisesRegex(ValueError, "duplicate owner-cell key"):
            self.verify()

    def test_group_area_residuals_preserve_accumulation_as_a_diagnostic(self):
        for row in self.ledger[2:4]:
            row.update(latitude="43.5", longitude="141", owner_area_m2="1", overlap_area_m2="0.99")
        report = self.verify(area_atol="0.01")
        self.assertEqual(Decimal(report["max_abs_owner_area_residual_m2"]), Decimal("0.01"))
        self.assertEqual(Decimal(report["area_residuals_m2_by_municipality_ward"]["01002"]), Decimal("-0.02"))
        self.assertEqual(Decimal(report["area_residuals_m2_by_prefecture"]["01"]), Decimal("-0.02"))
        self.assertEqual(Decimal(report["population_residuals_by_municipality_ward"]["01002"]), Decimal(0))

    def test_larger_control_detects_accumulated_rounding(self):
        owners = {"010010001": Decimal("55.01"), "010010002": Decimal("45.01")}
        with self.assertRaisesRegex(ValueError, "01001 population control: residual"):
            reconcile_controls(owners, {"01001": 100}, 5, Decimal("0.01"))

    def test_summary_reconciles_cells_clock_and_share(self):
        original = deepcopy(self.cells)
        for field, invalid, message in (
            ("clock", "UTC", "unexpected prefecture or clock"),
            ("population_share", "0.2025", "share: residual"),
            ("latitude", "44.25", "positive prefecture cells: 1 missing and 1 unexpected"),
        ):
            with self.subTest(field=field):
                self.cells = deepcopy(original)
                self.cells[0][field] = invalid
                with self.assertRaisesRegex(ValueError, message):
                    self.verify()


if __name__ == "__main__":
    unittest.main()
