# Early Canadian national RSV coverage and vintage comparison

6 December 2026 · Started from `1ccce06404e7a63785b80433d6e7f478ed20275f`.

Five official FluWatch inputs supply all 243 national weeks from January 2013 through August 2017. Combined date keys from the early releases and the later archive account for all 365 Saturdays in 2013–2019. Every one of 104 same-week national count pairs differs between the January 2018 CSVs and original 2015–17 weekly reports. The archived CSVs have 8,230 more tests and 922 more detections in 2015–16 and 4,157 more tests and 913 more detections in 2016–17. [National subset](../data/pilots/canada-rvdss-national/) · [Vintage comparison](../notes/audits/canada-national-rvdss-vintages.md) · [Later regional archive](https://github.com/will-s-hart/rsv-seasonality/pull/87)

The replay matched five official source pins and all 104 weekly HTML pins. Independent spreadsheet XML, CSV and weekly-table reads matched all early rows, all overlap pairs and the 2017 boundary. Julia 1.11.2 setup and 135 Python fixtures passed. [Replay](../scripts/check_canada_rvdss_national.py)

Two alternative public CSVs disagree with their catalogue-linked 2012–14 workbooks on eight national count pairs. The subset preserves the workbook version for those seasons. Will can confirm early regional coverage and freeze a weekly vintage rule before using Canada as a comparator. [Archive methods and next evidence](../notes/audits/canada-national-rvdss-vintages.md)
