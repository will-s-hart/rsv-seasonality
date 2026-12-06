# Census 2010 block population controls

4 December 2026 · Starting main `75f1bebedda06d015b350532866abe9e4b0e3193` · Branch base `295dd5b5939de790eb032c6c5634a83f22b5f8fd` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Downloaded the twelve official Census 2010 Summary File 1 ZIPs for HHS Regions 1 and 5. The [source manifest](../data/us-sf1-2010-sources.csv) pins the complete archives and both required members per state. Independent `sha256sum` and `unzip` checks matched all 36 digests. The two Indiana member checksums agree with the earlier partial download. The full ZIPs total 2,470,439,297 bytes. [Census SF1](https://www.census.gov/data/datasets/2010/dec/summary-file-1.html) · [Earlier Indiana check](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7407174662)

The [replay](../scripts/check_us_sf1_blocks.py) matched all 2,327,929 block population values in the SF1 geographic header and segment 01, including zero-count blocks. The 591 block-to-county totals agree exactly with both the SF1 county records and the pinned county controls from PR #64. The twelve state totals also matched. The replay takes the archived files as inputs and writes its checks to standard output. All 138 Python fixtures and Julia 1.11.2 setup passed. [County controls](https://github.com/will-s-hart/rsv-seasonality/tree/e2ebb59ec6209891f2120d4705a1163d24e5ef92/data/pilots/us-clock-controls)

| Region and clock | Counties | Residents |
| --- | ---: | ---: |
| HHS 1 Eastern | 67 | 14,444,865 |
| HHS 5 Central | 277 | 25,081,979 |
| HHS 5 Eastern | 247 | 26,643,510 |

Torkel can pin the twelve TIGER/Line archives, confirm one-to-one coverage of the block GEOIDs in the spatial join, and reconcile these control sums after allocation to cell–clock pairs. The resident counts describe census geography. The historical laboratory catchment and weighted daily weather are still open. [Reproduction instructions and allocation proposal](../notes/data-sources.md#proposed-first-extraction-for-the-retrospective-panel)


## 6 December refresh

Ran the three focused Python fixtures and the complete population-source replay against the twelve archived ZIPs and a fresh rebuild of the committed county controls. All 2,327,929 blocks, 591 counties and twelve state totals reconciled. Separately replayed the published TIGER join and reproduced the 2,122 committed cell–clock rows byte for byte. This branch retains the original SF1 manifest and parser. The source notes link to the accepted allocation and use the committed county control table. Torkel can use the retained US rows and proceed with the Japan owner overlay and continuous extraction. Will can verify the delivered weighted dates and lag coverage. [Merged TIGER replay](https://github.com/will-s-hart/rsv-seasonality/pull/71) · [Weather issue](https://github.com/will-s-hart/rsv-seasonality/issues/22)
