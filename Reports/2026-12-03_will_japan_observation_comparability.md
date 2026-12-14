# Japan RSV age and timing checks

3 December 2026. The run started at `16691273fdce65d12258aefeda42e17157585174` and prepared this branch from `c07754cab2c5377e219a8675c496b5bd654b202f` after the retrospective cutoff decision merged.

All 29 SHA-256 pins matched freshly acquired surveillance files. Children under two account for 29,225 of 43,781 Hokkaido notifications (66.8%) and 11,814 of 13,789 Okinawa notifications (85.7%) over 2013–2019. The age totals match weekly report sums. A four-hospital Okinawa study corroborates the summer peaks in 2017–2019. Fukushima's six published annual sentinel totals are 2–18 lower than the pinned final totals. The separate hospital series can check timing across releases. Its counts and the Japanese sentinel counts describe different patient groups. [Source audit and replay](../notes/audits/japan-observation-comparability-2013-2019.md)

The documented replay and a separate extraction of the original spreadsheet cells matched the tabulated results. All 134 Python fixtures passed. The installed Julia 1.11.2 binary passed setup with a writable temporary depot. No runner configuration changed.

Will can next check the MHLW NDB Open Data test workbooks for separately billed RSV antigen tests. The public catalogue and methodology were readable through the web index. The runner's direct route to the workbooks returned proxy CONNECT HTTP 403 with zero bytes, so the RSV rows and suppression are unverified. Access to the public MHLW workbooks from an authorized environment is needed for this check. A coverage adjustment still needs evidence on weekly testing and contribution at the designated sentinel sites. [Next analysis steps](../notes/archive/analysis-plan-2026-12-14.md#japan-observation-comparability)
