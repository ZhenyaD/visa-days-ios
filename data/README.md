# Visa-free areas list

`visa-free-areas.json` is the only copy of the list the app reads. It applies to the Ukrainian passport only and is updated monthly. Keep the structure stable, and raise `schemaVersion` if it has to change.

## Fields of each area

| Field | Meaning |
|---|---|
| `id` | Permanent name used by the app. Never change or reuse it |
| `name` | Name shown to the user |
| `countryCodes` | ISO 3166-1 codes the area covers. Schengen is one area with many codes |
| `entryType` | `visa_free`, `visa_on_arrival`, `e_visa` or `online_authorisation` |
| `ruleType` | `rolling_window` (e.g. 90 in 180) or `per_entry` (e.g. 30 per entry) |
| `daysAllowed` | Days allowed in the window, or per entry |
| `windowDays` | Length of the window. `null` for `per_entry` |
| `condition` | Extra condition shown to the user as information, or `null` |
| `status` | `confirmed` or `unconfirmed` |
| `sourceUrl` | Page the entry is based on. Official for every `confirmed` area |
| `lastChecked` | Date the source was last read, YYYY-MM-DD |

`unresolved` holds countries that may qualify but have no known day limit.

## Update rules

- Include an area only if no embassy visit is needed.
- Use `confirmed` only when an official source (a government or embassy website) gives both the way of entry and the number of days.
- If two sources disagree and the destination's own official site does not settle it, use the shorter limit and `unconfirmed`, and explain it in `condition`.
- If an official source gives days but no window, use `per_entry`.
- Change `lastChecked` only for sources that were actually opened. Set `lastUpdated` on every update.
- If a source cannot be opened, keep the old values.
