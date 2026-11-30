# Hear Kitty compatibility evidence

## Client inventory

The active US product rows in the installed Blizzard `.build.info` were checked on November 30, 2026. These rows establish installed builds. The expected interface values below still require confirmation from the fourth return of `GetBuildInfo()` in each running client.

| Client | Product | Folder | Installed version and build | Expected interface | In-client identity |
| --- | --- | --- | --- | --- | --- |
| Retail / Midnight | `wow` | `_retail_` | `12.1.5.70961` | `120105` | Pending |
| Forever | `wowf` | `_forever_` | `1.60.1.71139` | `16001` | Pending |
| Classic Era | `wow_classic_era` | `_classic_era_` | `1.15.9.70576` | `11509` | Pending |
| Burning Crusade Classic Anniversary | `wow_anniversary` | `_anniversary_` | `2.5.6.70577` | `20506` | Pending |
| Mists of Pandaria Classic | `wow_classic` | `_classic_` | `5.5.4.71089` | `50504` | Pending |

For each in-client result, record the version, build, build date, interface, project ID and matching constant, region, and text locale. Recheck Retail against the build used for release.

## Development trace

Install the [HearKittyProbe](HearKittyProbe/HearKittyProbe.toc) folder into a test client's AddOns directory. Run `/hearkittyprobe` to start or stop tracing. The probe prints client identity, readable combo point counts, and fixed labels for restricted or unavailable results. Its target generation increases on `PLAYER_TARGET_CHANGED`, and its sequence numbers show event ordering without unit names or IDs. This probe is a separate development addon and must stay outside the runtime package.
