# Compatibility candidate acceptance

## Candidate and checks

- Candidate implementation revision `f25db09`.
- Local archive `dist/HearKitty-candidate-r2.zip`, built with `python dev/package.py dist/HearKitty-candidate-r2.zip`.
- SHA-256 `1ae5cf632991071922d9a2e878979875d3f34e6877b0ad468bd9d8724eaf5a2c`.
- Archive inspection passed for 25 runtime files, including eight Marcato tracks and two textures. The ZIP has one `HearKitty` root and excludes tests and development tooling.
- Lua 5.1 checks passed against files extracted from this exact archive. Run `lua tests/run.lua` and `lua tests/locales.lua` with the repository fixtures. The recorded run used Lupa's Lua 5.1 interpreter. It passed 19 regression cases and verified all 11 declared locale mappings.
- Revision 2 subscribes to `UNIT_POWER_FREQUENT` for player-bound trackers as well as `UNIT_POWER_UPDATE`. The original archive remains available as `dist/HearKitty-candidate.zip` (SHA-256 `15a8bea88ec2e860312505b69bafe2627bbe412195b4351fc8427d8c7534ba4d`) for matching any results already gathered.

## Live verification

The installed builds below came from `.build.info`. Live game identity, XML loading, settings, event delivery, actual secret values and taint, and audible cues are pending on all five rows.

| Client | Installed build | Package and settings | Gameplay |
| --- | --- | --- | --- |
| Retail | `12.1.5.70961` | Pending | Pending |
| Forever | `1.60.1.71139` | Revision 1 installed. In-client settings pending. | Pending |
| Classic Era | `1.15.9.70576` | Pending | Pending |
| Burning Crusade Classic Anniversary | `2.5.6.70577` | Pending | Pending |
| Mists of Pandaria Classic | `5.5.4.71089` | Pending | Pending |

On November 30, 2026, all 25 files in the original candidate ZIP matched the files under Forever's `Interface/AddOns/HearKitty` byte for byte. The running process was Forever's `Wow.exe`. This verifies which candidate was installed. Addon initialization and gameplay still require in-client evidence.

1. Install the candidate on a test client with out-of-date addons disabled. Preserve the existing addon folder and saved variables when testing an upgrade. Record all four returns of `GetBuildInfo()`, project ID, and locale. Recheck the build after any maintenance.
2. Open `/hearkitty` and hear a preview on Master and SFX. Verify the AddOns settings entry, defaults, clean login, reload persistence, another locale, a real dependent sound pack, and coexistence with Pawn or another VgerCore consumer where available.
3. For Rogue and cat-form Druid, record outdoor, instanced, and available PvP results for a gain, spend, cap, target swap or loss, and form change. Check secrecy boundaries and repeat with debug enabled. Confirm silent reseeding and no Lua or taint errors. Add separate rows for any other advertised class resource or native audio option.
4. Record the archive hash with each run and distinguish unavailable content from failed behavior. Finalize support wording only for gameplay observed on the recorded build.

For a preliminary reader and event trace, install the separate `dist/HearKittyProbe.zip` development addon. Its source is on `subtask/01-03-exercise-combo-mechanics`. The `/hearkittyprobe` command toggles chat output for client identity, readable resource values, and target and power event order. Keep that probe outside the runtime ZIP.
