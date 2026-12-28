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
| `condition` | Optional. A short extra condition shown in one row, at most 28 characters, or `null`. In `unconfirmed-areas.json`, the reason the area is not confirmed, of any length |
| `conditionDetails` | Only in `visa-free-areas.json`. The full wording and notes behind `condition`, or `null`. The app does not show it |
| `sourceUrl` | Page the entry is based on. Always official in `visa-free-areas.json` |
| `lastChecked` | Date the source was last read, YYYY-MM-DD |

## Update rules

- Include an area only if no embassy visit is needed.
- An area is confirmed only when an official source (a government or embassy website) gives both the way of entry and the number of days.
- If two official sources disagree, follow the destination's own official site. If it does not settle it, the area is not confirmed.
- If an official source gives days but no window, use `per_entry`.
- Check the areas in `unconfirmed-areas.json` again on every update. When an official source confirms one and it fits the selection, propose moving it to `visa-free-areas.json`.
- If an area in the app's list is no longer confirmed, propose moving it to `unconfirmed-areas.json`.
- The app's list is a selection for digital nomads who combine places in Europe, the Middle East, Asia and the Americas on long trips. It does not try to cover every visa-free country, and the repository owner decides what belongs in it.
- Never add these to either file, because the repository owner excluded them, and do not propose them again: Azerbaijan, Belarus, Brunei, Colombia, Eswatini, Guatemala, Haiti, Honduras, Iran, Kazakhstan, Kyrgyzstan, Lebanon, Mayotte, Mongolia, Mozambique, Namibia, Nepal, Russia, Rwanda, Senegal, Tajikistan, Turkmenistan, Uzbekistan.
- Set `condition` only when it changes the number of days, the period, or how often someone can enter, e.g. "2 land entries per year", or when an online form or permit is needed before an otherwise visa-free trip. Use `null` for everything else: passport validity, purpose of the trip, extensions, documents, registration, and texts that only explain how a period runs. Notes can go in `conditionDetails`.
- Propose every change as a pull request. Nothing changes in the app's list until the repository owner approves it.
- Change `lastChecked` only for sources that were actually opened. Set `lastUpdated` on every update.
- If a source cannot be opened, keep the old values and say so in the pull request.
