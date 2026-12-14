# Exact annual Japan reporting denominators

6 December 2026 · Started from `502af720c573cd8828ca0a0000262ab7e99e005d`.

Japan’s national reports increased from 591.29 to 614.00 per 1,000 designated paediatric sentinel-site weeks from 2013 to 2014. The pinned annual denominators are 163,415 and 163,508 site-weeks, respectively. Both US PCR positivity summaries fell on their original matched support, making this comparison a disagreement under both weightings. Across all six adjacent-year contrasts the directions agree once under equal US weights and four times under count pooling. [Exact denominators](../notes/audits/japan-annual-sentinel-volume-2013-2019.md#exact-weekly-aggregation) · [Japan–US comparison](../notes/audits/japan-us-annual-reporting-directions-2013-2019.md)

The replay verified all 29 source pins and reconciled national case and site counts to all 47 prefectures across 365 weeks. A separate read of the legacy workbook and six OOXML worksheets reproduced all seven denominators. Independent PCR tabulation reproduced the matched 520 cells per year and all six contrasts. Both exact-mode tables matched the notes and both earlier default commands reproduced their output byte for byte. All 135 Python fixtures and Julia 1.11.2 setup passed. [Source pins](../scripts/surveillance_sources.sha256)

These are retrospective reporting summaries. Will can use the verified counts as weekly input and assess how reporting sensitivities affect the pilot. Weekly active reporting, patient catchment and testing eligibility remain unresolved. [Weekly reporting QA](../notes/audits/weekly-reporting-qa-2013-2019.md)
