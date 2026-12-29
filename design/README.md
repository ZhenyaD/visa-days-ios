# Design

`visa-days.html` is the prototype made in Claude Design. Open it in a browser, or on a phone, to try it. The "Demo" button changes the date and the location. All trips in it are mock data.

`docs/spec.md` sets the logic. The prototype sets the look and behaviour. Where they differ, the spec wins.

## Not covered by the prototype

Build these from the spec:

| Case | What to do |
|---|---|
| Current country is not in the list (US 1 AC 6) | The prototype has no screen for it. Use the layout of a current country that is not tracked: country name, then the AC 6 message, with no button |
| "Turn on" in the location notice (US 1 AC 5) | iOS shows its permission prompt only once. After a refusal, open the app's page in iPhone Settings |
| Location never allowed (US 1 AC 5) | The prototype always knows a current country. Show only the "Turn on location" notice and the list |
| New entry straight after leaving (Rule 2) | `Engine.current` joins stays that touch, so a visa run does not restart the count. Follow Rule 2 |
| Past trips text (US 1 AC 3) | Do not name 180 days, because some areas use 365. Use the help text from the spec under the page title. A small card on Days left leads there until the first past trip, and can be closed |
| Extra conditions | Show the row only when the area has a condition. The list keeps each one short enough for one row |
| Flags | The prototype draws 9. The list has 66 areas, so use a complete set. The app uses circle-flags (MIT licence, see `VisaDays/ThirdPartyNotices.txt`) |
| Town | The prototype shows it next to the country. Put it on its own row under the country, in Trips and in Past trips |
| Trip dates | The prototype shortens dates within one month. Always show the month in both dates, see US 2 AC 1 |
| Single dates | The prototype shows "07 Jan 2027". Leave out the zero: "7 Jan 2027" |
| Reminder at 0 days | The prototype shows one. There are only two reminders: 14 and 7 days left |
| Undo message | The prototype shows it in white. Make it gray with light text |
| Navigation | The prototype has two text tabs and a white plus. Use three icons without text (Days left, Trips, Past trips) in a dark glass bar, and a round dark glass plus next to it. Each icon needs a VoiceOver label |
| Past trips | The prototype shows them in a card at the bottom of the dashboard. They have their own page, with a short text under the title. The "Add past trip" button is there only while the page is empty |
| Page titles | The prototype has none on the dashboard. Every page has one, with a small gray help text under it (see "Navigation" in the spec) |
| Empty pages | The prototype shows a title and a text on them. Follow the "empty page" text in the spec: one main button |
| Long names | "Saint Vincent and the Grenadines" is cut on the dashboard and in Trips. Let it wrap |

## Data fields

The prototype uses short names. The app reads `data/visa-free-areas.json`.

| Prototype | App list |
|---|---|
| `days` | `daysAllowed` |
| `rule: 'rolling'` | `ruleType: "rolling_window"` |
| `rule: 'entry'` | `ruleType: "per_entry"` |
| `window` | `windowDays` |
| `note` | `condition` |
| `source` | `sourceUrl` |
| `checked` | `lastChecked` |

Use `countryCodes` to match the detected country to an area.

## Location

iOS does not guarantee a background check at a fixed time each day. Test this on a real iPhone before building the screens, and let the missed days rule (US 1 AC 5) cover the gaps. The permission message must say why location is needed and must match what the app really does.
