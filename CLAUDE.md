# Visa Days

iOS app (SwiftUI, iPhone only) that counts visa-free days for a Ukrainian passport and plans future trips.

- `docs/spec.md` is the source of truth. If code and spec disagree, or the spec is unclear, ask before choosing.
- Keep version 1 to what the spec lists. Do not add features.
- Use the examples under "Counting rules and examples" in the spec as unit tests for the day counting.
- Keep the counting logic separate from the UI so it can be tested alone.
- The app must stay usable when location access is refused.
- This repository may become public. Never commit real trips, personal details, API keys or signing files.
