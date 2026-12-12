# Minnesota’s published cumulative rates and weekly admission counts

12 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/5e8472664e8cac8771142b41857ddfa235b858e6) · [Denominator prerequisite #324](https://github.com/will-s-hart/rsv-seasonality/pull/324) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The reconstructed weekly integer counts sum to values compatible with **480 of 484** published Minnesota pre-2018 cumulative rates using the seven-county NCHS Vintage 2020 denominators. The other four cells give conditional running sums of **9, 16, 18 and 10** admissions. Holding those counts fixed, small age-specific denominator changes can reproduce every weekly and cumulative display. RESP-NET can check the proposed count paths against the original records and confirm its denominators. [CDC rate series](https://data.cdc.gov/api/views/29hc-w46k) · [Denominator comparison](2026-12-12_will_minnesota_rsvnet_rate_denominator_compatibility.md)

## Weekly count path

Each of the seven disjoint adult age groups has a unique count on every checked week under the July 2017 population for 2016–17 and July 2018 for 2017–18. I sum those counts into the four overlapping age groups and confirm all 484 weekly rates. The first cumulative displays in both seasons agree with the first weekly counts. Starting there, the 31-week 2016–17 window implies 59 adult admissions and the October–December 2017 prefix implies 51. The four cumulative discrepancies are the same cells that lack any compatible integer under the July estimates. [Seven-county rate check](../scripts/check_rsvnet_minnesota_rate_denominators.py)

| Week ending and age band | Weekly count | Running sum | Implied rate per 100,000 | Published cumulative rate | Conditional compatible population interval |
| --- | ---: | ---: | ---: | ---: | ---: |
| 28 January 2017, 75+ | 3 | 9 | 5.349087 | 5.4 | 167,939–168,224 |
| 4 February 2017, 65+ | 4 | 16 | 3.849874 | 3.9 | 414,415–415,584 |
| 30 December 2017, 75+ | 4 | 18 | 10.256001 | 10.2 | 175,610–176,100 |
| 30 December 2017, 85+ | 3 | 10 | 17.998560 | 17.9 | 55,711–55,776 |

The population intervals intersect the one-decimal rounding bounds for all weekly and cumulative cells in that season and age group, conditional on the reconstructed counts. The first two discrepancies are close to their half-tenth rounding boundaries, with implied rates below 5.35 and 3.85. The December 2017 implied rates exceed their upper rounding boundaries, 10.25 and 17.95. Both endpoints of each band are included in the test.

## Population sensitivity

For 2016–17, lowering only the disjoint 75–84 population by 29, from 113,484 to 113,455, gives parent populations of 168,224 at age 75+, 415,569 at age 65+ and 2,346,601 at age 18+. That nested vector satisfies all 682 rate cells with the same counts. For the December 2017 prefix, raising the age 85+ population by 151, from 55,560 to 55,711, and lowering the age 65–74 population by 151 gives an age 75+ population of 175,658. The 65+ and adult totals stay at the July estimates and all 286 rate cells are compatible. These two vectors are arithmetic sensitivities. The effective rate denominators and actual event counts are still a provider question. [NCHS bridged-race releases](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2020)

Will can ask RESP-NET whether the four original cumulative counts equal 9, 16, 18 and 10 under the reported age and week labels, and request the four applied denominators, rounding calculation and revision timestamps. If the provider used the seven-county July totals and a different numerator, the original weekly-versus-cumulative revision history would resolve the distinction. The separate 2018–19 timing comparison remains reserved. [Pilot review #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Use the pre-2018 rate projection and Vintage 2020 ZIP from the [denominator replay](2026-12-12_will_minnesota_rsvnet_rate_denominator_compatibility.md#reproduction). The verifier checks the source digests, the complete 44-week calendar, every age band and both rate types. The ZIP is read as a stream.

```sh
python3 -B scripts/check_rsvnet_minnesota_cumulative_consistency.py \
    "$RSVNET_RATE_CSV" "$NCHS_VINTAGE2020_ZIP" > "$RECEIPT"
sha256sum "$RECEIPT"
```

The receipt SHA-256 is `f1b251e39a8c4bd851cceb3ec2af50b408e2185ae35f22ed348a5d74e363cd9a`. Independently, a streamed AWK aggregation matched the 22 population totals, and exact fraction enumeration checked all 968 rate cells and both constructed population vectors. Julia 1.11.2 setup and all 300 Python fixtures passed, including the two new source-arithmetic fixtures. [Fixtures](../scripts/test_check_rsvnet_minnesota_cumulative_consistency.py)
