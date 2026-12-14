# Japan RSV billing check

3 December 2026. Started from main `ae194434acb72358f1d0ff839aaa3ff360dac635`.

Japan's September 2019 antigen billing peak in both care settings agrees with the September sentinel-notification peak over April–November. At fiscal-year resolution, outpatient changes agree with sentinel changes in four of four national comparisons, two of four in Hokkaido and three of four in Okinawa. From FY2017 to FY2018 both outpatient and inpatient billing rose in both prefectures while their notifications fell. The comparison bounds counts in weeks crossing month or fiscal-year boundaries. [Results and reproduction](../notes/audits/japan-ndb-billing-comparison.md)

All 29 official surveillance sources matched their pins and passed the source audit. Both committed billing files matched their pins. The MHLW replay verified all 13 workbooks and reproduced the committed 1,056-row CSV byte for byte. A separate calendar-day calculation reproduced the fiscal bounds, change directions and September peaks. The billing records support a retrospective timing check. Will needs designated sentinel site testing or participation records to evaluate a weekly adjustment. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#japan-antigen-billing-and-sentinel-reports)
