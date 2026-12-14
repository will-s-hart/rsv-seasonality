# Which CDC release supports the RSV-NET winter comparison?

9 December 2026 · Starting main `cc793aa23854900812343f364c732eb87a81f95e` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Use the dedicated **RSV-NET Rates and Clinical Data** release `29hc-w46k` for the four-age comparison. It carries 31 weekly keys each for all ages, adults, ages 0–17 and ages 0–4 in Connecticut, Michigan and Minnesota. The combined **RESP-NET Rates and Clinical Data** release `kvib-3txy` carries one age label, `Overall`, for each of the same 31 dates at each site. After matching the state names and all-age labels, all 93 published site-week keys agree. The complete-winter rule retains 29 dates, giving 348 keys in the dedicated release and 87 in the combined release. The queries returned grouped keys, presence counts and platform timestamps. [Dedicated catalogue](https://data.cdc.gov/api/views/29hc-w46k) · [Combined catalogue](https://data.cdc.gov/api/views/kvib-3txy) · [Prespecified comparison](../notes/audits/rsvnet-common-winter-protocol.md)

| CDC release | Series checked | Published keys with a populated estimate | Socrata row creation and update, UTC | Catalogue row update, UTC |
| --- | --- | ---: | --- | --- |
| `29hc-w46k` | Weekly, four ages × three sites | 372 | 3 Dec 2026 18:41:55.381 | 3 Dec 2026 18:44:08 |
| `29hc-w46k` | Monthly, four ages × three sites | 96 | 3 Dec 2026 18:41:55.381 | 3 Dec 2026 18:44:08 |
| `kvib-3txy` | Weekly, `Overall` × three sites | 93 | 4 Dec 2026 14:41:26.638 | 4 Dec 2026 14:42:33 |

The current platform timestamps establish the ingestion vintages available on 9 December. The date of first release for each historical hospitalization rate and subsequent revisions require separate evidence.

## What the edge labels establish

Both weekly releases label the first and last weeks 6 October 2018 and 4 May 2019. The dedicated release also supplies eight populated monthly labels per series, from October 2018 through May 2019. Its monthly all-age label is `All Ages`, with race `All Race/Ethnicities` and sex `All Sexes`. The weekly counterparts use `All` for those three fields.

The 2022 federal RSV-NET abstract defines surveillance as October–April for 2018–19 and 2019–20 and gives a 75-county footprint across 12 states for the study platform. A later CDC paper gives season-specific totals of 65 counties or equivalents in 2018–19 and 72 in 2019–20 for its pediatric analysis. Each count belongs to its stated study scope. The May label could include a partial week or follow a reporting assignment. The published keys alone leave the actual contributing admission days and federal site–season–age county rosters unresolved. [2022 methods abstract](https://pmc.ncbi.nlm.nih.gov/articles/PMC9752662/) · [CDC pediatric methods](https://www.cdc.gov/mmwr/volumes/74/wr/mm7416a1.htm) · [Existing county controls](../notes/audits/rsvnet-historical-catchment.md)

Will can ask RESP-NET which admission dates feed the 6 October and 4 May weeks, how the May monthly label is calculated, and which county roster, effective dates and age-specific population years apply to each dedicated series. The frozen timing comparison can use the 29 complete October–April weeks after recording the dedicated rate extract’s digest, catalogue update and locked protocol ref. [RSV-NET methods](https://www.cdc.gov/rsv/php/surveillance/rsv-net.html) · [Scoring inputs](../notes/audits/rsvnet-common-winter-protocol.md#run-the-prescribed-comparison-after-the-freeze)

## Reproduce the key-only check

Two downloads of each grouped projection on 9 December were identical byte for byte. The [earlier study’s full-text XML](https://www.ebi.ac.uk/europepmc/webservices/rest/PMC9752662/fullTextXML) had SHA-256 `8d524719d11fc9b5479fb596f69d420c4521af31e23383ace0f97069a467c597`.

| Source capture | SHA-256 |
| --- | --- |
| `29hc-w46k` grouped CSV | `f62fe3ab60080e7beb22b9ee8863de6c53e9dbbececec476fce1f839137c9848` |
| `kvib-3txy` grouped CSV | `d0803f14f437c1bfd6732590f98ff3ce282e5f20528d4434f4b690b7667a687c` |
| `29hc-w46k` catalogue JSON | `0a3f628574e4066d5cd88c8052ac1c02ffd67bb883ae4a0de22568394d35a8ac` |
| `kvib-3txy` catalogue JSON | `80fc3bd76431633d3c26be52dd74b42fc7a1b405ae0f13e5e97e6a027f37428d` |

```sh
mkdir -p data/raw/rsvnet
dedicated="state in('CT','MI','MN') AND ((data_type='Weekly Rate' AND race='All' AND sex='All' AND age_category in('All','≥18 years (Adults)','0-17 years (Children)','0-4 years')) OR (data_type='Monthly Rate' AND race='All Race/Ethnicities' AND sex='All Sexes' AND age_category in('All Ages','≥18 years (Adults)','0-17 years (Children)','0-4 years')))"
combined="state in('Connecticut','Michigan','Minnesota') AND surveillance_network='RSV-NET' AND data_type in('Weekly Rate','Monthly Rate') AND ((race='All' AND sex='All') OR (race='All Race/Ethnicities' AND sex='All Sexes'))"
for id in 29hc-w46k kvib-3txy; do
    predicate="$dedicated"
    if [ "$id" = kvib-3txy ]; then predicate="$combined"; fi
    curl -fsSL "https://data.cdc.gov/api/views/$id" -o "data/raw/rsvnet/$id.json" || exit 1
    curl -fsSL --get "https://data.cdc.gov/resource/$id.csv" \
        --data-urlencode '$select=state,age_category,data_type,date_type,date,count(*) as records,count(estimate) as populated,min(:created_at) as created_min,max(:created_at) as created_max,min(:updated_at) as updated_min,max(:updated_at) as updated_max' \
        --data-urlencode "\$where=season='2018-19' AND rate_type='Observed' AND estimate_type='Rate per 100,000' AND ($predicate)" \
        --data-urlencode '$group=state,age_category,data_type,date_type,date' \
        --data-urlencode '$order=state,age_category,data_type,date_type,date' \
        --data-urlencode '$limit=1000' -o "data/raw/rsvnet/$id.csv" || exit 1
done
sha256sum data/raw/rsvnet/{29hc-w46k,kvib-3txy}.{csv,json}
```

```python
import csv
from datetime import date, timedelta
from itertools import product
from pathlib import Path

def read_keys(dataset, stamp):
    with Path(f"data/raw/rsvnet/{dataset}.csv").open(encoding="utf-8", newline="") as source:
        rows = list(csv.DictReader(source))
    assert all(row["records"] == row["populated"] == "1" for row in rows)
    stamp_fields = ("created_min", "created_max", "updated_min", "updated_max")
    assert all(row[field] == stamp for row, field in product(rows, stamp_fields))
    fields = ("state", "age_category", "data_type", "date_type", "date")
    keys = {tuple(row[field] for field in fields) for row in rows}
    assert len(keys) == len(rows)
    return keys

weekly_labels = {(date(2018, 10, 6) + timedelta(weeks=i)).isoformat() for i in range(31)}
monthly_labels = {"Oct 2018", "Nov 2018", "Dec 2018", "Jan 2019",
                  "Feb 2019", "Mar 2019", "Apr 2019", "May 2019"}
states = {"Connecticut": "CT", "Michigan": "MI", "Minnesota": "MN"}
ages = {"≥18 years (Adults)", "0-17 years (Children)", "0-4 years"}
weekly = set(product(states.values(), ages | {"All"}, ["Weekly Rate"],
                     ["Week Ending Date"], weekly_labels))
monthly = set(product(states.values(), ages | {"All Ages"}, ["Monthly Rate"],
                      ["Year and Month"], monthly_labels))
assert read_keys("29hc-w46k", "2026-12-03T18:41:55.381Z") == weekly | monthly
combined = read_keys("kvib-3txy", "2026-12-04T14:41:26.638Z")
assert combined == set(product(states, ["Overall"], ["Weekly Rate"],
                              ["Week Ending Date"], weekly_labels))
assert {(states[site], label) for site, _, _, _, label in combined} == {
    (site, label) for site, age, _, _, label in weekly if age == "All"
}
complete = weekly_labels - {"2018-10-06", "2019-05-04"}
assert sum(key[-1] in complete for key in weekly) == 348
assert sum(key[-1] in complete for key in combined) == 87
```
