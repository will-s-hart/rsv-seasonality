# Common Crawl recovery of six CDC PCR dashboard tables

11 December 2026 · [Starting main `a29aefd39d52a9c265b29d4e2c62985791ca7fe6`](https://github.com/will-s-hart/rsv-seasonality/commit/a29aefd39d52a9c265b29d4e2c62985791ca7fe6) · [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Common Crawl captured the Region 5 CDC PCR table on **17 June 2019 at 17:22:09 UTC**, 32 hours, 22 minutes and 32 seconds before the previously pinned 19 June capture. Their HTML bodies match byte for byte. The two preserved responses give the same CDC `Last-Modified` value of 11 June at 19:06:34 UTC. The newly verified WARC response establishes that these exact bytes were served by 17 June. The source's first public posting time remains open. [Common Crawl byte range and payload digests](../data/nrevss-hhs-pcr-common-crawl-recovery.csv) · [Previously pinned Internet Archive response](https://web.archive.org/web/20190619014441id_/https://www.cdc.gov/surveillance/nrevss/images/rsvhhs/RSV4PPCent3AVG_HHSReg5.htm) · [Prior source response dates](../data/nrevss-hhs-pcr-dashboard-timing.csv)

Five more captured WARC responses supply exact recovery for Region 1 on 18 July 2019 and for both regions on 6 August and 27 October 2020. These six bodies cover six of the nine precise tables used to reconstruct unsmoothed weekly pairs. The published SHA-256 pins and date labels remain usable. [Precise-table reconstruction #291](https://github.com/will-s-hart/rsv-seasonality/pull/291) · [Original archive pins](../data/nrevss-hhs-pcr-trend-captures.csv)

The Common Crawl check read the CDC `surveillance/nrevss/images/rsvhhs/` index ranges in all 26 selected crawls from October 2016 through December 2020. The last two blocks initially returned HTTP 503 and were recovered with split byte-range requests. Each decoded member contains 3,000 ordered records and spans the NREVSS path prefix on the checked CDC host. The two blocks yielded no additional precise Region 1 or 5 PCR tables. The earlier index reads recovered five files from the older `tables/rsvhhs1.htm` or `tables/rsvhhs5.htm` routes whose headers identify antigen detection. The checked ranges yielded no additional PCR table near the December 2016, 2017 or 2019 cutoffs. Will can keep testing those three release windows if a new archive collection or CDC edition becomes available. [Common Crawl collection dates](https://index.commoncrawl.org/collinfo.json) · [Index recovery evidence](https://github.com/will-s-hart/rsv-seasonality/pull/304#issuecomment-7641079038) · [Existing cutoff coverage](2026-12-11_will_nrevss_pcr_cutoff_chart_availability.md)

| Recovered index block | Inclusive byte range | Gzip member SHA-256 |
| --- | --- | --- |
| [CC-MAIN-2017-43](https://data.commoncrawl.org/cc-index/collections/CC-MAIN-2017-43/indexes/cdx-00212.gz) | `467226217–467299785` and `467299786–467373354` | `0d2004fb58bcd0d649d41ba098dc4251c0cabf179f1077f50af44dc7d418b953` |
| [CC-MAIN-2020-50](https://data.commoncrawl.org/cc-index/collections/CC-MAIN-2020-50/indexes/cdx-00195.gz) | `379329614–379526909` in two requests | `8d5148300bb1d8828f3a1fe323e8bea1df00654418e382f782baa32bce8c9197` |

## Recover the pinned payloads

The ledger records the inclusive WARC ranges, HTTP capture times, matched table identifiers and both body digests. The earlier June WARC range initially returned `SlowDown`; a later single request returned the full 1,962-byte compressed member. The recovered bytes matched both archives' SHA-1 and SHA-256 pins. Save the payloads under the matched timestamp names so they can be used with the existing reconstruction. The other three inputs still use the original archive links. [Recovery ledger](../data/nrevss-hhs-pcr-common-crawl-recovery.csv) · [Original archive pins](../data/nrevss-hhs-pcr-trend-captures.csv)

```sh
python3 -B - "$RECOVERED_TABLES" <<'PY'
from base64 import b32encode
import csv
from datetime import datetime, timezone
from gzip import decompress
from hashlib import sha1, sha256
from pathlib import Path
import re
import sys
from urllib.request import Request, urlopen

destination = Path(sys.argv[1])
destination.mkdir(parents=True, exist_ok=True)
with Path('data/nrevss-hhs-pcr-common-crawl-recovery.csv').open(newline='') as ledger:
    for row in csv.DictReader(ledger):
        start, end = int(row['first_byte']), int(row['last_byte'])
        request = Request(row['warc_url'], headers={'Range': f'bytes={start}-{end}'})
        with urlopen(request, timeout=30) as reply:
            assert reply.status == 206
            assert re.fullmatch(fr'bytes {start}-{end}/\d+', reply.headers['Content-Range'])
            compressed = reply.read()
        assert len(compressed) == end - start + 1
        warc, response = decompress(compressed).split(b'\r\n\r\n', 1)
        header, body = response.split(b'\r\n\r\n', 1)
        assert header.startswith(b'HTTP/1.1 200 ')
        capture = datetime.strptime(row['capture_utc'], '%Y%m%d%H%M%S').replace(tzinfo=timezone.utc)
        assert f'WARC-Date: {capture:%Y-%m-%dT%H:%M:%SZ}'.encode() in warc.splitlines()
        response_length = int(re.search(rb'(?im)^Content-Length:\s*(\d+)', warc)[1])
        body = body[:response_length - len(header) - 4]
        assert b32encode(sha1(body).digest()).decode() == row['payload_sha1_base32']
        assert sha256(body).hexdigest() == row['payload_sha256']
        name = row['matched_wayback_utc'] + '.html'
        (destination / name).write_bytes(body)
        print(name, row['payload_sha256'])
PY
```

The command recovered all six payloads and matched them against the original archive copies. With the other three inputs, the [reconstruction](https://github.com/will-s-hart/rsv-seasonality/pull/291) reproduced `8bbfbb458aeff83abb410ba52206dca73333414b9e0cf925d04c28af82b73916` and the [edge audit](https://github.com/will-s-hart/rsv-seasonality/pull/298) reproduced `0d6721e58e23c1d76a8d334008ee0b9f2539bd4e4a6559c67c0877772276bd89`. Julia 1.11.2 setup, relative links and Git whitespace checks passed.

The 17 June capture improves the documented availability bound for one Region 5 edition. Will and Torkel still need the original dated weekly inputs and predictor release schedule before adopting a historical as-of comparison. [Cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
