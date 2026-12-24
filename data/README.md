# Visa-free areas list

Both files apply to the Ukrainian passport only and are updated monthly.

| File | Contents |
|---|---|
| `visa-free-areas.json` | The app's list. Holds only areas confirmed by an official source |
| `unconfirmed-areas.json` | Areas waiting for an official source. The app must not read this file |

Keep the structure stable, and raise `schemaVersion` if it has to change.

## Fields of each area

Both files use the same fields under `areas`.

| Field | Meaning |
|---|---|
| `id` | Permanent name used by the app. Never change or reuse it |
| `name` | Name shown to the user |
| `countryCodes` | ISO 3166-1 codes the area covers. Schengen is one area with many codes |
| `entryType` | `visa_free`, `visa_on_arrival`, `e_visa` or `online_authorisation` |
| `ruleType` | `rolling_window` (e.g. 90 in 180) or `per_entry` (e.g. 30 per entry) |
| `daysAllowed` | Days allowed in the window, or per entry. Any number |
| `windowDays` | Length of the window. Any number, or `null` for `per_entry` |
| `condition` | Extra condition shown to the user as information, or `null`. In `unconfirmed-areas.json`, the reason the area is not confirmed |
| `sourceUrl` | Page the entry is based on. Always official in `visa-free-areas.json` |
| `lastChecked` | Date the source was last read, YYYY-MM-DD |

`noLimitFound` in `unconfirmed-areas.json` holds countries that may qualify but have no known day limit.

## Update rules

- Include an area only if no embassy visit is needed.
- An area is confirmed only when an official source (a government or embassy website) gives both the way of entry and the number of days.
- If two official sources disagree, follow the destination's own official site. If it does not settle it, the area is not confirmed.
- If an official source gives days but no window, use `per_entry`.
- Check the areas in `unconfirmed-areas.json` again on every update. When an official source confirms one, propose moving it to `visa-free-areas.json`.
- If an area in the app's list is no longer confirmed, propose moving it to `unconfirmed-areas.json`.
- Propose every change as a pull request. Nothing changes in the app's list until the repository owner approves it.
- Change `lastChecked` only for sources that were actually opened. Set `lastUpdated` on every update.
- If a source cannot be opened, keep the old values and say so in the pull request.
