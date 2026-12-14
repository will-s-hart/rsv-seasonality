# Official Japan holiday calendar on the pilot diagnosis weeks

6 December 2026 · Started from `502af720c573cd8828ca0a0000262ab7e99e005d`.

The Cabinet Office source gives 127 statutory holiday dates on the 365 NESID diagnosis weeks. This includes 100 weekdays and 48 complete training weeks with a weekday holiday. Both crossing weeks retain their holidays and their unassigned status. The exceptional 2019 accession calendar puts seven dates in diagnosis week 18 and the 6 May substitute holiday in week 19. [Coverage and scope](../notes/audits/weekly-reporting-qa-2013-2019.md#japan-statutory-holidays) · [Source and subset](../data/pilots/japan-holidays/)

Two source downloads and two subset builds matched byte for byte. An independent local date calculation matched all holiday assignments, and the generated calendar matched every native interval in the checksum-verified Japan weekly export. All 135 Python fixtures and Julia 1.11.2 setup passed. The calendar checks used week keys and holiday dates. [Replay](../scripts/japan_holiday_calendar.py)

Will can prespecify a holiday reporting sensitivity using the complete training weeks. Clinic schedules, participation, testing, and contact behaviour remain open explanations for any observed holiday pattern. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#initial-data-and-held-out-design)
