# PRD

**Product:**  
Visa days calculator mobile app. It counts the number of days left in each country and helps to plan future trips.

**Target audience:**  
Digital nomads with Ukrainian citizenship who travel constantly and would like to avoid applying for visas.

**Visa-free definition:**  
No embassy visit with a physical passport is needed. Online forms, e-visas and visas on arrival count as visa-free. Visas that require an embassy visit (e.g. US, UK) do not.

**Platform:**  
iOS

**User Activities:**

1. Days left (the dashboard):
- View the current number of visa-free days in selected countries.
- Add countries to the list.
- Remove countries from the list.

2. Future trips:
- Create future trips to view future visa-free days.
- Edit future trips.
- Delete future trips.

3. Past trips:
- Add, edit and delete past trips to correct the current number of visa-free days left (low priority, usually done once after installing the app).

**Navigation:**  
Three pages: Days left (the dashboard), Trips (future trips) and Past trips. The bar at the bottom shows an icon for each page without text, and the page title says where the user is. The plus button next to the bar adds what the open page lists: a country, a future trip or a past trip.

Each page has a small gray help text under the title, two rows at most:
- Days left: "Tap + to add a country and see how many visa-free days you have left there."
- Trips: "Tap + to plan a trip. The app checks that you have enough days for it."
- Past trips: "Add recent trips once. After that, the app counts days left on its own while location is on."

**Permissions the app will require:**
- User location: the permission message explains that it is needed to count visa-free days automatically
- Push notifications: if the user refused them, they can turn them on later in iPhone Settings

The app is empty after installation: no countries and no trips. The user allows location, adds countries and adds past trips to see the actual number of days.

An empty page has one main button and no extra text: "Add trip" on Trips and "Add past trip" on Past trips. On Days left it is "Track [country]" when the current country is known and in the list, otherwise "Add countries". "No countries yet" is displayed only while the current country is not known.

---

# User stories

## US 1 - List of countries for tracking visa-free days

### AC 1 - Select a country

Given a user has opened the app  
When the user selects a country whose visa-free days they would like to track  
Then display the selected country in the tracker with:
- country/area name (area example: Schengen - multiple countries, one visa area)
- country/area flag
- current country/area highlighted and displayed at the top
- number of visa-free days allowed
- number of visa-free days used
- number of visa-free days left (for the current country/area: days left after today; for the others: days allowed minus days used, so the number grows by one each time an old day drops out of the period)
- "must leave by" date, only for the current country/area, in the following format: d mmm yyyy, without a leading zero (e.g. 7 Jan 2027). All dates in the app use it
- progress bar showing the days left: full at the maximum, empty at 0 (red - 7 days left or fewer, amber - 8 to 14 days left, green - the rest)

And "must leave by" is the last legal day: on that day the user sees 0 days left, and from the next day the user sees 0 days left and "Limit exceeded"  
And both the first and last days of a visa-free stay count as used days  
And days are calculated according to the counting rules (see "Counting rules and examples")  
And the limit type is displayed in the country details and in the country picker, not on the dashboard: a number of days within a period (e.g. 90 in 180 days) or a number of days per entry (e.g. 30 per entry). Both numbers come from the list and can be different for each country/area  
And multiple countries can be added (no limit)  
And the app checks the user's location once a day to determine the current country and updates the number of days left (if location hasn't been activated, then display "Turn on location for automatic counting" so that the user is aware)  
And the app uses the list to determine available visa-free days - the list will be created by an AI agent based on reliable sources (government or embassy websites) and updated monthly for the Ukrainian passport only  
And the user sees that all visa-free days apply only to the Ukrainian passport  
And a "Privacy policy" link is displayed under that text (Apple requires it inside the app)  
And the list holds only countries/areas whose limit is confirmed by an official source (government or embassy website)  
And the country details show, in this order: days allowed, days used, rule (days within a period or days per entry), condition (optional), official source link and "last checked" date. If an update fails, the app keeps using the last saved list.  
And the condition is displayed only when it changes the number of days, the period or how often the user can enter (e.g. 2 land entries per year for Thailand), or when an online form or permit is needed before the trip (e.g. Malaysia). Other entry requirements, such as passport validity, are not displayed. It fits in one row  
And the list is a selection, not every visa-free country: it is for digital nomads who combine places in Europe, the Middle East, Asia and the Americas on long trips, visa-free or with an electronic visa. The product owner decides which countries/areas are in it (the excluded ones are in `data/README.md`)  
And the country picker explains this at the end of the list and when a search finds nothing: "Not every country is here. This is a selection for digital nomads, focused on places that are easy to combine on a long trip in Europe, the Middle East, Asia and the Americas. It is based on general feedback from travellers and is not a safety guarantee."  
And the date of the last change to the list is displayed on the dashboard ("List updated 28 Dec 2026")

### AC 2 - Remove a country

Given a user has selected a country whose visa-free days they would like to track  
When the user removes the country  
Then it is no longer displayed and days are no longer tracked for this country  
And the user can undo the removal (the same applies to past and future trips)  
And if the user is currently in the removed country, the country name is displayed without days, with a button to track it again

### AC 3 - Past trips

Given a user has selected a country whose visa-free days they would like to track  
When the user adds, edits or deletes a past trip (country, date range)  
Then the number of days used is calculated from the dates  
And visa-free days are recalculated on the dashboard and in future trips  
And past trips are on their own page, so that they do not distract from the number of days left  
And a past trip cannot end after today and is not checked against the limit  
And adding past trips, including days already spent in the current country, is the user's responsibility. The help text on the Past trips page says to add them once. The dashboard shows a "Travelled recently?" card that leads to this page, until the first past trip is added or the user closes the card. After that, the card never comes back. The app does not block anything

### AC 4 - Push notifications

Given a user has selected a country whose visa-free days they would like to track  
And the user has enabled push notifications  
When the progress bar of the current country reaches:
- red - 7 days left
- amber - 14 days left

Then notify the user about it  
And a badge "1" is displayed on the app icon until the user opens the app. The user can turn banners, sounds and the badge on or off separately in iPhone Settings  
And there is no notification below 7 days left, because it is too late to plan the next trip  
And notifications cover only the current stay, not future trips

### AC 5 - Location and missed days

Given the user has allowed location access  
When the actual location differs from a planned trip  
Then the actual location is used and visa-free days are recalculated on the dashboard and in future trips  
And if the location was not detected for some days, and the country/area is the same before and after the gap, the missed days are counted in that country/area  
And if the country/area is different before and after the gap, the missed days are not counted until the user adds them as a past trip  
And if the user turns location off later, the last known country/area stays at the top, marked "Last known"  
And "Turn on location for automatic counting" is displayed while location is off. Its button shows the iOS permission prompt if the user has not answered it yet, otherwise it opens the app's page in iPhone Settings  
And if the user has never allowed location, no current country is displayed, all tracked countries/areas are displayed as countries the user is not in, and past and future trips work as usual

### AC 6 - Current country is not in the list

Given the user has allowed location access  
When the user's current country is not in the list of visa-free countries/areas  
Then display the country name and the message "This country is not in the app's list. Check the official rules."  
And no number of days, progress bar or "must leave by" date is displayed for this country, and no notifications are sent about it  
And the days spent there are not counted in any country/area  
And the countries/areas the user tracks are still displayed and recalculated as usual

---

## US 2 - Future trips

### AC 1 - Add a trip

Given a user has selected a country whose visa-free days they would like to track  
When the user creates a trip by:
- selecting the country name
- entering the town name (optional)
- switching on "Electronic visa" and entering the days it allows (optional, see AC 6)
- selecting the date range (the calendar displays the available number of visa-free days based on the "from" date and the selected country)

Then the trip is added to the list in chronological order (closest trip at the top, furthest trip at the bottom)  
And the town, if entered, is displayed on its own row under the country (the same applies to past trips)  
And trip dates are always displayed in one format, in future and past trips: 2 Oct – 30 Oct 2027. If the years are different, both are displayed: 26 Dec 2026 – 5 Jan 2027  
And the user sees the number of days allowed for each trip and the number of days left, considering past trips and the current number of days  
And if the trip exceeds the available visa-free days, the user sees by how many days and cannot save it  
And if the trip overlaps with another trip by more than one day, the user sees it and cannot save it (one shared travel day is allowed and counts in both countries/areas), unless the later trips are shifted (see AC 5)

### AC 2 - Edit a trip

Given a user has created a trip  
When the user edits the trip by:
- selecting the country name
- entering the town name (optional)
- switching "Electronic visa" on or off and changing the days it allows (optional, see AC 6)
- selecting the date range (the calendar displays the available number of visa-free days based on the "from" date and the selected country)

Then the trip can be saved and the number of days is updated  
And if the trip exceeds the available visa-free days, the user sees by how many days and cannot save it  
And if the trip overlaps with another trip by more than one day, the user sees it and cannot save it (one shared travel day is allowed and counts in both countries/areas), unless the later trips are shifted (see AC 5)

### AC 3 - Delete a trip

Given a user has created a trip  
When the user deletes the trip  
Then the trip is removed and the number of days is updated

### AC 4 - A saved trip no longer fits

Given a user has a saved future trip  
When days are recalculated and the trip exceeds the available visa-free days  
Then the trip stays in the list, is displayed in red and shows by how many days it exceeds the limit  
And the user decides whether to edit or delete it  
And saving or editing an earlier trip is allowed even if a later saved trip then exceeds its limit

### AC 5 - Shift later trips

Given a user creates or edits a trip that fits its own limit  
When the trip overlaps with the next trip by more than one day  
Then the user can choose "Save and shift later trips"  
And the next trip starts on the day this trip ends (one shared travel day)  
And all later trips move by the same number of days, so their lengths and the gaps between them stay the same  
And the user can undo it  
And it is not offered if the trip exceeds its own limit or overlaps with an earlier trip

### AC 6 - Electronic visa

Given a user creates or edits a future trip to a country/area with a number of days per entry (e.g. Thailand)  
When the user switches on "Electronic visa" below the town and enters the days it allows (e.g. 60)  
Then this number replaces the visa-free days for this trip only (60 in total, not 30 + 60)  
And after arrival the current stay uses the same number: days left, "must leave by", progress bar and notifications (see Rule 5)  
And everywhere else the visa-free days are displayed, also for the next trip to the same country/area  
And the switch is off by default, and it is not offered for past trips or for countries/areas with a number of days within a period (e.g. 90 in 180 days)  
And the trip cannot be saved while the switch is on and the number is empty or 0  
And changing the country switches it off, because a visa is for one country  
And the app does not store visa types and does not check the entered number

---

# Counting rules and examples

## Rule 1 - Days within a period (e.g. 90 in 180 days for Schengen)

On every day of a stay, count back the length of the period (180 days for Schengen) including that day. The total number of days spent in the area must not exceed the days allowed (90 for Schengen).

The days allowed and the length of the period come from the list, e.g. 30 in 60 days for Bosnia and Herzegovina.

**Example:**
- The user stays in Schengen from 1 Jan 2027 to 31 Mar 2027 = 90 days used, 0 days left. "Must leave by" is 31 Mar 2027.
- On 1 Jun 2027, Schengen still shows 0 days left. A trip starting on this date cannot be saved.
- 30 Jun 2027 is the earliest date to return. From this date the user can stay for 90 days in a row, until 27 Sep 2027, because each new day replaces an old one that drops out of the 180-day period.
- While the user is not in Schengen, the Days left page shows days allowed minus days used: 1 day left on 30 Jun 2027, 2 on 1 Jul 2027, and so on up to 90. An unbroken stay can be longer than this number, never shorter. The trip check and "must leave by" use the exact limit.

## Rule 2 - Days per entry (e.g. 30 per entry for Thailand)

Each new entry starts a new count of the days allowed. The number comes from the list, e.g. 14 for Hong Kong or 90 for Chile. Previous stays do not reduce it, unless the official source sets an extra condition. The condition is stored in the list and displayed to the user as information. The app does not block trips because of it.

Two stays in the same area that follow each other without a gap are one stay, unless the user was in another country between them or saved them as separate future trips. Example: the user leaves Thailand on 30 Mar 2027, visits Laos and returns on 31 Mar 2027. The count restarts, and "must leave by" is 29 Apr 2027.

**Example:**
- The user enters Thailand on 1 Mar 2027. "Must leave by" is 30 Mar 2027.
- The user leaves on 30 Mar 2027 and enters again on 2 Apr 2027. The count restarts, and "must leave by" is 1 May 2027.
- Extra condition for Thailand: visa-free entry by land is generally limited to two times per calendar year.

## Rule 3 - Travel day

A day spent in two countries/areas counts in both.

**Example:**
- The user leaves Montenegro and enters Schengen on 15 Apr 2027. This day counts as 1 day in Montenegro and 1 day in Schengen.
- Montenegro until 15 Apr and Schengen from 15 Apr can be saved (one shared day). Montenegro until 16 Apr and Schengen from 15 Apr cannot be saved (two shared days).

## Rule 4 - Current stay in future trips

When future trips are checked, the current stay is assumed to last until the next planned trip starts, but never past the last legal day. If the user is still there after that trip should have started, the stay is counted until today, so later trips lose one day for each extra day.

**Example:**
- The user is in Serbia since 9 Oct 2026, and the next trip starts on 4 Jan 2027. The Serbian stay is counted until 4 Jan 2027, which is 88 days.
- A trip to Serbia from 3 Mar 2027 to 9 Mar 2027 has 2 days available, so it is 5 days over the limit.
- The user is in Montenegro since 1 Jan 2027 and has saved Serbia from 17 Mar 2027, Moldova from 25 Apr 2027 and Montenegro from 26 May to 8 Jun 2027 (14 days, all of them available). If the user stays in Montenegro until 31 Mar 2027 instead, the saved trip to Montenegro is 14 days over the limit.

## Rule 5 - Electronic visa

The days of an electronic visa count from the actual day of entry. The current stay uses the visa if the user arrives up to 7 days before the planned trip, or later during it. The visa stays valid for the stay if the user remains longer than planned.

A visa covers one entry. If the user leaves and comes back during the same trip, the new stay is visa-free.

**Example:**
- A trip to Thailand from 1 Mar 2027 with 60 days can last until 29 Apr 2027. If the user arrives on 27 Feb 2027 instead, "must leave by" is 27 Apr 2027.
- The next trip to Thailand has 30 days again.
