# CDC’s regional PCR dashboard in 2016–2017

12 December 2026 · [Starting main `4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa`](https://github.com/will-s-hart/rsv-seasonality/commit/4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The CDC regional trends index captured on **29 May 2016** offers one RSV chart and table per HHS region. On **11 June 2016**, the index links a separate PCR graph and table for all ten regions alongside the antigen series. The May Region 1 and 5 tables explicitly label the legacy series as antigen detection. The June response establishes that PCR links were public by that date. The earliest Region 1 and 5 PCR chart bodies in the checked archive were served on **23 October 2016**. The exact start date and the first unsmoothed releases remain open. [May index](https://web.archive.org/web/20160529100131id_/http://www.cdc.gov/surveillance/nrevss/rsv/hhsregion.html) · [June index](https://web.archive.org/web/20160611075159id_/http://www.cdc.gov/surveillance/nrevss/rsv/hhsregion.html) · [Source and header receipt](../data/nrevss-hhs-regional-pcr-introduction.csv)

## Product history

The two May tables show 52 Saturday labels ending on 7 May 2016. The June index explicitly describes the average as centered on the labeled week. Its footer says it was updated on 9 May, while the older layout was still served in the 29 May capture. Use the archived response date as the observed availability bound. The June index also contains a literal missing dot in the Region 9 numeric link, `RSVPCRHHS9htm`. The observed links establish the index layout. The checked archive did not yield the linked June 2016 PCR table or image bodies for Regions 1 and 5. [Region 1 antigen table](https://web.archive.org/web/20160513180748id_/http://www.cdc.gov/surveillance/nrevss/images/rsvhhs/tables/rsvhhs1.htm) · [Region 5 antigen table](https://web.archive.org/web/20160513180751id_/http://www.cdc.gov/surveillance/nrevss/images/rsvhhs/tables/rsvhhs5.htm) · [Regional asset catalogue](https://web.archive.org/cdx/search/cdx?url=www.cdc.gov/surveillance/nrevss/images/rsvhhs/&matchType=prefix&from=2011&to=20160930&output=json&filter=statuscode%3A200&fl=timestamp,original,digest)

The four recovered October 2016 and May 2017 graphics each give 52 centered test-average labels. The December 2016 and June 2017 numeric tables show changes beyond raster resolution before the corresponding earlier chart's last label. Region 5 gives about 1,518 tests at the 8 October 2016 label and 2,013 on that same label in the December table. At the 13 May 2017 label the May graph gives about 2,137 tests and the June table gives 2,547. These are displayed averages. The archive does not resolve why the figures changed. [December and June numeric table pins](../data/nrevss-hhs-pcr-trend-captures.csv) · [December cutoffs and later chart comparisons](2026-12-11_will_nrevss_pcr_cutoff_chart_availability.md)

| Compared editions | HHS region | Earlier chart span | Shared interior labels | Difference above two pixels plus half a test | Earlier chart endpoint, earlier → later tests |
| --- | ---: | --- | ---: | ---: | --- |
| October to December 2016 | 1 | 24 Oct 2015–15 Oct 2016 | 42 | 1 | 15 Oct, ~309 → 359 |
| October to December 2016 | 5 | 24 Oct 2015–15 Oct 2016 | 42 | 2 | 15 Oct, ~1,418 → 2,200 |
| May to June 2017 | 1 | 28 May 2016–20 May 2017 | 47 | 0 | 20 May, ~511 → 492 |
| May to June 2017 | 5 | 28 May 2016–20 May 2017 | 47 | 2 | 20 May, ~1,872 → 2,331 |

Both October graphics were modified on 18 October. The May graphics were modified on 24 May. In both editions the following week for the last displayed label was still in progress at modification. The interior comparison removes both edge labels from each series. The last column shows separately how the earlier endpoint appears in the later table. The results add early pilot-period availability evidence for #34. The October and May editions leave the late-December cutoff gaps open. [Source timestamps](../data/nrevss-hhs-regional-pcr-introduction.csv)

## Verification and reproduction

Two independent downloads matched the nine new body hashes and original response dates. All nine bodies matched the archive catalogue SHA-1 digests. The four comparison tables matched their existing SHA-256 pins. An independent HTML link read reproduced the route counts and the antigen table headers. Pillow and ImageMagick agreed on all 208 plotted bar tops. The first and final printed ticks correspond to the first and penultimate bars, with the last label inferred by adding one week to the penultimate date. The source is CDC NREVSS as captured by the Internet Archive. I accessed the archive on 12 December 2026. The project ledger records capture and server dates in UTC and content identity. It contains provenance and derived calendar metadata. Source files were read for verification and were not redistributed. [New source receipt](../data/nrevss-hhs-regional-pcr-introduction.csv)

From the repository root, use Python with Pillow and `lxml` and set `archive_dir` to writable scratch. Fetch the nine ledger entries and the four existing December 2016 and June 2017 numeric captures. The code prints the chart endpoint and each interior difference above the respective resolution. Both reads reproduced SHA-256 `89f45e176148014975ec80e8fe555e3c2b2975b050c2b896117d50ecf7bc59c1` for this output.

```sh
mkdir -p "$archive_dir"
awk -F, 'FNR > 1 && NR == FNR {gsub(/[^0-9]/, "", $3); print $3, $12}
         NR != FNR && $2 ~ /^(201612|201706)/ {print $2, $5}' \
    data/nrevss-hhs-regional-pcr-introduction.csv data/nrevss-hhs-pcr-trend-captures.csv |
while read -r stamp url; do
    curl -fsSL -H 'Accept-Encoding: identity' -D "$archive_dir/$stamp.headers" \
        "$url" -o "$archive_dir/$stamp.body" || exit 1
done
python3 -B - "$archive_dir" <<'PY'
from base64 import b32encode
import csv
from datetime import date, timedelta
from fractions import Fraction
from hashlib import sha1, sha256
from itertools import groupby
from pathlib import Path
import re
import sys

from lxml import html
from PIL import Image

sys.path.insert(0, "scripts")
from check_nrevss_hhs_trend_vintages import read_dashboard

directory = Path(sys.argv[1])
with open("data/nrevss-hhs-pcr-trend-captures.csv", newline="") as file:
    tables = {(row["capture_utc"][:6], row["hhs_region"]): row for row in csv.DictReader(file)
              if row["capture_utc"][:6] in ("201612", "201706")}
with open("data/nrevss-hhs-regional-pcr-introduction.csv", newline="") as file:
    sources = list(csv.DictReader(file))

for source in sources:
    stamp = re.sub(r"\D", "", source["capture_utc"])
    body = directory / f"{stamp}.body"
    raw = body.read_bytes()
    assert sha256(raw).hexdigest() == source["sha256"]
    assert b32encode(sha1(raw).digest()).decode() == source["cdx_payload_sha1_base32"]
    if source["kind"] == "index":
        page = html.fromstring(raw)
        paths = page.xpath("//a/@href")
        assert sum(bool(re.search(r"/tables/rsvhhs\d+\.htm$", path, re.I)) for path in paths) == 10
        pcr_links = sum(bool(re.search(r"/tables/rsvpcrhhs\d+\.?htm$", path, re.I)) for path in paths)
        assert pcr_links == (10 if stamp.startswith("201606") else 0)
        continue
    if source["kind"] == "antigen_table":
        page = html.fromstring(raw)
        assert page.xpath("string((//tr/th)[2])") == "Total Antigen Detection Tests"
        continue
    with Image.open(body) as image:
        assert image.mode == "RGB" and image.size == (770, 577)
        column_tops = {}
        for x in range(55, 714):
            top = next((y for y in range(38, 461) if image.getpixel((x, y)) == (255, 204, 0)), None)
            if top is not None:
                column_tops[x] = top
    groups = groupby(enumerate(column_tops), lambda item: item[1] - item[0])
    tops = [min(column_tops[x] for _, x in group) for _, group in groups]
    first = date.fromisoformat(source["first_center"])
    dates = [first + timedelta(weeks=offset) for offset in range(len(tops))]
    assert len(tops) == int(source["centers"]) and dates[-1].isoformat() == source["last_center"]
    unit = Fraction(int(source["chart_test_axis_max"]), 423)
    chart = {day: (462 - top) * unit for day, top in zip(dates, tops)}
    comparison = "201612" if stamp.startswith("201610") else "201706"
    table = tables[comparison, source["hhs_region"]]
    later = read_dashboard(directory / f'{table["capture_utc"]}.body', table)
    common = sorted(set(dates[1:-1]) & set(list(later)[1:-1]))
    changed = [(day.isoformat(), round(float(chart[day]), 2), int(later[day][0]))
               for day in common if abs(int(later[day][0]) - chart[day]) > 2 * unit + Fraction(1, 2)]
    print(stamp, len(common), changed, dates[-1], round(float(chart[dates[-1]]), 2),
          int(later[dates[-1]][0]))
PY
```

Will can request the initial June 2016 PCR chart and table bodies, the underlying weekly test and detection files, and the date and contributor history for the October 2016 and May 2017 revisions. Will and Torkel can use the evidence to assess a historical as-of comparison when corresponding surveillance and predictor releases are available. The retrospective staging retains the existing final-vintage PCR export. [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
