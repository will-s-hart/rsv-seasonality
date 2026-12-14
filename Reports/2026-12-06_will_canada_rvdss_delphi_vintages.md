# Canadian weekly RVDSS reports and API vintages

6 December 2026 · Started from GitHub main `a58f0fe178457264d44c312d1c020cb2fb38b098`.

The first national Delphi issue matched both original PHAC counts on 224 of 226 consecutive dates from September 2015 to December 2019. One first issue has both RSV fields empty and another supplies an estimate from a later issue. The archived original PHAC PDFs verify integer counts on both dates. The last API issue differs from the original count pair on 222 dates and gives a fractional detection estimate on 219. [Source comparison and replay](../notes/audits/canada-rvdss-delphi-vintages.md)

Two independent API downloads matched on all eight query responses, including two empty early windows. The pinned replay matched all 226 Saturday and report-week keys to the PHAC subsets. An independent SQLite calculation matched all 6,199 issue rows and selected the same first and last rows. Fresh downloads of both official PDF alternatives matched their source pins. Changed copies of an API response and the PHAC extract were rejected.

The API's documented historical scope is wider than the returned national coverage in this replay. It adds no dates to the 42 unavailable early regional reports. Will can keep original integer counts for the reported-count analysis and compare separately with the retrospectively revised API estimates. Provincial and laboratory coverage and historical first-posted availability remain open. [Earlier PHAC archive](https://github.com/will-s-hart/rsv-seasonality/pull/97) · [Delphi versioning documentation](https://cmu-delphi.github.io/delphi-epidata/api/rvdss.html#data-versioning)
