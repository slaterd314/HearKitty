# Tracker acceptance matrix

Rows describe the development candidate. Verify each row in a running client before using it as a support claim. Record the installed build separately from the build returned by the game.

| Client | Class or form | Tracker key | Candidate reader | Live result |
| --- | --- | --- | --- | --- |
| Retail | Rogue | `COMBO_POINTS` | Player power | Pending |
| Retail | Druid in Cat Form | `COMBO_POINTS` | Player power | Pending |
| Retail | Paladin | `HOLY_POWER` | Player power | Pending |
| Retail | Windwalker Monk | `CHI` | Player power | Pending |
| Retail | Warlock | `SOUL_SHARDS` | Player power | Pending |
| Retail | Arcane Mage | `ARCANE_CHARGES` | Player power | Pending |
| Retail | Evoker | `ESSENCE` | Player power | Pending |
| Forever | Rogue | `COMBO_POINTS` | Target combo points | Pending |
| Forever | Druid in Cat Form | `COMBO_POINTS` | Target combo points | Pending |
| Classic Era | Rogue | `COMBO_POINTS` | Target combo points | Pending |
| Classic Era | Druid in Cat Form | `COMBO_POINTS` | Target combo points | Pending |
| Burning Crusade Classic Anniversary | Rogue | `COMBO_POINTS` | Target combo points | Pending |
| Burning Crusade Classic Anniversary | Druid in Cat Form | `COMBO_POINTS` | Target combo points | Pending |
| Mists of Pandaria Classic | Rogue | `COMBO_POINTS` | Target combo points | Pending |
| Mists of Pandaria Classic | Druid in Cat Form | `COMBO_POINTS` | Target combo points | Pending |
| Mists of Pandaria Classic | Paladin | `HOLY_POWER` | Player power | Pending |
| Mists of Pandaria Classic | Monk | `CHI` | Player power | Pending |
| Mists of Pandaria Classic | Warlock | `SOUL_SHARDS` | Player power | Pending |

Player power uses the corresponding explicit power enum. Target combo points use the count for the selected target. Both currently use `UnitPowerMax` with the same explicit enum for the cap. Record `UNIT_POWER_UPDATE`, `UNIT_POWER_FREQUENT`, `UNIT_MAXPOWER`, and context events when relevant.

## Evidence fields

- Client version, build, interface, project ID, region, and locale.
- Class/spec/form, tracker key, count reader, cap source, and actual event and token sequence.
- Context and reproduction steps. For target readers, include a swap between mobs with different counts, a no-target result, and a spend to a readable zero.
- Separate outcomes for current value and cap. Use readable, restricted, missing, or invalid. Record only readable numbers.
- Audible result, any Lua or taint error, and whether a silent baseline and later gain worked across transitions.

Record PvP preparation independently. Retail and Forever have a candidate public match-state signal. Legacy aura cues, threshold cues, mode-specific Classic Era variants, and additional Forever resources require their own verified rows before the candidate enables or advertises them.
