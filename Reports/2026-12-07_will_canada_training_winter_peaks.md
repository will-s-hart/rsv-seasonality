# Ontario and Quebec timing across three training winters

7 December 2026 · Starting main `5600c1d1427bbc2730e5c0a576cb0aacd0a58d07` · [Canadian comparator qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The two earlier winters had wider pooled peak separation than 2015–2016, when all four peaks coincided. On matched observed weeks, Ontario and Quebec both peaked on 1 March 2014, one week after US Region 5 and three weeks after US Region 1. In 2014–2015 the pooled Ontario and Quebec peaks differed by seven weeks. Both provinces remain candidates for reporting review. The comparison describes reported test positivity and leaves diagnostic eligibility and exposure geography unresolved. [Earlier one-winter comparison](2026-12-06_will_canada_rvdss_winter_timing.md) · [Provincial coverage](../notes/audits/canada-rvdss-native-week-support.md)

| Training winter | Common weeks and complete three-week centres | Ontario weekly / pooled peak | Quebec weekly / pooled peak | Region 1 weekly / pooled peak | Region 5 weekly / pooled peak |
| --- | --- | --- | --- | --- | --- |
| 2013–2014 | 27 / 23 | 1 Mar / 1 Mar | 1 Mar / 1 Mar | 4 Jan / 8 Feb | 22 Feb / 22 Feb |
| 2014–2015 | 28 / 24 | 13 Dec / 13 Dec | 7 Feb / 31 Jan | 28 Feb / 28 Feb | 7 Feb / 7 Feb |
| 2015–2016 | 29 / 27 | 30 Jan / 30 Jan | 6 Feb / 30 Jan | 6 Feb / 30 Jan | 6 Feb / 30 Jan |

Use 29 native Sunday–Saturday weeks from the first Saturday on or after 10 October in each start year. The compared surveillance streams are original same-issue PHAC provincial counts and historical CDC PCR counts. Take their four-way intersection of valid pair dates. The first winter lacks the original 21 December 2013 release and has a printed Quebec `0/0` pair at 28 December. The second winter lacks the original 27 December 2014 release. A pooled centre requires its two adjacent native weeks on that same shared support. The script sums each stream’s detections and tests across the three weeks and finds the largest ratio. The 2015–2016 window preserves the former complete comparison and all four pooled peaks. The earlier apparent peak dates remain conditional on the observed weeks. [Archive gaps and vintage policy](../notes/audits/canada-rvdss-native-week-support.md#complete-native-weeks)

From the repository root, use the `weekly.csv` from the [verified pilot staging bundle](../notes/modelling-methodology.md#first-pilot-inputs).

```sh
python3 -B scripts/compare_canada_rvdss_training_winters.py "$PILOT_BUNDLE/weekly.csv" \
  > results/canada-training-winter-peaks.csv
```

The script checks the pinned weekly panel and two original PHAC count files. A separate SQLite replay used the pinned CDC file directly and reproduced all 12 comparison rows, the eligibility and centre counts, and the weekly and pooled peaks. An altered weekly file failed its digest check before any rows were written. The resulting CSV SHA-256 is `26699053d8eb1f5b46959f1ff3001cf289993cbb78e2d2eddbbdc58b10c06b59`. All 188 Python fixtures, Julia 1.11.2 setup and the Git whitespace check passed. The comparison uses three training winters and leaves the tuning and evaluation windows reserved.

Will can request dates and participating laboratories, assay eligibility and patient-residence or referral information for the two provinces. Torkel can then compare winter weather at the corresponding geographic scale. The observed timing supports retaining both locations for that review. [Quebec geography evidence](../notes/audits/canada-rvdss-quebec-lab-location.md#patient-residence-and-specimen-eligibility)
