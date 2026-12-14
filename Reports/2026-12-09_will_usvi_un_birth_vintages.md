# Virgin Islands birth counts across UN and U.S. release vintages

9 December 2026 · Starting GitHub main `695fac813e1727280f653290edf181edaf0c982e` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The UN Demographic Yearbook first shows the U.S. Virgin Islands’ 2018 provisional count of 1,197 in its 2019 edition. Table 9 has no USVI row in the 2017 and 2018 editions. The 2019–2022 editions keep 1,197 under birth year 2018 and credit the U.S. National Center for Health Statistics (NCHS) National Vital Statistics Reports. The 2023 edition’s window starts in 2019. The U.S. final birth report specifically says USVI data were unavailable for 2018, as does the provisional report. The GHDx catalogue entry for 2018 points back to the Yearbook and gives only metadata. The 2018 source release and count definition still need confirmation. [UN 2019 Table 9](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2019/table09.pdf#page=3) · [NCHS final report](https://www.cdc.gov/nchs/data/nvsr/nvsr68/nvsr68_13-508.pdf#page=2) · [NCHS provisional report](https://www.cdc.gov/nchs/data/vsrr/vsrr-007-508.pdf#page=17) · [GHDx catalogue entry](https://ghdx.healthdata.org/record/united-states-america-united-states-virgin-islands-vital-registration-live-births-data-2018)

Four other UN years match the NCHS residence tables. The later pair supplies a second check against explicitly labeled local occurrence totals. The 2020 and 2021 comparisons fall outside the baseline. The apparent numerical match between the UN’s 2018 provisional entry and the NCHS 2016 occurrence total still leaves the UN entry’s source year and scope unresolved. [Baseline NCHS replay](../notes/audits/territorial-natality-2013-2019.md) · [Prior occurrence check](2026-12-08_will_usvi_occurrence_controls.md)

| Birth year | UN Table 9 | NCHS final maternal residence | Virgin Islands Title V Form 4 occurrence |
| --- | ---: | ---: | ---: |
| 2015 | 1,325 | 1,325 | 1,309 |
| 2016 | 1,187 | 1,187 | 1,167 |
| 2018 | 1,197 provisional | Unavailable | 976 |
| 2020 | 876 | 876 | 974 |
| 2021 | 903 | 903 | 906 |

Poppler and the downloadable spreadsheets agreed on the USVI row presence, birth-year columns, counts and provisional flag for all seven Yearbook editions checked. PyMuPDF independently reproduced the NCHS and Title V report values. The spreadsheet files for the 2018–2020 editions use XML and the others use binary Excel. The 26 natality fixtures and Git whitespace check passed. [NCHS 2020 final Table 6](https://www.cdc.gov/nchs/data/nvsr/nvsr70/nvsr70-17.pdf#page=21) · [NCHS 2021 final Table 6](https://www.cdc.gov/nchs/data/nvsr/nvsr72/nvsr72-01.pdf#page=22) · [Title V 2020 Form 4](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2022#page=155) · [Title V 2021 Form 4](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2023#page=138)

## Source receipts

The Yearbook PDF and spreadsheet files were retrieved on 9 December 2026. The USVI row, where present, is on PDF page 3.

| Edition | PDF SHA-256 | Spreadsheet SHA-256 |
| --- | --- | --- |
| 2017 [PDF](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2017/table09.pdf) [spreadsheet](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2017/table09.xls) | `c351560ff192b151bf2e0464f6a98cd36703d2b494570df8b6f6b41209b5e425` | `6ab49bfc95ee554289c3bc3721d8eb24f8356f8dc2335044ddc5417985a9d75d` |
| 2018 [PDF](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2018/table09.pdf) [spreadsheet](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2018/table09.xls) | `c99d9dd2bbe7fa73dc043dcf692f2d7a0f9459b01d76a2abe76bac8de41f2481` | `7e6f4d150314243973857fd60fa10de40b1dc7ae05d403a63a6688a6a542de49` |
| 2019 [PDF](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2019/table09.pdf) [spreadsheet](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2019/table09.xls) | `ef0a95a215f553aad453a223969a2c458f10bcc8a61093f15da55d5b8d7ba14e` | `10776593a219379a5e32c9d8c48120680e91ed242980a0d56c3836532b6bbaa4` |
| 2020 [PDF](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2020/table09.pdf) [spreadsheet](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2020/table09.xls) | `d8d78afa134ba70a90fcf50576312341ddef355fb76d286ef4685fcd8d8c6311` | `50a4c3851dc6a03bfbfda0e5649f78fad890a5f4aaad980906177c22f16a822f` |
| 2021 [PDF](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2021/table09.pdf) [spreadsheet](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2021/table09.xls) | `0dc1306e438796f58c88e48e1027f425e1ff396b5284a1fc865c3b4f5d9d2260` | `15fdd26ab50753288f67010ea0ed2c31204085c9c74875033662219dac8f1fa7` |
| 2022 [PDF](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2022/table09.pdf) [spreadsheet](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2022/table09.xls) | `4a164ced1f55a8970afabd3c632223f45328391e24429e1a4e686d83b08fff5e` | `ac495e38f29cfb221b32e4a7e90fca6ad3246da16c4f92302d50012c406fb5fb` |
| 2023 [PDF](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2023/table09.pdf) [spreadsheet](https://unstats.un.org/unsd/demographic-social/products/dyb/documents/dyb2023/table09.xls) | `169702d28ea07b5d88873da0c266d96538805cb6f38f394c0e2411d741430810` | `822035fe8c88f4690f4536968c377e316b525f86a35fe22db33c6785953d694a` |

| U.S. receipt | SHA-256 |
| --- | --- |
| [NCHS final 2018, p. 2](https://www.cdc.gov/nchs/data/nvsr/nvsr68/nvsr68_13-508.pdf#page=2) | `0885b1fecdc4834a0134b419a847eb412e96735db03d8b75650dbf3a7b9b5f32` |
| [NCHS final 2020, p. 21](https://www.cdc.gov/nchs/data/nvsr/nvsr70/nvsr70-17.pdf#page=21) | `9d0843e9da700ca4de03f1e889e019475fd31e006b761dadc95cc6a46ac4c322` |
| [NCHS final 2021, p. 22](https://www.cdc.gov/nchs/data/nvsr/nvsr72/nvsr72-01.pdf#page=22) | `0718d7f68dc10429f1eb9d5ddee0e6bd5db077363d77e892b32d7171875d8d1a` |
| [Virgin Islands Title V Form 4, 2020 birth year, p. 155](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2022#page=155) | `7cafe6b119594d2dbeef4cd9384413cb0ee2da3590c22603b74ebd03d995e048` |
| [Virgin Islands Title V Form 4, 2021 birth year, p. 138](https://mchb.tvisdata.hrsa.gov/Admin/FileUpload/DownloadStateUploadedPdf?filetype=PrintVersion&state=VI&year=2023#page=138) | `23a3d0f3bfbbc1351b6b52f6339a551d280df64f7e8e8139febc78a91e23ea27` |

Will can ask NCHS or the UN Statistics Division for the supplied table, issue date, birth year and geography definition for the provisional 1,197. The request to the territorial registrar can specify the five uncovered baseline years, 2013, 2014 and 2017–2019, and ask for birth month, maternal residence, occurrence location and coverage of out-of-territory deliveries. Will can reconcile any returned counts using the 2015–2016 residence controls. Torkel can keep full HHS Region 2 conditional on compatible natality controls and surveillance catchment evidence in #51. [Geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083) · [Region proposal](https://github.com/will-s-hart/rsv-seasonality/pull/51)
