# App Store files

- `../index.html` and `../privacy.html`: the public support page and privacy policy, for GitHub Pages (branch `main`, folder `/docs`). Apple needs both at public web addresses. Before publishing, replace `DEVELOPER_NAME` and `EFFECTIVE_DATE` in `privacy.html`.
- The app links to `https://zhenyad.github.io/visa-days-ios/privacy.html`. If the page moves, change `DaysLeftView.swift`.
- `screenshot-data.json`: invented trips for the App Store screenshots. In the simulator, save it as `Library/Application Support/visa-days.json` in the app's data folder before the first launch, allow location, and set the simulated location to Antalya (36.8969, 30.7133). If the screenshots are taken after 19 January 2027, move the dates forward first.
- `screenshots/raw/`: pictures from the simulator. `screenshots/final/`: the same pictures with captions, ready to upload (6.9 is 1320 x 2868, 6.3 is 1206 x 2622).
