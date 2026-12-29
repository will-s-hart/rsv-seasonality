"""Small overlays for the resident-weight data staging."""

import csv
from importlib.util import find_spec
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest


HAS_GEOSPATIAL_LIBRARIES = all(find_spec(name) is not None for name in ("numpy", "rasterio", "shapely", "tzdata"))
if HAS_GEOSPATIAL_LIBRARIES:
    import numpy as np
    from rasterio.io import MemoryFile
    from rasterio.transform import from_origin
    from shapely.geometry import box

    from stage_m9_weather_weights import (
        COVERAGE,
        WEIGHTS,
        Polygons,
        build_weights,
        era5_quarter_degrees,
        write_outputs,
    )


@unittest.skipUnless(HAS_GEOSPATIAL_LIBRARIES, "install requirements-m9-weather-weights.txt")
class WeatherWeightsTest(unittest.TestCase):
    def test_grid_centres_wrap_and_resolve_edge_ties(self):
        coordinates = np.array([-179.99, 179.99, -180.125, -179.875, -0.125, 0.124, 0.125, 179.875])
        latitude, longitude = era5_quarter_degrees(coordinates, coordinates / 2)
        self.assertEqual(longitude.tolist(), [-720, -720, -720, -719, 0, 0, 1, -720])
        self.assertEqual(latitude.tolist(), [-360, 360, -360, -360, 0, 0, 0, 360])

    def test_residents_keep_their_clock_within_one_cell(self):
        admin = Polygons({"JP-01": box(0, 0, 0.23, 0.10), "US-01": box(0.235, 0, 0.81, 0.10)})
        clocks = Polygons({
            "America/Chicago": box(0.23, 0, 0.30, 0.10),
            "America/New_York": box(0.30, 0, 0.61, 0.10),
        })
        population = np.array([[5, 0, 2, 3, 4, -9999, 7, 11, 13, 17]], dtype="float64")
        with MemoryFile() as memory, memory.open(
            driver="GTiff", height=1, width=10, count=1, dtype=population.dtype,
            nodata=-9999, transform=from_origin(0, 0.10, 0.10, 0.10), crs="EPSG:4326",
        ) as raster:
            raster.write(population, 1)
            weights, pixel_counts, edge, nearest = build_weights(raster, admin, clocks)

        self.assertEqual(weights, {
            ("JP-01", 0.0, 0.0, "Asia/Tokyo"): 5,
            ("US-01", 0.0, 0.25, "America/Chicago"): 2,
            ("US-01", 0.0, 0.25, "America/New_York"): 3,
            ("US-01", 0.0, 0.5, "America/New_York"): 4,
            ("US-01", 0.0, 0.75, "America/New_York"): 7,
            ("US-01", 0.0, 0.75, ""): 24,
        })
        code = admin.code["US-01"]
        self.assertEqual(pixel_counts[code], 6)
        self.assertEqual(edge[code], 13)
        self.assertEqual(nearest[code], 7)

        with TemporaryDirectory() as temporary:
            directory = Path(temporary)
            write_outputs(directory, weights, admin, pixel_counts, edge, nearest)
            with (directory / WEIGHTS).open(newline="") as stream:
                us = [row for row in csv.DictReader(stream) if row["weather_id"] == "US-01"]
            with (directory / COVERAGE).open(newline="") as stream:
                coverage = {row["weather_id"]: row for row in csv.DictReader(stream)}
        self.assertAlmostEqual(sum(float(row["population_share"]) for row in us), 1)
        self.assertAlmostEqual(sum(float(row["population_share"]) for row in us if row["time_zone"]), 0.4)
        self.assertEqual(float(coverage["US-01"]["unassigned_clock_residents"]), 24)

    def test_equidistant_different_clocks_are_unassigned(self):
        clocks = Polygons({"west": box(-1, -1, -0.03125, 1), "east": box(0.03125, -1, 1, 1)})
        self.assertEqual(clocks.nearest(np.array([0.0]), np.array([0.0])).tolist(), [0])


if __name__ == "__main__":
    unittest.main()
