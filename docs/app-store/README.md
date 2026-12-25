# App Store files

- `site/`: the public support page and privacy policy. Apple needs both at public web addresses. Before publishing, replace `DEVELOPER_NAME`, `CONTACT_EMAIL` and `EFFECTIVE_DATE`.
- The app links to `https://zhenyad.github.io/visa-days/privacy.html` and looks for list updates at `https://zhenyad.github.io/visa-days/visa-free-areas.json`. If the pages move, change `DaysLeftView.swift` and `AreaListSource.swift`.
- `screenshot-data.json`: invented trips for the App Store screenshots. In the simulator, save it as `Library/Application Support/visa-days.json` in the app's data folder before the first launch, allow location, and set the simulated location to Antalya (36.8969, 30.7133). If the screenshots are taken after 19 January 2027, move the dates forward first.
