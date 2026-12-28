# Visa Days

An iOS app that counts the visa-free days left in each country or area and helps plan future trips. It is made for digital nomads travelling with a Ukrainian passport.

**Status:** version 1 is built and tested on a real iPhone. Next: the App Store.

## What version 1 does

- **A selected list:** 70 countries and areas, mainly in Europe, the Middle East, Asia and the Americas. Not every visa-free country is included.
- **Days left:** days used, days left and the "must leave by" date for each area you add.
- **Future trips:** plan ahead and see whether each trip fits the limit, visa-free or with an electronic visa.
- **Past trips:** add recent trips once, so the days left are correct.
- **Automatic counting:** the app uses your location to update the days.
- **Notifications:** reminders at 14 and 7 days left.

The full requirements, counting rules and worked examples are in the [product spec](docs/spec.md).

## Roadmap

- [x] Product spec
- [x] Design in Claude Design
- [x] App build in SwiftUI with Claude Code
- [x] Testing on a real iPhone
- [ ] App Store

## Repository

| Path | Contents |
|---|---|
| `VisaDays.xcodeproj`, `VisaDays/` | The app: screens, location and notifications. Open the project in Xcode 27 |
| `VisaDaysCore/` | The day counting, separate from the screens. Run its tests with `swift test` in this folder |
| `docs/spec.md` | Product requirements, acceptance criteria and counting rules |
| `design/visa-days.html` | Clickable prototype made in Claude Design, with mock data |
| `data/visa-free-areas.json` | Confirmed day limits per area for a Ukrainian passport, with sources |
| `data/unconfirmed-areas.json` | Areas waiting for an official source, not used by the app |
| `CLAUDE.md` | Project rules for Claude Code |

The app is a planning aid, not legal advice. Always check the official source before you travel.
