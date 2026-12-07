# ERA5 replay with a versioned netCDF library

4 December 2026 · Starting main `75f1bebedda06d015b350532866abe9e4b0e3193` · Branch base `295dd5b5939de790eb032c6c5634a83f22b5f8fd` · [Issue #22](https://github.com/will-s-hart/rsv-seasonality/issues/22)

The scheduled runner exposes `libnetcdf.so.22` without the unversioned `libnetcdf.so` name. The replay on the branch base reproduced the loader error with the earlier temporary alias disabled. The new `RSV_NETCDF_LIBRARY` setting accepts the installed library path. The original command still uses its default loader name when that variable is unset. [Pilot run instructions](../data/pilots/era5/README.md)

The versioned-path replay ran without the alias and matched all 63 rows byte for byte. So did the default-name replay with a local alias. An invalid explicit path produced the expected loader error. Julia 1.11.2 setup, all 18 Julia test sets, and Git whitespace checks passed. The setting applies to this diagnostic. The runner administrator only needs to provide the installed path to scheduled commands that use it. [Independent pilot replay review](https://github.com/will-s-hart/rsv-seasonality/pull/61#pullrequestreview-6193181547)
