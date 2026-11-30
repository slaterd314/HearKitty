# Compatibility candidate acceptance

## Candidate and checks

- Candidate implementation revision `f25db09`.
- Local archive `dist/HearKitty-candidate-r2.zip`, built with `python dev/package.py dist/HearKitty-candidate-r2.zip`.
- SHA-256 `1ae5cf632991071922d9a2e878979875d3f34e6877b0ad468bd9d8724eaf5a2c`.
- Archive inspection passed for 25 runtime files, including eight Marcato tracks and two textures. The ZIP has one `HearKitty` root and excludes tests and development tooling.
- The packaged `HearKittyOptions.xml` passed XML Schema validation against Blizzard's UI schemas for all five client branches. The schema pass covers markup structure. Template registration and widget behavior remain in-client checks. [Retail schema](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Forever schema](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Classic Era schema](https://github.com/Gethe/wow-ui-source/blob/classic_era/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Anniversary schema](https://github.com/Gethe/wow-ui-source/blob/classic_anniversary/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Mists schema](https://github.com/Gethe/wow-ui-source/blob/classic/Interface/AddOns/Blizzard_SharedXML/UI.xsd)
- Lua 5.1 checks passed against files extracted from this exact archive. Run `lua tests/run.lua` and `lua tests/locales.lua` with the repository fixtures. The latest run used Lupa's Lua 5.1 interpreter and passed 22 regression cases and all 11 declared locale mappings. The expanded suite checks the secondary-resource token and explicit power enum for every Retail and Mists candidate, plus Retail specialization changes and zero-Essence cue suppression.
- Revision 2 subscribes to `UNIT_POWER_FREQUENT` for player-bound trackers as well as `UNIT_POWER_UPDATE`. The original archive remains available as `dist/HearKitty-candidate.zip` (SHA-256 `15a8bea88ec2e860312505b69bafe2627bbe412195b4351fc8427d8c7534ba4d`) for matching any results already gathered.

## Live verification

The installed builds below came from `.build.info`. The Forever row includes a live smoke test on the original candidate. The broader context checks and the revised candidate checks remain open.

| Client | Installed build | Package and settings | Gameplay |
| --- | --- | --- | --- |
| Retail | `12.1.5.70961` | Revision 2 installed. In-client settings pending. | Pending |
| Forever | `1.60.1.71139` | Revision 2 installed. Revision 1 initialized and passed Settings and sound preview. | Tester confirmed audible combo-point tones on revision 1. Revision 2, class, event sequence, and combat-context details pending. |
| Classic Era | `1.15.9.70576` | Revision 2 clean install verified on disk. In-client settings pending. | Pending |
| Burning Crusade Classic Anniversary | `2.5.6.70577` | Revision 2 clean install verified on disk. In-client settings pending. | Pending |
| Mists of Pandaria Classic | `5.5.4.71089` | Revision 2 installed. In-client settings pending. | Pending |

On November 30, 2026, all 25 files in the original candidate ZIP matched the files under Forever's `Interface/AddOns/HearKitty` byte for byte. The running executable reported product version `1.60.1.71139`. At 3:04 p.m. ET, the client wrote a new per-character `KittyOptions` table with the five expected fields. The in-game tester confirmed the Settings panel, preview, and combo-point tones. These results cover the original candidate. Target changes, extended combat and secrecy cases, alternate locale, and revision 2 still need separate results.

Revision 2 is now staged in all five installed clients. Each install matched all 25 ZIP members byte for byte after restoring normal `AddOns` permission inheritance on the staged copies. Classic Era and Anniversary used empty addon slots. In Retail, Forever, and Mists, the previous addon folder is backed up at `Interface/HearKitty-before-compatibility-r2`, outside `AddOns`. All character saved variables were left in place. To restore a previous addon while WoW is closed, move the candidate folder out of `AddOns`, then move the backup back to `Interface/AddOns/HearKitty`.

1. Install the candidate on a test client with out-of-date addons disabled. Preserve the existing addon folder and saved variables when testing an upgrade. Record all four returns of `GetBuildInfo()`, project ID, and locale. Recheck the build after any maintenance.
2. Open `/hearkitty` and hear a preview on Master and SFX. Verify the AddOns settings entry, defaults, clean login, reload persistence, another locale, a real dependent sound pack, and coexistence with Pawn or another VgerCore consumer where available.
3. For Rogue and cat-form Druid, record outdoor, instanced, and available PvP results for a gain, spend, cap, target swap or loss, and form change. Check secrecy boundaries and repeat with debug enabled. Confirm silent reseeding and no Lua or taint errors. Add separate rows for any other advertised class resource or native audio option.
4. Record the archive hash with each run and distinguish unavailable content from failed behavior. Finalize support wording only for gameplay observed on the recorded build.

For a preliminary reader and event trace, install the separate `dist/HearKittyProbe.zip` development addon. Its source is on `subtask/01-03-exercise-combo-mechanics`. The `/hearkittyprobe` command toggles chat output for client identity, readable resource values, and target and power event order. Keep that probe outside the runtime ZIP.
