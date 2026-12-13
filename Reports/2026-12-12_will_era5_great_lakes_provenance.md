# Great Lakes ERA5 provenance in the Region 5 pilot

12 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/aeacdf939ce6b5cc037a18b44d4f3e34c0f91033) · [Weather provenance #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

ECMWF’s December 2019 and current ERA5 documentation give the same warning for the Great Lakes before 2014. Sea surface temperature was unavailable to the lake model’s nudging, leaving 2 m air temperature too cold in winter and too warm in summer. The archived C3S bulletin describes the 1979–2013 production issue and a specific-humidity dry anomaly. For its monthly summaries C3S adjusted temperature using the 1981–2010 ERA-Interim minus ERA5 climatology difference and treated specific humidity similarly. The project uses the hourly final ERA5 snapshot and calculates specific humidity from dewpoint and surface pressure. A corrected hourly release and affected-cell mask for that snapshot remain unverified. [December 2019 ECMWF documentation](https://confluence.ecmwf.int/pages/viewpage.action?pageId=165338559#ERA5datadocumentation-Knownissues) · [Current ECMWF known issues](https://confluence.ecmwf.int/spaces/CKB/pages/76414402/ERA5+data+documentation#ERA5:datadocumentation-Knownissues) · [Archived C3S bulletin](https://web.archive.org/web/20191213231201id_/https://climate.copernicus.eu/era5-new-dataset-monthly-climate-bulletin) · [Pilot source pin](../data/analysis-inputs.toml)

| Shoreline | Region 5 nominal cells with positive-area contact (clock rows) | Residents in contact cells | Centres inside a polygon (clock rows) | Residents in centre cells |
| --- | ---: | ---: | ---: | ---: |
| EPA | 212 (216) | 9,966,852 (19.27%) | 108 (110) | 2,211,447 (4.28%) |
| Great Lakes Commission | 214 (218) | 10,064,030 (19.46%) | 107 (109) | 2,205,930 (4.26%) |

The denominator is the 51,725,489 residents allocated to Region 5 in the 2010 weights. EPA’s geometry was built in 2014 from US and Canadian hydrography. The Great Lakes Commission’s low-resolution outline is a cartographic product of unknown original source scale. Both intersected zero retained Region 1 cells. Both products contained self-intersecting rings. GDAL MakeValid gave the table above. Repeating the check with a zero-width buffer gave the same contact totals, with 116 EPA centres and 2,253,635 residents (4.36%) under that repair. The results record shoreline contact for nominal delivery-grid cells. The actual ERA5 model issue on the native grid and its effect on delivered land and shoreline weather remain unverified. [EPA layer](https://services.arcgis.com/cJ9YHowT8TU7DUyn/arcgis/rest/services/Great_Lakes_MAP_ALL__5/FeatureServer) · [Great Lakes Commission metadata](https://www.arcgis.com/home/item.html?id=d87347457bc84e5c985db9e904b66b10) · [Pinned residents and clocks](../data/pilots/us-era5-cells/)

The known issue overlaps the pilot’s opening days in December 2012 and all of 2013. Torkel can seek the native lake nudging mask and an hourly comparison on the retained cells spanning those dates. Will can then assess the implications for the early Region 5 comparisons. [Native weather dates](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel) · [Training issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

## Reproduction

Verify the archived C3S SHA-256 `656ef63efebcf910726fa4f8674e10a6b4eeae1f6dc4f4069d768303c8faa1a2`. The Great Lakes paragraph in the two ECMWF documentation versions has normalized SHA-256 `a2abd32cb160ad030d542b53bc92fa4bdff0fc5889eddc132f5ee885095312a1`. The file `retained-cells.csv` matched `caf6ee3abf6011c29676bcd5830bb7e3957d90015da5f029ebd037dfed1720a0` and reconciled to 2,122 unique cell–clock rows. The EPA and GLC GeoJSON SHA-256 values were `2145a6c316f199b12a622f17ffe19ddc118596145e9031cfa8ca1fd98eb1a39d` and `3c68eae8a9c08ae865a0fe53f71f05917e175dd79c24c37a1071d20bb16a4a91`, respectively. With GDAL 3.10.3, retain the polygonal pieces after MakeValid. For each grid centre compare a WGS84 point against the water polygons with Contains and a ±0.125° box with positive intersection area. Count distinct centres and sum each matching clock row’s allocated residents once. Repeat with Buffer(0) to check repair sensitivity. [EPA GeoJSON](https://services.arcgis.com/cJ9YHowT8TU7DUyn/arcgis/rest/services/Great_Lakes_MAP_ALL__5/FeatureServer/0/query?where=1%3D1&f=geojson&outSR=4326&outFields=OBJECTID&returnGeometry=true&orderByFields=OBJECTID) · [GLC GeoJSON](https://services7.arcgis.com/Tk0IbKIKhaoYn5sa/arcgis/rest/services/MainLakes/FeatureServer/0/query?where=1%3D1&f=geojson&outSR=4326&outFields=OBJECTID&returnGeometry=true&orderByFields=OBJECTID)

```sh
python3 -B - data/pilots/us-era5-cells/retained-cells.csv "$EPA_GEOJSON" "$GLC_GEOJSON" <<'PY'
import csv
from functools import lru_cache
import sys
from osgeo import ogr

ogr.UseExceptions()

def parts(geometry):
    if geometry.GetGeometryName() == "POLYGON":
        yield geometry
    elif geometry.GetGeometryName() in ("MULTIPOLYGON", "GEOMETRYCOLLECTION"):
        for component in geometry:
            yield from parts(component)

with open(sys.argv[1], newline="") as source:
    rows = [(r["hhs_region"], r["time_zone"], float(r["longitude"]),
             float(r["latitude"]), int(r["allocated_residents"]))
            for r in csv.DictReader(source)]
assert len(rows) == len({row[:4] for row in rows}) == 2122

for path in sys.argv[2:]:
    dataset = ogr.Open(path)
    polygons = []
    for feature in dataset.GetLayer():
        geometry = feature.GetGeometryRef().Clone()
        if not geometry.IsValid():
            geometry = geometry.MakeValid()
        polygons.extend((part.GetEnvelope(), part.Clone()) for part in parts(geometry))

    @lru_cache(maxsize=None)
    def classify(x, y):
        west, east = x - 0.125, x + 0.125
        south, north = y - 0.125, y + 0.125
        point = ogr.CreateGeometryFromWkt(f"POINT ({x} {y})")
        square = ogr.CreateGeometryFromWkt(
            f"POLYGON (({west} {south}, {east} {south}, {east} {north}, "
            f"{west} {north}, {west} {south}))")
        centre, contact = False, False
        for (left, right, bottom, top), polygon in polygons:
            if right <= west or left >= east or top <= south or bottom >= north:
                continue
            centre = centre or polygon.Contains(point)
            if not contact and polygon.Intersects(square):
                overlap = polygon.Intersection(square)
                contact = overlap.GetDimension() == 2 and overlap.GetArea() > 0
        return centre, contact

    for region in ("1", "5"):
        selected = [row for row in rows if row[0] == region]
        for index, name in enumerate(("centre", "contact")):
            matches = [(x, y, count) for _, _, x, y, count in selected if classify(x, y)[index]]
            print(region, name, len({(x, y) for x, y, _ in matches}),
                  len(matches), sum(count for _, _, count in matches))
PY
```
