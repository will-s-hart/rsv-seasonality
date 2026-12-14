# Birth timing on the two US pilot opening days

12 December 2026 · [Starting main `4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa`](https://github.com/will-s-hart/rsv-seasonality/commit/4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The two December dates in the US model opening are Sunday 30 and Monday 31 December 2012. Using the national December birth counts by weekday to distribute each region’s verified December total allocates about 122 fewer births in Region 1 and 509 fewer in Region 5 than uniform allocation. This is a national-shape sensitivity for the pre-training crossing week. Exact region-by-date counts remain unknown. [Pinned December totals and build](../notes/audits/daily-demography-committed-pilot.md#december-2012-opening-replay)

| US pilot region | Verified December maternal-residence births | Uniform allocation to 30–31 December | NCHS December weekday allocation | SSA two-date share applied to December totals |
| --- | ---: | ---: | ---: | ---: |
| HHS Region 1 | 12,122 | 782.06 | 660.53 | 670.98 |
| HHS Region 5 | 50,767 | 3,275.29 | 2,766.31 | 2,810.05 |

The NCHS public file gives 35,414 births to US residents on five December Sundays and 52,929 on five Mondays. Their daily means sum to 17,668.6, or 5.4490% of the national December total of 324,252 births. The uniform share is 6.4516%. December also has five Saturdays and four occurrences of each other weekday. [NCHS 2012 file](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Datasets/DVS/natality/Nat2012us.zip) · [Record layout](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2012.pdf)

The separately published SSA daily series gives 7,545 births on 30 December and 10,634 on 31 December, together 5.5352% of its December total of 328,426. Its national coverage differs from the NCHS resident file by 4,174 births in December and 48,027 in the full year. The two national shares give directionally consistent illustrations. The SSA series supplies dates and lacks maternal residence by state. The NCHS national file supplies month and weekday and omits the day of month and resident state. [SSA series and data dictionary](https://github.com/fivethirtyeight/data/tree/6d880e939ad3d11d94c137c911681b3cf718fd74/births) · [NCHS monthly and annual weekday controls, Tables I–2 and I–3](https://stacks.cdc.gov/view/cdc/231836/cdc_231836_DS2.pdf)

Both allocations preserve each regional December total when extended across the full month. The pilot at present stages the original uniform allocation. Will can request aggregate live births for 30 and 31 December 2012 by the 12 HHS Region 1 and 5 states of maternal residence under the final-file scope, with weekend and year-end reporting revisions identified. Will and Torkel can decide whether to run a daily allocation sensitivity alongside the opening-state comparison.

## Reproduction

| Input | SHA-256 |
| --- | --- |
| `Nat2012us.zip` (228,799,759 bytes) | `d96cd2d523055020ee038618566cfd86de5fb8866cbd534969abb189a4c969a6` |
| 2012 public-use record guide | `f6990fb76c3084376e623a7d191a826c136dc697da9759929fb4dcc692885514` |
| Final 2012 report supplement | `22267ef78852490b695e0fce55fe5ebcbf9452ef3b6e5463c41f493a6d756985` |
| SSA daily CSV at the linked commit | `67ed396cecc999664a737ee75f287cf3472e24c3257fcca795b672579f0ed910` |

Stream the one 775-character fixed-width member from the ZIP and tally by month (one-based 19–20), day of week (29, Sunday = 1) and residence status (138). The Sunday-starting index differs from the SSA file’s Monday-starting index. Exclude status 4 before deriving national resident totals. Use a ZIP reader that supports Deflate64. The following pipeline produces the sorted 336-row count ledger:

```sh
set -o pipefail
unzip -p Nat2012us.zip |
  LC_ALL=C awk 'BEGIN {OFS=","}
    { if(length($0)!=776 || substr($0,15,4)!="2012") exit 7;
      n[substr($0,19,2) "," substr($0,29,1) "," substr($0,138,1)]++ }
    END { for(i in n) print i,n[i] }' |
  LC_ALL=C sort
```

Independent byte-range Python and line-position Awk tallies agreed on all 336 cells and produced ledger SHA-256 `64e03c30c226a517863465a4fadafab60a29511211a064b773093d647d87fd01`. Both gave 3,960,796 occurrence records, of which 7,955 had foreign residence and 3,952,841 had US residence. All 12 published national monthly subtotals and the seven annual weekday means rounded to integers agreed. Split the resident December weekday totals by the number of calendar occurrences and divide the Sunday and Monday means by the monthly total. Separately divide the two SSA date counts by the SSA December total. Multiply either resulting share by the regional December total from the committed opening supplement. The SSA weekday agreed with the date on all 366 rows for 2012.
