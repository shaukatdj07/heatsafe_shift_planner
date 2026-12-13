# HeatSafe Shift Planner

A Flutter mobile app that turns an hourly weather forecast into a practical outdoor shift plan: work blocks, rest breaks, hydration reminders and flagged hours, based on thresholds and break rules that the supervisor sets.

> HeatSafe Shift Planner is a planning aid. Its calculations are not a medical assessment, a heat stress assessment or an official certification, and they do not replace workplace safety rules or professional judgment. All default values in the app are examples, not a standard.

## Screenshots

### Getting in

| Splash | Onboarding | Log in |
| --- | --- | --- |
| <img src="docs/screenshots/01_splash.png" width="220" alt="Splash screen"> | <img src="docs/screenshots/02_onboarding.jpg" width="220" alt="Onboarding cards"> | <img src="docs/screenshots/03_login.png" width="220" alt="Log in screen"> |

| Sign up | Forgot password |
| --- | --- |
| <img src="docs/screenshots/04_signup.png" width="220" alt="Sign up screen"> | <img src="docs/screenshots/05_forgot_password.png" width="220" alt="Forgot password screen"> |

### Sites and weather

| Sites | Add site with place search | Forecast overview |
| --- | --- | --- |
| <img src="docs/screenshots/06_sites_list.png" width="220" alt="Saved sites"> | <img src="docs/screenshots/07_site_form_search.png" width="220" alt="Add site form with place search"> | <img src="docs/screenshots/08_forecast_overview.png" width="220" alt="Forecast overview"> |

| Hourly conditions | Manual weather entry | Offline banner |
| --- | --- | --- |
| <img src="docs/screenshots/09_hourly_conditions.png" width="220" alt="Hourly conditions table"> | <img src="docs/screenshots/10_manual_weather.png" width="220" alt="Manual weather entry"> | <img src="docs/screenshots/11_offline_banner.png" width="220" alt="Offline banner with cached forecast"> |

### Planning a shift

| Shift builder | Task planner | Add task |
| --- | --- | --- |
| <img src="docs/screenshots/12_shift_builder.png" width="220" alt="Shift builder"> | <img src="docs/screenshots/13_task_planner.png" width="220" alt="Task planner"> | <img src="docs/screenshots/14_task_form.png" width="220" alt="Add task form"> |

| Break plan timeline | Flagged hours and reminders | Edit a break |
| --- | --- | --- |
| <img src="docs/screenshots/15_break_plan_timeline.png" width="220" alt="Break plan timeline"> | <img src="docs/screenshots/16_break_plan_flagged_hours.png" width="220" alt="Flagged hours and hydration reminders"> | <img src="docs/screenshots/17_edit_break.png" width="220" alt="Edit break dialog"> |

### Settings and plans

| Alert settings | Settings tab | Saved plans |
| --- | --- | --- |
| <img src="docs/screenshots/18_alert_settings.png" width="220" alt="Alert settings"> | <img src="docs/screenshots/19_settings.png" width="220" alt="Settings tab"> | <img src="docs/screenshots/20_saved_plans.png" width="220" alt="Saved plans list"> |

## What the app does

1. You sign in with an email and password.
2. You add an outdoor work site by searching for a place or typing coordinates.
3. The app fetches an hourly forecast (temperature, humidity, wind, conditions) and keeps the latest copy on the device.
4. You build a shift: date, start time, end time, crew notes.
5. You list the tasks for the shift with a duration, an effort level and an optional preferred start window.
6. The app builds a timeline of work and break blocks using your own thresholds and rest rules, flags the hours that need attention and adds hydration reminders.
7. You review the timeline, adjust any break and save the plan.

Everything except the forecast fetch and cloud sync works without internet.

## Features

### Authentication
- Splash screen and a three card onboarding shown on first launch.
- Sign up, log in, log out and password reset by email (Firebase Authentication).
- Field-level validation (valid email, password of at least 8 characters, matching confirmation) and plain error messages.
- The session is kept across restarts and cleared on log out.

### Sites
- Search places with the Open-Meteo geocoding API, or enter latitude and longitude by hand.
- Name, latitude (-90 to 90) and longitude (-180 to 180) validation, duplicate names blocked ignoring case.
- Add, edit and delete (with confirmation).
- Saved on the device first, then synced to Cloud Firestore in the background.

### Weather
- Hourly temperature, humidity, wind speed and weather condition for 3 days from the Open-Meteo forecast API.
- Daily summary: maximum and minimum temperature, peak humidity, maximum wind, fetch time and data source.
- The latest successful forecast is cached per site. A cache older than 24 hours shows a stale warning, and offline use shows an offline banner with the fetch time.
- Manual weather entry for when the service is unavailable: choose a date and an hour block, enter temperature, humidity and wind, add several blocks. Manual data is labelled Manual and feeds the same rules.
- When both sources exist you can switch between them.

### Shift builder
- Plan name (unique per site and date), date, start and end time, crew notes.
- The end must be after the start, shifts cannot cross midnight and must be at least 30 minutes.
- Warns when the saved weather does not cover every hour of the shift.
- Asks for confirmation before saving another plan at the same site, date and time.

### Task planner
- Add, edit, delete and reorder tasks.
- Effort levels: Light, Moderate, Heavy.
- Duration in whole minutes (at least 5), the tasks together must fit in the shift.
- Optional preferred start window (earliest and latest start).

### Alert settings
- Temperature caution and high caution thresholds, humidity caution, wind limit.
- Rest minutes per hour of work for Light, Moderate and Heavy work.
- Extra rest minutes in caution and in high caution hours.
- Editable hydration prompt wording.
- Clearly labelled example defaults and a reset button.

### Break plan
- Classifies each forecast hour as Normal, Caution or High caution, with the reasons in words.
- Builds work and break blocks in task order, with the reason for every break and a hydration prompt on every break.
- Flags heavy tasks that fall in high caution hours and names the cooler hours of the shift.
- Flags tasks that start outside their preferred window and hours without weather data.
- Shows an error and blocks saving when the tasks and breaks do not fit the shift.
- Edit the length of any break (1 to 60 minutes), regenerate the plan, and get a prompt to regenerate after changing alert settings.
- The saved plan is shown again on reopening, and is regenerated automatically if the tasks or shift start changed.

### Offline first
- Sites, forecasts, plans, tasks, alert settings and break plans are stored in SQLite.
- Every record carries an update time and a sync state (synced, pending, failed).

## How the break rules work

All numbers come from Alert settings. The examples below use the example defaults.

An hour is rated by its forecast values:

| Rating | When |
| --- | --- |
| High caution | temperature at or above the high caution temperature (36 C) |
| Caution | temperature at or above the caution temperature (32 C), or humidity at or above 60 %, or wind at or above 30 km/h |
| Normal | none of the above |

The highest rating of an hour wins.

Breaks are placed like this:

1. Tasks are laid out in order from the shift start.
2. After every 60 minutes of work, if more work follows, a break is inserted.
3. Its length is the rest per hour for the effort of the work just done, plus the extra minutes for caution or high caution hours, rounded to whole minutes. Mixed efforts are weighted by their minutes.
4. There is no break after the last hour of work.

Example, two hours of Heavy work from 07:00 in normal weather (15 minutes of rest per hour):

| Block | Time |
| --- | --- |
| Work | 07:00 to 08:00 |
| Rest | 08:00 to 08:15 |
| Work | 08:15 to 09:15 |

In high caution hours the same break becomes 25 minutes (15 plus 10 extra). If the tasks and breaks need more time than the shift has, the plan shows an error and cannot be saved. Preferred start windows are flagged, not enforced, and the user always makes the final scheduling decision.

## Tech stack

| Area | Choice |
| --- | --- |
| Framework | Flutter and Dart, Material 3, Android first |
| Dependency injection | get_it |
| Local database | SQLite through sqflite |
| Cloud | Firebase Authentication and Cloud Firestore |
| Weather | Open-Meteo forecast and geocoding APIs through http |
| Connectivity | connectivity_plus |
| Other | shared_preferences, uuid, intl, path |

## Architecture

Clean Architecture with feature folders. Each feature has `domain` (entities, validators, repository interfaces, pure Dart logic), `data` (models, data sources, repository implementations) and `presentation` ( Pages, widgets).

- The UI never talks to Firebase or SQLite directly. State Management call repositories.
- Repositories hide the data sources. Local data sources use sqflite, remote data sources use Firestore or HTTP.
- Business rules (validators, the break plan engine, forecast coverage) are pure Dart and unit tested.
- Dependencies are created in one place, `core/services/injection.dart`.

```
lib/
  main.dart
  app.dart
  firebase_options.dart            generated by FlutterFire, ignored by git
  core/
    constants/  errors/  network/  routing/  services/  theme/  utils/  widgets/
  data/
    datasources/local/             SQLite database and schema
  domain/
    entities/                      shared entities such as the sync status
  features/
    authentication/                login, sign up, password reset, session
    shell/                         bottom navigation: Plans, Sites, Settings
    sites/                         sites and place search
    forecast/                      forecast, cache, manual weather
    shift_builder/                 shifts and the plan repository
    task_planner/                  tasks
    alert_settings/                thresholds and break rules
    break_plan/                    rule engine, timeline, saved blocks
    saved_plans/                   the Plans tab
test/
 
```

## Data and sync

SQLite database (version 4):

| Table | Holds |
| --- | --- |
| sites | work sites and coordinates |
| forecast_cache | the latest forecast per site and source (Open-Meteo or Manual) |
| alert_profiles | thresholds, rest rules and hydration wording |
| shift_plans | shifts |
| tasks | tasks of a shift |
| time_blocks | the saved work and break blocks of a plan |

Cloud Firestore stores each user's data under `users/{uid}/...`.

Sites are synced in both directions:

- A change is written to SQLite first and marked pending.
- Sync runs when the app starts, after each change, and when the network returns.
- If the same site was edited on two devices, the most recent edit wins and the user is told.
- A delete is kept as a marker so other devices remove the site too.
- A failed sync is marked failed and retried later.

## Firebase setup

1. Create a Firebase project and add the Android app (and iOS if needed).
2. Run `dart pub global activate flutterfire_cli` and then `flutterfire configure` in the project root. This creates `lib/firebase_options.dart` and the platform config files.
3. In the Firebase console enable Authentication with the Email/Password provider.
4. Create a Cloud Firestore database.
5. Publish `firestore.rules` (Firestore Database, Rules tab, Publish). The rules allow a signed-in user to read and write only their own documents and validate the fields of a site.

The Firebase configuration files are listed in `.gitignore` and are not committed. After cloning, run `flutterfire configure` again to create them on your machine.

## Getting started

Requirements: Flutter (stable), an Android % IOS devices or emulator, a Firebase project as described above.

```
flutter pub get
flutterfire configure
flutter run
```

Android notes:

- `minSdk` must be 23 or higher in `android/app/build.gradle`.
- `android/app/src/main/AndroidManifest.xml` needs `<uses-permission android:name="android.permission.INTERNET"/>` for release builds.

Build a release APK:

```
flutter build apk --release
```

## Testing

```
flutter analyze
flutter test
```

The tests cover validators, the break plan engine (classification, timelines, weather effects, fitting the shift, issues, break editing), repositories (with in-memory fakes), cubits and the main screens. In the test files, replace the `YOUR_APP_NAME` placeholder in the package imports with the `name` from `pubspec.yaml`.

## Design

- Calm, high-contrast palette: warm sand background, slate blue app bars, safety orange for actions.
- Risk levels always show a text label and an icon, never colour alone.
- Type scale: 32, 24, 20, 16, 14 and 12.
- Large touch targets for gloved use, sharp corners, no shadows, no decorative animation.

## Security and privacy

- Each user can only read and write their own Firestore documents. The rule checks the signed-in user id on the server, not only in the UI.
- No worker names, health data, attendance or live location are collected. Site coordinates are typed or searched by the user, so the app does not ask for location permission.
- No API keys are needed for Open-Meteo.
- Firebase configuration and key files are excluded from version control.

## Known limitations

- Plans, tasks, saved break plans and alert settings are stored on the device only. Cloud sync currently covers sites.
- The Plans tab is a simple list, newest first. Search, filters, grouping by site, duplicate and delete are not built yet.
- Not built yet: the one page PDF safety brief (preview, share, print), forecast versus actual comparison, local break reminders, unit settings.
- Values are metric (degrees Celsius, km/h). Android is the main target.
- Wind at its limit counts as Caution and never as High caution.

## Data sources

Weather data by [Open-Meteo.com](https://open-meteo.com). The free API is for non-commercial use, so check the current terms before any commercial use.

## Author

**Shaukat Ullah** - [@shaukatdj07](https://github.com/shaukatdj07)
