# Bomb-Botz Scout: Qt 6 / Qt Quick project

An offline-first FRC scouting app with dynamic controls from your JSON, local JSON records, and scannable PHP upload URLs. The app **does not** upload records itself or track upload status.

## Requirements

- Qt Creator with Qt **6.5 or newer** (Qt Quick / Quick Controls 2)
- CMake 3.21+ and C++17 compiler (Qt Creator kits supply these)
- Internet access **for the first CMake configure**, to download the open-source Nayuki QR-Code-generator C++ source. No internet required to use the running application.

## Build in Qt Creator

1. Extract this ZIP.
2. Open `CMakeLists.txt` in Qt Creator.
3. Choose a Desktop Qt 6 kit or Android Qt 6 kit.
4. Configure, Build, and Run.
5. At startup the application downloads the full configuration from `https://bbscout.azurewebsites.net/Reports/exportQtJsonFile.php` and caches it in the application data directory. A **Refresh** button repeats the download.
6. If the network is unavailable, the application loads the most recently cached configuration. Only on a first offline launch does it fall back to the bundled representative sample.
6. For the **full event**, put your original JSON array in a file named `scouting_config.json` **beside the executable**. Restart the app. For Android, use the bundled resource or adjust the app to load a writable configuration path.

## Scouting workflow

- Choose scout, match, and participating team.
- Enter the generated integer counters and radio options.
- Save to local JSON and display the QR code.
- Scan the QR code with a phone and open the URL. This triggers the PHP endpoint.
- From **Saved**, reopen any record, edit it, or regenerate its QR code.
- The web app, not this app, identifies missing uploads.

## Data format

- Each saved record is one JSON file under `QStandardPaths::AppDataLocation/records`.
- Records have UUID `recordId`, scout/match/team IDs, alliance position, comment, and `values` map.
- `Objectives.sortOrder` maps exactly to `value1` ... `value20`.
- Radio buttons transmit the option's `integerValue`; missing `integerValue` falls back to a numeric `displayValue` (the Defense 0 case).
- Unused `value14` ... `value20` are sent as **empty strings**. If your PHP requires zero, change the fallback in `ScoutBackend::makeUrl`.
- The sample uses the exact endpoint `https://bbscout.azurewebsites.net/upsertScoutRecord.php`.
- For new seasons, replace the JSON, not the UI code. Maximum of 20 scoring objectives with this PHP endpoint.

## Notes / limitations

- The supplied event config is a **representative subset**, because the complete pasted event JSON is not shipped as a separate attachment. Replace it with the original full file to populate all scouts and matches.
- This source package has **not been compiled or run** in the creation environment because Qt/CMake toolchains are not installed there. Build and test in Qt Creator before competition.
- Long comments can create dense QR codes. Test phone scanning at the target device size.
- The PHP endpoint performs an update via GET. Only scan real records when ready to submit. Secure the endpoint appropriately.
- `alliancePosition` is the numeric position (1-3) on the chosen alliance, matching the supplied schema.
- The original event JSON may be supplied as an array or object. If it is a quoted JSON string, decode that outer string before saving it to `scouting_config.json`.

## Online configuration

The Qt Network module requests the exact PHP URL above at startup, validates JSON before replacing the active configuration, and writes it atomically to `AppDataLocation/scouting_config.json`. No QR code is needed for configuration download. The application never calls the upsert endpoint automatically. Android builds need INTERNET permission in the Android manifest; confirm this in the Qt Creator Android deployment configuration.

## UI changes: team substitutions and manual integer entry

- **Team** is a separate dropdown containing all teams from the event JSON, so a substituted robot can be selected even when it is absent from the match's original schedule.
- **Alliance Position** is a separate dropdown (Blue 1-3, Red 1-3). Selecting a scheduled team defaults to its listed position, but the scout can override it. The stored record retains `alliance` and numeric `alliancePosition` separately. The existing PHP URL sends only numeric `alliancePosition`, as required by the endpoint.
- Integer scoring fields now have an editable numeric `TextField` between the minus and plus buttons. The typed value is constrained to each objective's configured minimum and maximum when editing finishes.

## Radio-button fix

`RadioField.qml` now emits an explicit `selectionChanged(integerValue)` signal when an option is clicked. `ScoutingForm.qml` forwards this value using the objective's `sortOrder`, so `value4`, `value5`, `value10`, `value12`, and `value13` are stored and included in the generated PHP QR URL. This includes Defense 0, which falls back to numeric `displayValue` because the sample server JSON omits its `integerValue`.

## Duplicate prevention

Saving uses `(matchId, alliance, alliancePosition)` as the unique local scouting slot. A new save for the same slot overwrites the existing JSON file (preserving its UUID and creation timestamp) and regenerates the QR from the updated data. Red 1 and Blue 1 are different slots. Team and scout may change without creating an additional record. Previously accumulated duplicate files for that slot are removed after a successful save. This rule applies to **local storage** only; the PHP endpoint's upsert behavior is unchanged.

## Match-first navigation

The startup page is now a scrolling list of all matches from the downloaded JSON. Each match with assigned robots displays one button per scheduled alliance slot (e.g., B1 5275, R1 3276). Tapping a robot opens a scouting page with **Scout, Match, Team, Alliance Position, all dynamic objectives, and comments**. All four selectors remain editable, including team substitutions. If a record already exists for that match/alliance/position, it opens with its saved values. Matches without `Teams` assignments (such as practice matches in the supplied export) are listed with a no-assignments notice and no robot buttons. Saving preserves local overwrite-by-slot and QR regeneration.

## Match list and selection fixes

- Unscheduled matches show six alliance-position buttons, opening the form with team unselected.
- Saved records initialize Scout and Alliance Position selections after ComboBox models are ready.
- The most recently selected scout is remembered across new records during the app session. Saved records keep their own scout selection.
