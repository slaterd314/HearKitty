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

## Combo point source evidence

| Client | Candidate count and cap | Candidate events | In-game evidence |
| --- | --- | --- | --- |
| Retail | Player-bound `UnitPower` and `UnitPowerMax` with the combo enum | Candidate listens for `UNIT_POWER_UPDATE`, `UNIT_POWER_FREQUENT`, and `UNIT_MAXPOWER`. Blizzard's class resource mixin registers the latter two. | General smoke pass reported for revision 2 on build `12.1.5.70961`. Detailed event and resource scenarios pending. |
| Forever | Exported UI uses target-bound `GetComboPoints`, with `UnitPowerMax` on the class resource mixin. Addon-visible values remain subject to restrictions. | Exported UI registers `PLAYER_TARGET_CHANGED`, `COMBO_TARGET_CHANGED`, `UNIT_POWER_FREQUENT`, and `UNIT_MAXPOWER`. Trace both power update events. | Basic combo tones confirmed on revision 1 and a general smoke pass reported on revision 2, both on build `1.60.1.71139`. Class/form, event ordering, target changes, and secrecy contexts pending. |
| Era, Anniversary, Mists | Target-bound `GetComboPoints`; cap from `UnitPowerMax` with the combo enum | Blizzard's frame listens for `PLAYER_TARGET_CHANGED`, `COMBO_TARGET_CHANGED`, `UNIT_POWER_FREQUENT`, and `UNIT_MAXPOWER` | Live testing explicitly deferred on all three. |

The Classic rows are based on Blizzard's frame implementations. The Forever API lists the target-based reader and marks the result as potentially secret. The exact event order and addon-visible values remain to be measured on each build. [Era UI](https://raw.githubusercontent.com/Gethe/wow-ui-source/classic_era/Interface/AddOns/Blizzard_UnitFrame/Classic/ComboFrame.lua#L6) · [Anniversary UI](https://raw.githubusercontent.com/Gethe/wow-ui-source/classic_anniversary/Interface/AddOns/Blizzard_UnitFrame/Classic/ComboFrame.lua#L7) · [Mists UI](https://raw.githubusercontent.com/Gethe/wow-ui-source/classic/Interface/AddOns/Blizzard_UnitFrame/Classic/ComboFrame.lua#L6) · [Forever Unit API](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua#L86)

The archived Blizzard UI export for installed Forever build `1.60.1.71139` identifies project ID 18, follows the selected target through `GetComboPoints`, and includes the dropdown template through the shared XML manifest. The export establishes the API and UI design. In-game validation is still needed for the packaged addon's actual loading, timing, and audio. [Forever project ID](https://github.com/reckhou/WoWBlzCode/blob/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_ProjectConstants/Camelot/ProjectConstants.lua) · [Forever combo bar](https://github.com/reckhou/WoWBlzCode/blob/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_UnitFrame/Camelot/TargetBoundComboPointBar.lua) · [Forever shared XML manifest](https://github.com/reckhou/WoWBlzCode/blob/1b05ef13b99e97474cab1954e97a94ea20376d6d/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_SharedXML/Blizzard_SharedXML.toc#L216) · [Retail class resource mixin](https://github.com/Gethe/wow-ui-source/blob/ab5cb850a3f65e742959e379c4689353a2f4549f/Interface/AddOns/Blizzard_UnitFrame/Mainline/ClassResourceBarTemplate.lua#L113)

For each target, start the probe on a Rogue and a cat-form Druid. Use a world transition to observe seeding, then generate, spend, swap between targets with different counts, clear the target, and leave and reenter cat form. Repeat representative cases outdoors, in an instance, and in available PvP. Record event order and separately record count and cap readability. The fallback when no target exists must report unavailable, while spending to zero on a valid target must report zero.
