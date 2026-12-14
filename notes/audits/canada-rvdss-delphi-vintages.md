# Canada RVDSS weekly report and API vintages

The Delphi RVDSS API supplies multiple national issue rows derived from PHAC reports. Compare them with the original integer Table 1 counts, using the published Saturday and report code. Eight current API queries return 6,199 national issue rows over 226 consecutive Saturdays from 5 September 2015 to 28 December 2019. The 2013 and 2014 historical-range queries return no rows, and the API first returns a report week for September 2015 in the inspected records. These queries do not add dates to the missing early PHAC regional archive. [Delphi source and versioning documentation](https://cmu-delphi.github.io/delphi-epidata/api/rvdss.html) · [Earlier PHAC originals](https://github.com/will-s-hart/rsv-seasonality/pull/97) · [Later PHAC originals](https://github.com/will-s-hart/rsv-seasonality/pull/87)

The first available API issue matches both original counts on 224 of 226 dates. Both exceptions correspond to the dates where the archive audit used original publisher PDFs. The first API issue for 11 August 2018 leaves both RSV fields empty. The first issue for 23 November 2019 reports 5,731 tests and an estimated 170.784 positives. The PHAC PDF gives 5,664 and 170. The last API issue differs from the original pair on 222 dates and returns a noninteger detection estimate on 219 dates. Delphi reconstructs some detections from rounded positivity and infers historical issue dates from archived page metadata. The last issue therefore supplies a revision sensitivity. Use the PHAC integer weekly values for any count likelihood on those dates. [August 2018 original PDF](https://www.canada.ca/content/dam/phac-aspc/documents/services/surveillance/respiratory-virus-detections-canada/2017-2018/respiratory-virus-detections-isolations-week-32-ending-august-11-2018/pub-eng.pdf) · [November 2019 original PDF](https://www.canada.ca/content/dam/phac-aspc/documents/services/surveillance/respiratory-virus-detections-canada/2019-2020/respiratory-virus-detections-isolations-week-47-ending-november-23-2019/RVDSS_EN_wk47.pdf) · [Delphi estimation and versioning](https://cmu-delphi.github.io/delphi-epidata/api/rvdss.html#estimation)

Will can use the API to test the effect of reporting vintage or examine laboratory-level availability where published. The national replay leaves provincial and regional API coverage, first-posted issue provenance and participation unresolved.

## Contributor labels and matched weekly coverage

The [contributor replay](../../Reports/2026-12-06_will_canada_rvdss_lab_crosswalk.md) maps 42 original PHAC Table 1 labels to the 26 lab labels in the pinned Delphi snapshot. All 5,350 API lab pairs use the same issue timestamp for tests and detections and match both PHAC counts on the same Saturday. Thirteen labels have complete API support through 2016. The original PHAC rows support all 13 on 92 of 104 evaluation weekends, compared with 90 under the API snapshot. Keep the snapshot and original report rows tied to their own release provenance. The geographic groups describe reporting labels. Facility participation, diagnostic method and catchment require separate evidence. [Label crosswalk](../../data/canada-rvdss-lab-labels.csv) · [Canadian qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Reproduce the comparison

The pinned PHAC extracts are the earlier `counts.csv` and later `counts.csv` from the exact links below. The command verifies their original bytes and all eight API responses. It reports the first and last available issue strictly by the API issue date and keeps empty values on their original issue rows. [Earlier extract](https://github.com/will-s-hart/rsv-seasonality/blob/a3bebb7e9e2d75c3b4f7f0dd81f4f7869c299f7c/data/pilots/canada-rvdss-early/counts.csv) · [Later extract](https://github.com/will-s-hart/rsv-seasonality/blob/9283de5e3995b9c2f7454acb9bb6c5b56c060890/data/pilots/canada-rvdss/counts.csv)

```sh
mkdir -p data/raw/delphi-rvdss
for window in 201335-201352 201401-201453 201501-201535 201536-201552 201601-201652 201701-201752 201801-201852 201901-201952
do
    curl --fail --silent --show-error --location --get \
        --data-urlencode geo_type=nation --data-urlencode geo_values=ca \
        --data-urlencode time_type=week --data-urlencode "time_values=$window" \
        'https://api.delphi.cmu.edu/epidata/rvdss/' \
        --output "data/raw/delphi-rvdss/$window.json"
done
python -B scripts/check_canada_rvdss_delphi_vintages.py \
    data/raw/delphi-rvdss /path/to/early/counts.csv /path/to/late/counts.csv \
    > results/canada-rvdss-delphi-vintages.csv
```
