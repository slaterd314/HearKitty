# Compatibility candidate acceptance

## Candidate and checks

- Candidate implementation revision `f25db09`.
- Local archive `dist/HearKitty-candidate-r2.zip`, built with `python dev/package.py dist/HearKitty-candidate-r2.zip`.
- SHA-256 `1ae5cf632991071922d9a2e878979875d3f34e6877b0ad468bd9d8724eaf5a2c`.
- Archive inspection passed for 25 runtime files, including eight Marcato tracks and two textures. The ZIP has one `HearKitty` root and excludes tests and development tooling.
- The packaged `HearKittyOptions.xml` passed XML Schema validation against Blizzard's UI schemas for all five client branches. The schema pass covers markup structure. Template registration and widget behavior remain in-client checks. [Retail schema](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Forever schema](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Classic Era schema](https://github.com/Gethe/wow-ui-source/blob/classic_era/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Anniversary schema](https://github.com/Gethe/wow-ui-source/blob/classic_anniversary/Interface/AddOns/Blizzard_SharedXML/UI.xsd) · [Mists schema](https://github.com/Gethe/wow-ui-source/blob/classic/Interface/AddOns/Blizzard_SharedXML/UI.xsd)
- Lua 5.1 checks passed against files extracted from this exact archive. Run `lua tests/run.lua` and `lua tests/locales.lua` with the repository fixtures. The latest run used Lupa's Lua 5.1 interpreter and passed 22 regression cases and all 11 declared locale mappings. The expanded suite checks the secondary-resource token and explicit power enum for every Retail and Mists candidate, plus Retail specialization changes and zero-Essence cue suppression.
- A Lua 5.1 interoperability check loaded the official Volume 3 sound-pack registrations. All six packs registered, could be selected, and emitted a preview call to an existing Ogg file from that pack. The local Retail Pawn copy of VgerCore also co-loaded without replacing the active shared library table. These checks covered registration and playback calls. In-client coexistence and audible output remain part of the live matrix. [Official Volume 3 sound packs for Retail 12.1.5](https://www.curseforge.com/wow/addons/hear-kitty-alt-volume/files/9167404)
- Revision 2 subscribes to `UNIT_POWER_FREQUENT` for player-bound trackers as well as `UNIT_POWER_UPDATE`. The original archive remains available as `dist/HearKitty-candidate.zip` (SHA-256 `15a8bea88ec2e860312505b69bafe2627bbe412195b4351fc8427d8c7534ba4d`) for matching any results already gathered.

## Live verification

The installed builds below came from `.build.info`. Retail and Forever have a user-reported smoke pass on revision 2. The maintainer deferred live testing of the three Classic clients. Detailed Retail and Forever context checks remain open.

| Client | Installed build | Package and settings | Gameplay |
| --- | --- | --- | --- |
| Retail | `12.1.5.70961` | Revision 2 startup and saved options verified. Tester reported that the addon worked. | General smoke pass on revision 2. Class, exact cues, and restricted contexts were not reported. |
| Forever | `1.60.1.71139` | Revision 2 startup and saved options verified. Tester reported that the addon worked. | General smoke pass on revision 2. Revision 1 additionally had explicit confirmation of audible combo-point tones. Specific revision 2 scenarios remain open. |
| Classic Era | `1.15.9.70576` | Revision 2 clean install verified on disk. In-client settings deferred. | Deferred |
| Burning Crusade Classic Anniversary | `2.5.6.70577` | Revision 2 clean install verified on disk. In-client settings deferred. | Deferred |
| Mists of Pandaria Classic | `5.5.4.71089` | Revision 2 was staged and verified. The current addon directory has a standalone Mists manifest and six differences from revision 2, including Lua files. | Deferred. Re-stage revision 2 before testing it. |

On November 30, 2026, all 25 files in the original candidate ZIP matched the files under Forever's `Interface/AddOns/HearKitty` byte for byte. The running executable reported product version `1.60.1.71139`. At 3:04 p.m. ET, the client wrote a new per-character `KittyOptions` table with the five expected fields. The in-game tester confirmed the Settings panel, preview, and combo-point tones on that archive.

The tester later reported that Retail and Forever both worked. All 25 installed files in those two clients matched revision 2. Retail wrote a complete per-character `KittyOptions` table at 4:06 p.m. ET and Forever did the same at 4:09 p.m. ET. This verifies startup and the settings write on the matching archive. The tester's report establishes a general live smoke result. Target switches, restricted combat, alternate locale, and specific cues remain separate cases.

Revision 2 was initially staged in all five installed clients. Each install matched all 25 ZIP members byte for byte after restoring normal `AddOns` permission inheritance on the staged copies. Classic Era and Anniversary used empty addon slots. In Retail, Forever, and Mists, the previous addon folder was backed up at `Interface/HearKitty-before-compatibility-r2`, outside `AddOns`. All character saved variables were left in place. A later check found 19 of 25 matching archive members in Mists, with a standalone `50504` manifest. Restore a previous addon while WoW is closed by moving the candidate folder out of `AddOns` and moving the backup back to `Interface/AddOns/HearKitty`.

1. Install the candidate on a test client with out-of-date addons disabled. Preserve the existing addon folder and saved variables when testing an upgrade. Record all four returns of `GetBuildInfo()`, project ID, and locale. Recheck the build after any maintenance.
2. Open `/hearkitty` and hear a preview on Master and SFX. Verify the AddOns settings entry, defaults, clean login, reload persistence, another locale, a real dependent sound pack, and coexistence with Pawn or another VgerCore consumer where available.
3. For Rogue and cat-form Druid, record outdoor, instanced, and available PvP results for a gain, spend, cap, target swap or loss, and form change. Check secrecy boundaries and repeat with debug enabled. Confirm silent reseeding and no Lua or taint errors. Add separate rows for any other advertised class resource or native audio option.
4. Record the archive hash with each run and distinguish unavailable content from failed behavior. Finalize support wording only for gameplay observed on the recorded build.

For a preliminary reader and event trace, install the separate `dist/HearKittyProbe.zip` development addon. Its source is on `subtask/01-03-exercise-combo-mechanics`. The `/hearkittyprobe` command toggles chat output for client identity, readable resource values, and target and power event order. Keep that probe outside the runtime ZIP.

## Development handoff

Revision 2 is the reference build for the merged development work. Retail and Forever have live smoke coverage. Classic Era, Anniversary, and Mists remain unverified in-game under the maintainer's decision to test them later. The general smoke results do not certify the per-tracker or restricted-combat scenarios. Use the same archive hash when resuming the matrix. Public release and broader compatibility claims remain pending.
