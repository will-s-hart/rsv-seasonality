# RSV-NET weekly and monthly season boundaries

9 December 2026 · Starting main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

Two archived CDC methods pages give **1 October–30 April** as the recurring RSV-NET collection season. The October 2022 page also says collections sometimes extend into additional months. Both pages list hospital admission date among collected fields. The May capture describes a network of 75 counties and monthly rate updates. The October capture describes 58 counties and weekly dashboard updates, with rates estimated on both calendars. These descriptions refer to their respective editions. The 2018–19 site and age denominators still require their historical rosters. [14 May 2022 capture, reviewed 27 December 2021](https://web.archive.org/web/20220514110146id_/https://www.cdc.gov/rsv/research/rsv-net.html) · [26 October 2022 capture, reviewed 25 October 2022](https://web.archive.org/web/20221026190452id_/https://www.cdc.gov/rsv/research/rsv-net/overview-methods.html) · [Historical catchment evidence](../notes/audits/rsvnet-historical-catchment.md)

## What the release dates establish

The dedicated release contains 5,646 populated keys across 98 season–site–age series spanning 2016–17 through 2025–26. The May label appears in every checked series in all four seasons from 2016–17 through 2019–20. Across the ten seasons, every monthly label occurs among the months of its series’ Saturday labels. The reverse mapping fails in three seasons. In each of those seasons all 12 site–age series carry a final Saturday in the following October and end their monthly series in September. Thus the month of a Saturday label cannot serve as a universal monthly assignment rule for this release. [CDC release and date fields](https://data.cdc.gov/api/views/29hc-w46k)

| Season | Site–age series | Published weekly range | Published monthly range |
| --- | ---: | --- | --- |
| 2016–17 | 1 | 8 Oct 2016–6 May 2017 | Oct 2016–May 2017 |
| 2017–18 | 1 | 7 Oct 2017–5 May 2018 | Oct 2017–May 2018 |
| 2018–19 | 12 | 6 Oct 2018–4 May 2019 | Oct 2018–May 2019 |
| 2019–20 | 12 | 5 Oct 2019–2 May 2020 | Oct 2019–May 2020 |
| 2020–21 | 12 | 3 Oct 2020–2 Oct 2021 | Oct 2020–Sep 2021 |
| 2021–22 | 12 | 9 Oct 2021–1 Oct 2022 | Oct 2021–Sep 2022 |
| 2022–23 | 12 | 8 Oct 2022–30 Sep 2023 | Oct 2022–Sep 2023 |
| 2023–24 | 12 | 7 Oct 2023–28 Sep 2024 | Oct 2023–Sep 2024 |
| 2024–25 | 12 | 5 Oct 2024–27 Sep 2025 | Oct 2024–Sep 2025 |
| 2025–26 | 12 | 4 Oct 2025–3 Oct 2026 | Oct 2025–Sep 2026 |

The CDC week log identifies 6 October 2018 as MMWR week 40 and 4 May 2019 as MMWR week 18. The usual Sunday–Saturday intervals are 30 September–6 October and 28 April–4 May. Their intersections with the nominal collection season contain six and three days, respectively. The actual contributing days and any extension require provider confirmation. The weekly calendar also overlaps September 2018, which has no matching monthly label. The prespecified protocol uses the 29 complete weeks between these edges, ending 13 October 2018 through 27 April 2019. [CDC week-ending log](https://ndc.services.cdc.gov/wp-content/uploads/2021/02/W2018-19.pdf) · [CDC week rules](https://ndc.services.cdc.gov/wp-content/uploads/2021/02/MMWR_Week_overview.pdf) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

Will can ask RESP-NET for the assignment date field and the calendar days eligible for the 6 October and 4 May weekly keys and the May 2019 monthly key at each of the three sites. The two informative comparisons are the May 2020 monthly key, which accompanies the week ending 2 May, and the missing October 2021 monthly key in 2020–21, which has a week ending 2 October. Ask whether a calendar-month or surveillance-month definition, season clipping, or an extension accounts for these labels and whether the rule differs by site or age. A date-field definition and coverage calendar suffice for this check. [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Verification

Two ordered CDC requests returned identical bytes, SHA-256 `94fdb21278afaa52bca68789e77220a597e0d4963048fcef677c349dcec69d6d`. An independently ordered projection matched all 4,574 weekly keys and 1,072 monthly keys. Each key had one record and one populated estimate field. A separate SQLite comparison reproduced the 36 unmatched weekly-end months and zero unmatched monthly labels. The returned projections contain labels and presence counts. The CDC catalogue reported its 3 December 2026 18:44:08 UTC row update. [CDC catalogue](https://data.cdc.gov/api/views/29hc-w46k)

The two archived methods pages had the requested capture timestamps in their response headers. The May payload was gzip-compressed and the October payload was uncompressed. Their original payloads matched the archive index digests `RNH4P47PUKP2ORZPRWJQUYM6G56IELPI` and `RMS3DBVZLYQQXCSY5YEPEAMZDZ2UFEPA`. The independently retrieved decoded body SHA-256 digests were `65180a49500c716cfdcfa3ccecef181a4ebb88ac1c179a293caf1a52f8d85d4c` and `573fdfb9c9afbecf462ea20414d5d87e9ed84d5f17dee61f845bb5c37a37405b`, respectively. The CDC week log digest was `96b228cd68c0e61dfdc06db478833deb281c16e40023aa5ebd2734fc3065b23f`.

```sh
mkdir -p data/raw/rsvnet
fields=season,state,age_category,data_type,date_type,date
filter="season in('2016-17','2017-18','2018-19','2019-20','2020-21','2021-22','2022-23','2023-24','2024-25','2025-26') AND state in('CT','MI','MN') AND rate_type='Observed' AND estimate_type='Rate per 100,000' AND ((data_type='Weekly Rate' AND date_type='Week Ending Date' AND race='All' AND sex='All' AND age_category in('All','≥18 years (Adults)','0-17 years (Children)','0-4 years')) OR (data_type='Monthly Rate' AND date_type='Year and Month' AND race='All Race/Ethnicities' AND sex='All Sexes' AND age_category in('All Ages','≥18 years (Adults)','0-17 years (Children)','0-4 years')))"
curl -fsSL --get 'https://data.cdc.gov/resource/29hc-w46k.csv' \
    --data-urlencode "\$select=$fields,count(*) as records,count(estimate) as populated" \
    --data-urlencode "\$where=$filter" --data-urlencode "\$group=$fields" \
    --data-urlencode "\$order=$fields" --data-urlencode '$limit=10000' \
    -o data/raw/rsvnet/calendar-labels.csv
sha256sum data/raw/rsvnet/calendar-labels.csv
```

```python
import csv
from collections import Counter, defaultdict
from datetime import date, datetime, timedelta
from pathlib import Path

weekly, monthly = defaultdict(set), defaultdict(set)
with Path('data/raw/rsvnet/calendar-labels.csv').open(encoding='utf-8', newline='') as capture:
    for row in csv.DictReader(capture):
        assert row['records'] == row['populated'] == '1'
        age = 'All' if row['age_category'] == 'All Ages' else row['age_category']
        key = row['season'], row['state'], age
        if row['data_type'] == 'Weekly Rate':
            assert row['date_type'] == 'Week Ending Date'
            label = date.fromisoformat(row['date'])
            assert label not in weekly[key]
            weekly[key].add(label)
        else:
            assert row['data_type'] == 'Monthly Rate' and row['date_type'] == 'Year and Month'
            label = datetime.strptime(row['date'], '%b %Y').strftime('%Y-%m')
            assert label not in monthly[key]
            monthly[key].add(label)

assert weekly.keys() == monthly.keys() and len(weekly) == 98
assert sum(map(len, weekly.values())) == 4574 and sum(map(len, monthly.values())) == 1072
extra = Counter()
for key, weeks in sorted(weekly.items()):
    first, last = min(weeks), max(weeks)
    assert first.weekday() == 5 and weeks == {first + timedelta(weeks=i) for i in range(len(weeks))}
    ends = {week.isoformat()[:7] for week in weeks}
    assert monthly[key] <= ends
    extra.update((key[0], month) for month in ends - monthly[key])
    print(*key, len(weeks), first, last, min(monthly[key]), max(monthly[key]))
assert extra == {('2020-21', '2021-10'): 12, ('2021-22', '2022-10'): 12, ('2025-26', '2026-10'): 12}
print(extra)
```
