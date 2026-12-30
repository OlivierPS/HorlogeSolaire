# Analog Solar Clock

An analog clock for iPhone, iPad and Mac that shows **solar time** instead of legal time, computed for the place you choose. It also offers dials for the Roman **Latin hours**, which divide the daylight into twelve equal sectors.

The Swift module is called `HorlogeSolaire`; the product name is *Analog Solar Clock* (*Horloge solaire analogique* in French). The interface is available in English and French.

## Features

- **Slots**: a list of dials you move through with the arrow buttons or a horizontal swipe. Each slot shows one of four time types (true solar time, mean solar time, Latin hours or legal time) and can be read on a **12-hour or a 24-hour** layout. You can add a slot from one of six presets (Solar, Solar minimalist, Legal, Legal minimalist, Latin 24h, Latin switching), duplicate, rename, reorder, deactivate and delete slots (up to 20), and change the time type of a slot.
- **Layout options, set separately for each slot**: 12 or 24 hours, the position of the zero (top or bottom; on the 12-hour Latin dial, also *Switching*, which turns the dial at sunrise and sunset so that noon stays at the top) and, on the 24-hour solar and legal dials, one hand or two with a minute track.
- **Sky ring, set separately for each slot**: golden hour and twilight sectors around the dial. You choose when it is shown (never, near twilight, always), whether it includes the golden hour, how far into the twilights it goes (civil −6°, nautical −12° or astronomical −18°) and how long its transition lasts. When you explore another place or time, it is always fully visible.
- **Day and night**: a day/night indicator, and the choice of the instant when the night begins (sunset, or the end of civil, nautical or astronomical twilight).
- **Details panel**: legal time, deviation of mean solar time, equation of time, true solar minus legal time, true solar time, sun altitude, sunrise and sunset, day length, and the actual duration in minutes of a Latin hour, by day and by night.
- **Settings panel** with four tabs: Look (the displayed slot: time type, dial, day and night, sky ring and additional information), Slots (the list and its management), Explore (place and time) and Settings (Home location, black background, keep screen on). In Look and Explore, only one section is open at a time.
- **Places**: a Home location that you set once (from the device location, a city of the bundled list, or any coordinates), up to ten remembered places (named, renamed or removed in place), a place of its own for each slot (explore a place, then Use for this slot), and an exploration mode to look at another location without changing your own. When you enter coordinates, the app tells you how far the nearest listed city is, and lets you reuse its name or its time zone.
- **Time exploration**: choose a date to see how the dials behave on another day, and fix a time if you want. Presets jump to the coming solstices and equinoxes and to the notable points of the equation of time, and set a time of day: legal midnight or noon, or, for the place shown, solar midnight, sunrise, solar noon and sunset.
- **Optional displays, set separately for each slot**: slot title (name, place and time type), numeric readout (with seconds on the legal time dial), Latin hour name, legal time, a date line under the dial in one of four formats (for example *Tuesday 29 December 2026* or *29 December*), sky condition, place name, 24-hour sky strip. The second hand of the legal time dial, and the date and the weekday in windows on the solar and legal dials, are set in the Dial section. The sky condition names the twilights, the golden hour and solar noon, the quarter of an hour around the Sun’s culmination; it is never shown for plain day or night.
- **Keep screen on**: an optional setting that prevents the display from going to sleep while the app is in the foreground.


## Latin hours

- The time between sunrise and sunset is divided into 12 sectors, called Latin hours. The night is divided in the same way.
- Their real duration, in minutes, changes with the season and the latitude. It is shown in the Details panel.
- On the dials, Latin hours are read with a single hand. In the 12-hour layout, the origin of the dial can be at the bottom, at the top, or *Switching* (at the bottom by day and at the top by night, so that noon is always at the top); in the 24-hour layout, the hand makes one turn a day, with sunrise at the left, noon at the top and sunset at the right.
- In the 12-hour layout, the sky ring shows the whole current phase: by day, both golden hours; by night, all the twilights you have chosen.

## Requirements

| Platform | Minimum |
| --- | --- |
| iOS and iPadOS | 18 |
| macOS | 15 |

The `SolarCore` package declares `swift-tools-version: 6.4`, so Xcode 27 or later (Swift 6.4) is needed.

## Repository layout

| Path | Content |
| --- | --- |
| `HorlogeSolaire/` | The app: `Clock` (main screen), `Panels` (side panels), `Place` (places), `Dial` (drawing), `Settings` (preferences, slots and presets), `Resources` (string catalogs, cities, slot presets), `Theme` |
| `SolarCore/` | Swift package with all calculations, free of any UI code |
| `SolarCore/Tests/` | Unit tests, including reference values for the solar formulas and the sky ring |
| `HorlogeSolaireTests/` | App tests (Swift Testing): preference migrations, slots, slot presets, dial layout and dial snapshots (macOS and iOS); reference images in `Snapshots/` |
| `Tools/make_cities.py` | Converts the GeoNames `cities15000.txt` file into the compact JSON used by the app |
| `Tools/SlotPresets.schema.json` | JSON Schema of the slot presets file (`HorlogeSolaire/Resources/SlotPresets.json`) |
| `ARCHITECTURE.md`, `Architecture/` | How the code is built and why (in French) |
| `CHANTIERS.md` | The work still to do (in French) |
| `docs/` | The user guide (MkDocs, published from `main`; it describes the released version 1 until version 2 is merged) |

`SolarCore` is organized into `Calculation`, `Color`, `Formatting`, `Model` and `Time`.

## Building and testing

1. Open `HorlogeSolaire.xcodeproj` in Xcode and run the `HorlogeSolaire` scheme on an iPhone, an iPad or My Mac.
2. To test the calculations only, run from the command line:

   ```bash
   cd SolarCore && swift test
   ```

3. To run the app tests, press ⌘U in Xcode on My Mac, or run from the command line:

   ```bash
   xcodebuild test -scheme HorlogeSolaire -destination 'platform=macOS'
   ```

## How the time is computed

- The position of the Sun uses the low-precision algorithm of Jean Meeus, *Astronomical Algorithms*, chapter 25, with the equation of time from chapter 28. ΔT is a constant 69 s.
- Sunrise, sunset and twilight use the NOAA hour-angle method. The horizon is set at −0.833°, and golden hour extends up to 6° of altitude.
- Mean solar time depends only on longitude. True solar time adds the equation of time.
- Latin hours are temporal: sunrise is hour 0, noon is 6, sunset is 12 and midnight is 18. When the Sun does not rise or set (polar day or night), there are no Latin hours.

The unit tests compare the implementation with Meeus example 25.a and with reference values for several latitudes: Lausanne, Reykjavik, Tromsø, Quito, Sydney and Tokyo.

## Data and credits

- City data: [GeoNames](https://www.geonames.org), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
- Algorithms: Jean Meeus, *Astronomical Algorithms*; NOAA solar calculator equations.

## License

The repository is split in two parts with different terms.

- **`SolarCore/`** (solar calculations, models, formatting and tests) is open source under the MIT License. See `SolarCore/LICENSE`.
- **Everything else** (the `HorlogeSolaire/` app, including its dials, panels, theme and artwork, as well as the name and icon of *Analog Solar Clock*) is copyright Olivier Spinnler, all rights reserved. See `LICENSE`. The source is visible for reference, but it may not be copied, modified or redistributed without written permission.

City data remains under the terms of its own license (GeoNames, CC BY 4.0), as stated above.
