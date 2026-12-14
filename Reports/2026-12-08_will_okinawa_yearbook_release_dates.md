# Okinawa yearbook publication dates for the training controls

8 December 2026 · Branch base `601a7da583803d4cd6318d30c8e340f12a2897d4` · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Okinawa’s 2015 and 2016 yearbooks were published in March 2017 and March 2018. Both postdate the pilot’s 31 December 2016 training cutoff. The four prefectural forewords and National Diet Library catalogue issues agree on the publication months. The dates establish which printed yearbooks can serve as retrospective controls and give Will exact catalogue references for the remaining workbook request. [Source URLs and checksums](../data/okinawa-rsv-yearbook-releases.csv) · [Historical weekly workbook references](2026-12-07_will_okinawa_weekly_archive_provenance.md)

| Diagnosis year | Prefectural publication month | National reporting cutoff | National foreword date | Library issue |
| --- | --- | --- | --- | --- |
| 2013 | August 2014 | 19 October 2014 | 22 December 2014 | [11585876](https://ndlsearch.ndl.go.jp/books/R100000039-I11585876) |
| 2014 | October 2015 | 25 October 2015 | 18 January 2016 | [11585877](https://ndlsearch.ndl.go.jp/books/R100000039-I11585877) |
| 2015 | March 2017 | 23 October 2016 | 16 January 2017 | [11585878](https://ndlsearch.ndl.go.jp/books/R100000039-I11585878) |
| 2016 | March 2018 | 28 October 2017 | 19 January 2018 | [11585879](https://ndlsearch.ndl.go.jp/books/R100000039-I11585879) |

The four current prefectural ZIP downloads matched the preserved files. I checked each PDF member, extracted the printed foreword month with Poppler, and matched its converted calendar month to the date on the public catalogue record. The 2013 prefectural issue precedes the national reporting cutoff. The 2014 month includes the national cutoff, so the exact order within that month remains unresolved. All four catalogue records specify on-site library access to the preserved edition. The linked library web archive returned HTTP 403 in this runner. The exact first online issue bytes and revision dates still need provider evidence. [National compilation record](../data/analysis-inputs.toml) · [Library web archive record](https://warp.da.ndl.go.jp/info:ndljp/pid/11539150/www.pref.okinawa.jp/site/hoken/eiken/kikaku/kansenjouhou/nenpou.html)

The existing checker again matched all 56 annual age-bin counts and 209 native all-age totals. The weekly check produced SHA-256 `a04312ba46c927ad938a25147bc820f2254769e44277b531a7ab6a3328c0e837`. Will can request the 2013–2016 weekly age workbooks or equivalent aggregate extract from the prefecture, citing the catalogue issues and the two known preliminary filenames. The request still needs the historical workbook releases, any corrections, and their native week identifiers. [Age and week replay commands](../notes/audits/okinawa-training-age-support.md#replay)
