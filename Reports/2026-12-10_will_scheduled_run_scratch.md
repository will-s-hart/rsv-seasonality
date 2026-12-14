# Scheduled runner checkout and temporary files

10 December 2026 · Starting GitHub main `50f109d64459bdbaf73a7c342d1468164d5e1b83`

The mounted checkout was at `ae194434acb72358f1d0ff839aaa3ff360dac635`. The 32 GiB overlay exhausted its available space during a fresh checkout and prevented the default launcher from starting until this run's partial clone was removed. A new isolated clone on the memory-backed volume recovered access to live main. Placing command temporary files and a writable Julia depot on the same volume let validation use the installed Julia 1.11.2 toolchain.

The [scheduled checklist](../.agents/skills/rsv-scheduled-run/SKILL.md#4-scratch-data-and-julia) now records the space check before cloning and the verified scratch setup. From a new scratch directory the example cloned the exact live main, passed Julia setup, and ran the Python fixtures using the scratch temporary directory. The main run also passed all 23 Julia root test sets and checked the original source and receiving release pins.

The overlay still had about 12 MiB available after recovery. The environment owner can reclaim verified duplicate generated files or increase persistent space. The scratch workaround is available for future runs that have access to a suitable volume.
