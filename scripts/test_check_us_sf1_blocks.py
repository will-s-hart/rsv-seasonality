import io
import unittest
from zipfile import ZipFile

from check_us_sf1_blocks import read_population


def geography_row(level, record, population, block="    "):
    row = bytearray(b" " * 327)
    row[:13] = f"SF1ST CT{level}00".encode()
    row[18:25] = f"{record:07}".encode()
    row[27:32] = b"09001" if level != "040" else b"09   "
    row[54:60] = b"000101"
    row[61:65] = block.encode()
    row[318:327] = f"{population:9}".encode()
    return bytes(row) + b"\n"


class SF1BlockTests(unittest.TestCase):
    def read_fixture(self, second_block="0002", second_block_count=0, second_block_record=4):
        geography = b"".join([
            geography_row("040", 1, 3),
            geography_row("050", 2, 3),
            geography_row("101", 3, 3, "0001"),
            geography_row("101", 4, 0, second_block),
        ])
        population = "".join([
            "SF1ST,CT,000,01,0000001,3\n",
            "SF1ST,CT,000,01,0000002,3\n",
            "SF1ST,CT,000,01,0000003,3\n",
            f"SF1ST,CT,000,01,{second_block_record:07},{second_block_count}\n",
        ])
        buffer = io.BytesIO()
        with ZipFile(buffer, "w") as archive:
            archive.writestr("ctgeo2010.sf1", geography)
            archive.writestr("ct000012010.sf1", population)
        with ZipFile(buffer) as archive:
            return read_population(archive, "ctgeo2010.sf1", "ct000012010.sf1", b"09")

    def test_preserves_zero_population_blocks_and_leading_zero_counties(self):
        self.assertEqual(self.read_fixture(), (2, {"09001": 3}, 3))

    def test_rejects_disagreement_between_block_sources(self):
        with self.assertRaisesRegex(ValueError, "POP100 and P001001 differ"):
            self.read_fixture(second_block_count=1)
        with self.assertRaisesRegex(ValueError, "segment 01 key mismatch"):
            self.read_fixture(second_block_record=5)

    def test_rejects_duplicate_block_geoids(self):
        with self.assertRaisesRegex(ValueError, "invalid or duplicate block 090010001010001"):
            self.read_fixture(second_block="0001")
