# Historical PCR detection timing in the 2014–2017 seasons

5 December 2026 · Started from main `2898369fc417e960492edd96ebab1b1d28b9ead0`.

The SHA-pinned 2022 public-use NREVSS replay matched all 21 peaks and 20 of 21 complete onset, peak and offset triplets from CDC's 2018 MMWR Table 1. All six triplets in the pilot Regions 1 and 5 matched. Allowing adjacent-season weeks in the centered five-week windows did not change any of the 21 triplets. [Replay and region definitions](../notes/audits/surveillance-audit-2013-2019.md#earlier-published-pcr-detection-timing) · [Published table](https://www.cdc.gov/mmwr/volumes/67/wr/mm6702a4.htm#T1_down)

For Region 7 in 2014–15, the replay onset was 15 November, three weeks later than published. Its offset was 9 May, one week earlier. The peak matched on 21 February. For 2015–16, Region 7 dates match, but the table prints a 34-week duration and the stated dates span 28 weeks inclusively. The replay preserves both quantities.

An independent HTML table read and separate count calculation checked the 21 published triplets, 1,099 regional week keys and both edge-window rules. A changed CDC export failed the SHA-256 check. Will can use the Region 1 and 5 anchors for retrospective timing and request evidence on laboratory inclusion if cohort comparability is needed. The centered timing estimates use later contributor weeks. [Issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)
