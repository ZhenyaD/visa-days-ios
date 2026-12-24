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

1. Dashboard:
- View the current number of visa-free days in selected countries.
- Add countries to the list.
- Remove countries from the list.
- Add, edit and delete past trips to correct the current number of visa-free days left (low priority, usually done once after installing the app).

2. Future trips:
- Create future trips to view future visa-free days.
- Edit future trips.
- Delete future trips.

**Permissions the app will require:**
- User location
- Push notifications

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
- limit type: a number of days within a period (e.g. 90 in 180 days) or a number of days per entry (e.g. 30 per entry). Both numbers come from the list and can be different for each country/area
- number of visa-free days allowed
- number of visa-free days used
- number of visa-free days left (for the current country/area: days left after today; for the others: how many days in a row the user could stay if they entered today)
- "must leave by" date, only for the current country/area, in the following format: dd mmm yyyy (e.g. 24 Mar 2027)
- progress bar (red - 7 days left or fewer, amber - 8 to 14 days left, green - the rest)

And "must leave by" is the last legal day: on that day the user sees 0 days left, and from the next day the user sees 0 days left and "Limit exceeded"  
And both the first and last days of a visa-free stay count as used days  
And days are calculated according to the counting rules (see "Counting rules and examples")  
And multiple countries can be added (no limit)  
And the app checks the user's location once a day to determine the current country and updates the number of days left (if location hasn't been activated, then display "Turn on location for automatic counting" so that the user is aware)  
And the app uses the list to determine available visa-free days - the list will be created by an AI agent based on reliable sources (government or embassy websites) and updated monthly for the Ukrainian passport only  
And the user sees that all visa-free days apply only to the Ukrainian passport  
And the list holds only countries/areas whose limit is confirmed by an official source (government or embassy website)  
And the user sees what each area in the list holds: days allowed, rule type (days within a period or days per entry), official source link, "last checked" date and any extra condition from the official source (e.g. a limit on the number of entries per year). If an update fails, the app keeps using the last saved list.

### AC 2 - Remove a country

Given a user has selected a country whose visa-free days they would like to track  
When the user removes the country  
Then it is no longer displayed and days are no longer tracked for this country

### AC 3 - Past trips

Given a user has selected a country whose visa-free days they would like to track  
When the user adds, edits or deletes a past trip (country, date range)  
Then the number of days used is calculated from the dates  
And visa-free days are recalculated on the dashboard and in future trips  
And past trips are placed at the bottom of the dashboard, so that they do not distract from the number of days left

### AC 4 - Push notifications

Given a user has selected a country whose visa-free days they would like to track  
And the user has enabled push notifications  
When the progress bar of the current country reaches:
- red - 0 days left
- red - 7 days left
- amber - 14 days left

Then notify the user about it  
And notifications cover only the current stay, not future trips

### AC 5 - Location and missed days

Given the user has allowed location access  
When the actual location differs from a planned trip  
Then the actual location is used and visa-free days are recalculated on the dashboard and in future trips  
And if the location was not detected for some days, and the country/area is the same before and after the gap, the missed days are counted in that country/area  
And if the country/area is different before and after the gap, the missed days are not counted until the user adds them as a past trip

### AC 6 - Current country is not in the list

Given the user has allowed location access  
When the user's current country is not in the list of visa-free countries/areas  
Then display the country name and the message "No confirmed visa-free limit for this country. Check the official rules."  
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
- selecting the date range (the calendar displays the available number of visa-free days based on the "from" date and the selected country)

Then the trip is added to the list in chronological order (closest trip at the top, furthest trip at the bottom)  
And the user sees the number of days allowed for each trip and the number of days left, considering past trips and the current number of days  
And if the trip exceeds the available visa-free days, the user sees by how many days and cannot save it  
And if the trip overlaps with another trip by more than one day, the user sees it and cannot save it (one shared travel day is allowed and counts in both countries/areas)

### AC 2 - Edit a trip

Given a user has created a trip  
When the user edits the trip by:
- selecting the country name
- entering the town name (optional)
- selecting the date range (the calendar displays the available number of visa-free days based on the "from" date and the selected country)

Then the trip can be saved and the number of days is updated  
And if the trip exceeds the available visa-free days, the user sees by how many days and cannot save it  
And if the trip overlaps with another trip by more than one day, the user sees it and cannot save it (one shared travel day is allowed and counts in both countries/areas)

### AC 3 - Delete a trip

Given a user has created a trip  
When the user deletes the trip  
Then the trip is removed and the number of days is updated

### AC 4 - A saved trip no longer fits

Given a user has a saved future trip  
When days are recalculated and the trip exceeds the available visa-free days  
Then the trip stays in the list, is displayed in red and shows by how many days it exceeds the limit  
And the user decides whether to edit or delete it

---

# Counting rules and examples

## Rule 1 - Days within a period (e.g. 90 in 180 days for Schengen)

On every day of a stay, count back the length of the period (180 days for Schengen) including that day. The total number of days spent in the area must not exceed the days allowed (90 for Schengen).

The days allowed and the length of the period come from the list, e.g. 30 in 60 days for Bosnia and Herzegovina.

**Example:**
- The user stays in Schengen from 01 Jan 2027 to 31 Mar 2027 = 90 days used, 0 days left. "Must leave by" is 31 Mar 2027.
- On 01 Jun 2027, Schengen still shows 0 days left. A trip starting on this date cannot be saved.
- 30 Jun 2027 is the earliest date to return. From this date the user can stay for 90 days in a row, until 27 Sep 2027, because each new day replaces an old one that drops out of the 180-day period.

## Rule 2 - Days per entry (e.g. 30 per entry for Thailand)

Each new entry starts a new count of the days allowed. The number comes from the list, e.g. 14 for Hong Kong or 90 for Chile. Previous stays do not reduce it, unless the official source sets an extra condition. The condition is stored in the list and displayed to the user as information. The app does not block trips because of it.

**Example:**
- The user enters Thailand on 01 Mar 2027. "Must leave by" is 30 Mar 2027.
- The user leaves on 30 Mar 2027 and enters again on 02 Apr 2027. The count restarts, and "must leave by" is 01 May 2027.
- Extra condition for Thailand: visa-free entry by land is generally limited to two times per calendar year.

## Rule 3 - Travel day

A day spent in two countries/areas counts in both.

**Example:**
- The user leaves Montenegro and enters Schengen on 15 Apr 2027. This day counts as 1 day in Montenegro and 1 day in Schengen.
- Montenegro until 15 Apr and Schengen from 15 Apr can be saved (one shared day). Montenegro until 16 Apr and Schengen from 15 Apr cannot be saved (two shared days).
