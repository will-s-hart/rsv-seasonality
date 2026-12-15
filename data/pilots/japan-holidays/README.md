# Japan statutory holidays for the pilot calendar

`dates.csv` preserves the Cabinet Office’s 127 national public holidays and holidays assigned under the holiday law on the 2013–2019 NESID diagnosis-week grid. `date` is an ISO 8601 local date in `Asia/Tokyo`. `cabinet_office_name` preserves the original Japanese label. The Japanese study calendar runs from 31 December 2012 through 29 December 2019. The source includes the substitute and intervening holidays as published. [Cabinet Office calendar and CSV link](https://www8.cao.go.jp/chosei/shukujitsu/gaiyou.html)

Source is the Cabinet Office’s `syukujitsu.csv`, advertised for 1955–2027 and downloaded on 6 December 2026 at 01:13:58 UTC. The 21,538 original bytes have SHA-256 `cec37a743c96995cdb9cb52b685c9003634682a9b0e1a640a6b9b96881fe964a`. The project decoded CP932, selected the pilot dates, normalized date strings, and wrote UTF-8. Attribution is to the Cabinet Office, Government of Japan, under its Public Data License 1.0 terms. The SHA-256 of the preserved UTF-8 subset is in [SHA256SUMS](SHA256SUMS). [Original CSV](https://www8.cao.go.jp/chosei/shukujitsu/syukujitsu.csv) · [Cabinet Office usage terms](https://www.cao.go.jp/notice/rule.html)

The weekly command uses the native Monday–Sunday diagnosis weeks and keeps the split assignment empty on crossing weeks. It counts all published holidays and also those on Monday through Friday. These flags are calendar exposure. Site opening hours, reporting participation, school holidays and broader holiday travel require separate evidence. [Reporting QA](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/weekly-reporting-qa-2013-2019.md#japan-statutory-holidays)

```sh
(cd data/pilots/japan-holidays && sha256sum -c SHA256SUMS)
mkdir -p data/raw/japan-holidays data/processed
curl --fail --silent --show-error --location \
    https://www8.cao.go.jp/chosei/shukujitsu/syukujitsu.csv \
    -o data/raw/japan-holidays/syukujitsu.csv
python -B python/japan_holiday_calendar.py extract data/raw/japan-holidays/syukujitsu.csv \
    > data/processed/japan_holiday_dates.csv
cmp data/processed/japan_holiday_dates.csv data/pilots/japan-holidays/dates.csv
python -B python/japan_holiday_calendar.py weeks data/pilots/japan-holidays/dates.csv \
    > data/processed/japan_holiday_weeks.csv
```
