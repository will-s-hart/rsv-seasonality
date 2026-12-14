# Japan 2010 small-area population and boundaries

4 December 2026 · Starting main `75f1bebedda06d015b350532866abe9e4b0e3193` · Branch base `295dd5b5939de790eb032c6c5634a83f22b5f8fd` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

Retrieved and pinned the published 2010 Population Census Table 2 CSV and matching e-Stat JGD2000 boundary ZIP for each of Hokkaido and Okinawa. Both ZIP integrity checks passed. Municipality totals and the boundary aggregates agree at 5,506,419 and 1,392,818 residents, respectively. A changed source failed the SHA-256 check. [Source pins](../data/japan-2010-small-area-sources.csv) · [Replay](../scripts/check_japan_2010_small_areas.py)

The standard population tables preserve their original disclosure groups. All 1,334 explicit Hokkaido links and all 11 Okinawa links reconcile with the published combined-area lists. Hokkaido has 57 combined destinations supported by child polygons and 33 withheld parent totals with child geometry and no explicit combined-area link. The replay reports aggregate audit counts. The reference map products use a different disclosure treatment, so the published Table 2 supplies the population totals for the proposed weights. [Coverage and source treatment](../notes/audits/japan-2010-small-area-sources.md)

Torkel can propose how to form the published combined footprints from their polygon pieces, handle Hokkaido's parent and child entries without double-counting, and reconcile both population totals after land-area allocation. Will can review the geographic support and date coverage. Julia 1.11.2 setup and Git whitespace checks passed. The polygon union, offshore coverage and cell allocations remain to be verified.
