# Region 2 outpatient and influenza laboratory coverage in FluView

11 December 2026 · Starting GitHub main `50b69589de74d9ca2143550a1480ca4233565767` · [Region 2 decision #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

CDC FluView publishes positive outpatient visit totals for the U.S. Virgin Islands in 364 of 365 MMWR week labels in 2013–2019. The series totals 213,187 visits. The remaining week, 2015 W08, has zero providers and zero visits. The influenza laboratory exports have zero specimens in all 144 Virgin Islands combined-lab weeks through 2015 W39, then `X` in all 221 clinical-lab weeks. Each of five public-health-lab season totals is also `X`. Keep the outpatient visits, numeric laboratory zeros and unavailable laboratory values distinct when interpreting territorial coverage. [CDC surveillance definitions](https://www.cdc.gov/fluview/overview/index.html) · [FluView public download](https://gis.cdc.gov/grasp/fluview/fluportaldashboard.html)

| Jurisdiction | Public FluView stream | Unit and range | Positive denominator | Numeric zero | `X` | Sum of numeric denominators |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| U.S. Virgin Islands | ILINet outpatient | Weeks, 2013 W01–2019 W52 | 364 | 1 | 0 | 213,187 |
| Puerto Rico | ILINet outpatient | Weeks, 2013 W01–2019 W52 | 324 | 2 | 0 | 1,061,347 |
| U.S. Virgin Islands | Combined influenza laboratories | Weeks, 2013 W01–2015 W39 | 0 | 144 | 0 | 0 |
| Puerto Rico | Combined influenza laboratories | Weeks, 2013 W01–2015 W39 | 126 | 0 | 18 | 2,294 |
| U.S. Virgin Islands | Clinical influenza laboratories | Weeks, 2015 W40–2019 W52 | 0 | 0 | 221 | — |
| Puerto Rico | Clinical influenza laboratories | Weeks, 2015 W40–2019 W52 | 0 | 169 | 52 | 0 |
| U.S. Virgin Islands | Public-health influenza laboratories | Seasons, 2015–16 through 2019–20 | 0 | 0 | 5 | — |
| Puerto Rico | Public-health influenza laboratories | Seasons, 2015–16 through 2019–20 | 5 | 0 | 0 | 4,439 |

The Puerto Rico outpatient download omits the first 39 week labels of 2013. Its first published row is 2013 W40. The outpatient denominator counts all visits reported by participating providers. The influenza denominator counts specimens tested in the named laboratory stream. CDC's download headers date the split between combined and separate public-health and clinical laboratories to the 2015–16 season. This download gives public-health totals by full season, including 2019–20. The weekly comparisons use the published MMWR labels. [CDC laboratory and outpatient methods](https://www.cdc.gov/fluview/overview/index.html)

The same download gives New York positive specimen totals in all 144 combined and 221 clinical weeks. New Jersey has `X` in both weekly laboratory streams, and positive public-health totals in all five seasons. These controls show why visibility in one stream supplies limited evidence about a jurisdiction’s reporting in another. In August 2017, the Virgin Islands Department of Health described earlier off-island routing for high-complexity specimens and dated its CDC laboratory-capacity partnership to 2015. The announcement concerns public-health capacity in the context of Zika, dengue and chikungunya. The RSV submission footprint still depends on the reporting-laboratory and specimen-origin records. [Territorial Department of Health release](https://doh.vi.gov/new-lab-equipment-improves-disease-detection-in-u-s-virgin-islands/) · [Historical RSV roster audit](2026-12-09_will_nrevss_region2_historical_rosters.md) · [Puerto Rico SEDSS evidence](2026-12-10_will_puerto_rico_sedss_reporting_scope.md)

Will can ask CDC RSV NREVSS which 2013–2019 week and assay submissions include results from USVI or Puerto Rico specimens, including referrals to out-of-territory laboratories. The request should distinguish testing location, specimen origin and assigned reporting region. Ask for the partner laboratory IDs and paired tests and detections, or explicit confirmation of zero contributions where appropriate. Torkel can use the verified footprint to assess a later Region 2 sensitivity alongside the separate demographic controls. [Current geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083) · [Territorial natality coverage](../notes/audits/territorial-natality-2013-2019.md)

## Source verification

I retrieved the public FluView metadata and two CDC downloads on 11 December 2026. Repeating both downloads gave byte-identical CSV members. The metadata identifies New York City, the Virgin Islands, Puerto Rico, New York and New Jersey as selectors 58, 56, 55, 33 and 31. It names all five in the Region 2 grouping. Python and a separate SQLite aggregation agreed on all 20 jurisdiction-by-stream summaries. The USVI press release date and article body agreed in the individual and slug-filtered WordPress records. [Public selector metadata](https://gis.cdc.gov/flu2/GetPhase02InitApp?appVersion=Public) · [USVI article record](https://doh.vi.gov/wp-json/wp/v2/posts/890)

Julia 1.11.2 package setup, all 265 Python fixtures, relative links and Git whitespace checks passed.

| CDC member or source | SHA-256 |
| --- | --- |
| `ILINet.csv` | `3da10ba95823293716baf2b9512e11d8884e943ac9d23292cc321b9da9f5af35` |
| `ICL_NREVSS_Combined_prior_to_2015_16.csv` | `db90550b9b193be5c91ccb29454e44b57bfde485c288d1e64dad453829a0d93f` |
| `ICL_NREVSS_Clinical_Labs.csv` | `d938c44d7aa98c44a79164fc93b4f871349ce0ec31f556f372fbd827a05ce9b5` |
| `ICL_NREVSS_Public_Health_Labs.csv` | `72d32286c815c60c193217383d9d3dc005940d830bba1cb90944db8999a1b394` |
| FluView selector metadata response | `5d6f814836197fe4cd4593aacae30204fd43c16e7f4a1a421398a03194b483a4` |
| USVI Department of Health article JSON | `f3769792cd5b07f08afe7797df59fa868521b69f50daf9c148266adf4882c579` |

Replay the public dashboard download using the state-level selector `RegionTypeId=5`, `AppVersion=Public`, the five selector IDs above and season IDs 52–60 (2012–13 through 2020–21). Request `ILINet` as data source 1 and `WHO_NREVSS` as data source 0 in separate downloads. This uses the dashboard’s public download service at `https://gis.cdc.gov/flu2/PostPhase02DataDownload`. ZIP timestamps can vary. Verify the CSV member digests, skip each member’s introductory line and parse the CSV header. Use `TOTAL PATIENTS` for ILINet and `TOTAL SPECIMENS` for the other streams. Count numeric zeros and `X` separately. Filter weekly data to MMWR year labels 2013–2019 and the public-health data to the five named full seasons. [FluView dashboard](https://gis.cdc.gov/grasp/fluview/fluportaldashboard.html)

```python
import json
import urllib.request
from pathlib import Path

def options(ids):
    return [{"ID": value, "Name": str(value)} for value in ids]

for name, source_id in (("ILINet", 1), ("WHO_NREVSS", 0)):
    payload = {
        "AppVersion": "Public",
        "DatasourceDT": [{"ID": source_id, "Name": name}],
        "RegionTypeId": 5,
        "SubRegionsDT": options([58, 56, 55, 33, 31]),
        "SeasonsDT": options(range(52, 61)),
    }
    req = urllib.request.Request(
        "https://gis.cdc.gov/flu2/PostPhase02DataDownload",
        data=json.dumps(payload).encode(),
        headers={
            "Content-Type": "application/json",
            "Origin": "https://gis.cdc.gov",
            "Referer": "https://gis.cdc.gov/grasp/fluview/fluportaldashboard.html",
        },
    )
    with urllib.request.urlopen(req, timeout=35) as response:
        Path(f"{name}.zip").write_bytes(response.read())
```

The exports stay in the local audit directory. The retrospective RSV inputs still use the verified Regions 1 and 5 panel. [First pilot inputs](../notes/modelling-methodology.md#first-pilot-inputs)
