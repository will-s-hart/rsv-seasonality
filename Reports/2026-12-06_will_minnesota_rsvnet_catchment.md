# Minnesota hospitalization catchment for external timing

6 December 2026 · Started from `1ccce06404e7a63785b80433d6e7f478ed20275f`.

The documented Minnesota state hospitalization program began in 2016 in seven Twin Cities metro counties. Their 2010 population was 2,849,567. Across 2016–2019 their estimated resident share of Region 5 was 5.80–5.94%. The analysis verified the two original Census hashes, matched all 524 Region 5 county controls, and independently reconciled the seven GEOIDs to the existing project county table. [Catchment and denominator check](../notes/audits/rsvnet-minnesota-catchment.md)

The federal public export identifies the Minnesota state stratum and its available ages. Will can confirm its season-specific county membership before using the rates. The state’s pre-2023 metro scope supports a regional timing comparison with its catchment caveat. A weather comparison specific to that catchment would need its own county weights. The federal and state source documentation was checked through public references. Direct retrieval of the Minnesota site returned HTTP 403 from the runner, while the CDC historical methods and both Census data routes were available. [CDC historical methods](https://www.cdc.gov/mmwr/volumes/72/wr/mm7210a4.htm#F1_down)
