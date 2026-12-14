# Comparisons with dated NREVSS copies

The Internet Archive preserved the full official CDC legacy export on 2 June 2023. All 10,313 rows match the current pin across all eight fields when keyed by diagnostic method, HHS region and week-ending date. The captured October 2022 catalogue records publication and last row-update timestamps. The verified full archived bytes establish the June 2023 reference for the retrospective data, and contemporaneous weekly releases and revision histories remain open. [Official archive audit and source receipts](../../Reports/2026-12-08_will_nrevss_official_archive_vintage.md)

The historical NREVSS CSV in a 5 December 2023 research replication commit contains all 10,313 keys and matches all eight field values, in the same row order, in the current SHA-pinned CDC export. The two CSVs have different headers and quoting. The study states that it obtained the historical series from this CDC dataset. The April 2024 public replication release retains exactly the same file. These checks establish agreement between the accessible December 2023 copy and the current pin for all ten HHS regions, including the 365 weeks per assay in each of Regions 1 and 5 over MMWR years 2013–2019. [First file commit](https://github.com/erg6437/RSV-Molecular-Epidemiology/blob/9cdfc24352ffd02bc88c6c29fb2f689e1774a03c/Epidemiology-Data/NREVSS-2010-2020.csv) · [Published study](https://doi.org/10.1038/s41467-024-47757-9) · [April 2024 replication release](https://github.com/erg6437/RSV-Molecular-Epidemiology/releases/tag/v1.0.0).

The HealthData.gov record for the same CDC dataset lists ten archive entries from 22 October 2022 to 23 September 2026. All ten linked objects returned text lists of live CDC endpoints. The first seven point to the original export routes and the last three to the v3 routes. The row and column inventory fields are empty in all ten records. These records document when the catalogue referenced the dataset. They do not establish which row values were available in October 2022 or when any particular reporting week first became public. Keep the agreed retrospective split and the current input pin. A real-time replay still needs dated weekly releases or revision records. [HHS archive register](https://healthdata.gov/d/p87i-ihrp) · [Earliest archived object](https://us-dhhs-aa.s3.us-east-2.amazonaws.com/7zgq-bp9w_2022-10-22T00-10-15.txt) · [Latest archived object examined](https://us-dhhs-aa.s3.us-east-2.amazonaws.com/7zgq-bp9w_2026-09-23T00-00-25.txt).

Download both inputs into an ignored directory. The historical copy is 379,045 bytes with SHA-256 `e3266716160a04890d09644a3b4295d76d08d68c6f87f8405aea7030b625ca0f`. The checker verifies both file pins, maps the column labels, compares all fields by method, HHS region and Saturday date, then checks the MMWR calendar and reports the pilot coverage. The checks were run on 6 December 2026. [Source pin](../../scripts/surveillance_sources.sha256) · [Comparator](../../scripts/check_nrevss_replication_vintage.py).

```sh
mkdir -p data/raw/surveillance-audit
curl --fail --silent --show-error --location \
    'https://data.cdc.gov/resource/52kb-ccu2.csv?$limit=20000&$order=:id' \
    -o data/raw/surveillance-audit/nrevss.csv
curl --fail --silent --show-error --location \
    'https://raw.githubusercontent.com/erg6437/RSV-Molecular-Epidemiology/9cdfc24352ffd02bc88c6c29fb2f689e1774a03c/Epidemiology-Data/NREVSS-2010-2020.csv' \
    -o data/raw/surveillance-audit/nrevss-study-2023.csv
python -B scripts/check_nrevss_replication_vintage.py \
    data/raw/surveillance-audit/nrevss.csv data/raw/surveillance-audit/nrevss-study-2023.csv
```

Add the full official CSV capture to verify all three dated source roles. Use `--compressed` to decode the archived gzip response before the checker verifies the CSV pin.

```sh
curl --compressed --fail --silent --show-error --location \
    'https://web.archive.org/web/20230602024219id_/https://data.cdc.gov/api/views/52kb-ccu2/rows.csv?accessType=DOWNLOAD' \
    -o data/raw/surveillance-audit/nrevss-cdc-2023-06-02.csv
python -B scripts/check_nrevss_replication_vintage.py \
    data/raw/surveillance-audit/nrevss.csv data/raw/surveillance-audit/nrevss-study-2023.csv \
    --official-archive data/raw/surveillance-audit/nrevss-cdc-2023-06-02.csv
```

## Platform row metadata

The current CDC resource endpoint returns the Socrata row ID and two timestamps alongside the same eight public fields. All 10,313 distinct IDs carry `2022-10-21T13:28:12.659Z` as both creation and update time. That timestamp belongs to the portal records. The verified complete archived values date to June 2023. A historical as-of comparison needs the upstream weekly releases and correction dates from CDC. [Socrata system fields](https://dev.socrata.com/docs/system-fields.html) · [Verification report](../../Reports/2026-12-09_will_nrevss_platform_row_timestamps.md)

The 9 December 2026 CSV from this exact projection has SHA-256 `0ac11d128f9258879ffcb73b8c0aa0bc8b742a5bd312195aadcb48c2ddc986d2`. Supply it to the same checker as `--row-metadata` to verify its identity, row IDs, timestamps and all public fields.

```sh
curl --fail --silent --show-error --location --get \
    'https://data.cdc.gov/resource/52kb-ccu2.csv' \
    --data-urlencode '$select=:id,:created_at,:updated_at,testtype,season,repweekcode,repweekdate,hhs_region,rsvpos,rsvtest,outlier' \
    --data-urlencode '$order=:id' --data-urlencode '$limit=20000' \
    -o data/raw/surveillance-audit/nrevss-platform-rows.csv
python -B scripts/check_nrevss_replication_vintage.py \
    data/raw/surveillance-audit/nrevss.csv data/raw/surveillance-audit/nrevss-study-2023.csv \
    --official-archive data/raw/surveillance-audit/nrevss-cdc-2023-06-02.csv \
    --row-metadata data/raw/surveillance-audit/nrevss-platform-rows.csv
```
