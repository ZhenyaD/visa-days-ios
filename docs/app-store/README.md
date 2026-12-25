# App Store files

- `site/`: the public support page and privacy policy. Apple needs both at public web addresses. Before publishing, replace `DEVELOPER_NAME`, `CONTACT_EMAIL` and `EFFECTIVE_DATE`.
- The app links to `https://zhenyad.github.io/visa-days/privacy.html` and looks for list updates at `https://zhenyad.github.io/visa-days/visa-free-areas.json`. If the pages move, change `DaysLeftView.swift` and `AreaListSource.swift`.
