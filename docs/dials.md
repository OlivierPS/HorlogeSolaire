# Dials ⬩ Four dials, in 12 or 24 hours
!!! info "About the screenshots"
    Most of the screenshots in this guide were taken on an iPad mini, using the Place and Time exploration features. Generally, the place shown is Paris, France.

Analog Solar Clock has four dials, in three families: two solar time dials, the legal time dial and the Latin hours dial. Each of them can be read on a **12-hour** or on a **24-hour** layout, and each dial remembers its own choice. This page explains what each dial shows and how to read it. To change dial, see [Interface](interface.md).

When you swipe from right to left, the dials follow one another in this order:

| # | Dial | Name shown on screen |
| --- | --- | --- |
| 1 | True solar time | True solar time |
| 2 | Mean solar time | Mean solar time |
| 3 | Latin hours | Latin hours |
| 4 | Legal time | Legal time |

After the legal time dial, you return to the true solar time dial. True solar time is also the dial you see the first time you open the app.

______________________________________________________________________

## Layout options

The **Look** tab of the Settings panel has three options that change the layout of the dial you are looking at. A row appears only when it means something for that dial.

| Option | Dials | Choices |
| --- | --- | --- |
| **Hours** | All dials | 12 hours, 24 hours |
| **Zero position** | Latin hours in the 12-hour layout | Top, Bottom, Switching |
| **Zero position** | True solar, mean solar and legal time in the 24-hour layout | Top, Bottom |
| **Number of hands** | True solar, mean solar and legal time in the 24-hour layout | One, Two |

The **Hands style** option (Dauphine or Breguet) applies to every dial.

______________________________________________________________________

## Solar and legal time

The three dials of this family follow the same rules. They differ by the time scale they show. When **Time readout** is switched on, the time is also written in 24-hour format, for example 13:05.

### True solar time

This is the time of the Sun itself, the time a simple sundial would read. The dial shows 12:00 when the Sun is at its highest in the sky at your place. The app calculates it from your longitude and from the equation of time.

### Mean solar time

This is the time of an ideal Sun moving at a constant pace, so it removes the equation of time. It depends only on your longitude: every degree of longitude east of Greenwich puts it four minutes ahead of UTC, and every degree west puts it four minutes behind.

### Legal time

This is the official time of the time zone of the place shown, daylight saving time included. It is the only dial that can have a second hand (**Display → Second hand**), in the 12-hour as in the 24-hour layout. When you explore another place or fix a date and time, the second hand stands still.

<!-- TODO: ![True solar, mean solar and legal time dials side by side](assets/dials-three-times.png) -->
![True solar, mean solar and legal time dials side by side](assets/dials-three-times.png)
/// caption
The same instant, read on the legal time, true solar time and mean solar time dials.
///

### The 12-hour layout

This is the ordinary dial: an hour hand, a minute hand and twelve hour marks, with 12 at the top.

### The 24-hour layout

On a 24-hour dial, the hour hand makes one turn a day. Hours are numbered 1 to 24, and midnight is written 24. Three more things change.

- **Zero position.** With **Bottom** (the default), midnight is at the bottom and noon at the top. With **Top**, midnight is at the top and noon at the bottom. The numerals, the hand and the sky ring all turn together.
- **One hand** (the default). A single hand points at the hour and, between two marks, at how far you are into it. Each hour has six divisions of ten minutes, and the half hours have a slightly longer mark. The numerals 24, 3, 6, 9, 12, 15, 18 and 21 are slightly larger.
- **Two hands.** The short hand reads the hours on the numerals, and the long hand reads the minutes on an outer track of 60 divisions, with a stronger mark every five minutes. The hour marks give way to this minute track.

<!-- TODO: ![The three solar and legal dials in the 24-hour layout](assets/dials-24h.png) -->

The sky ring covers the whole day on a 24-hour dial, so dawn and dusk both show when **Show ring** is set to **Always**. With **Near twilight**, only the part close to the hand shows, while it moves through a golden hour or a twilight. See [The sky ring](#the-sky-ring).

### How far apart are they?

The Details panel gives the offsets in numbers. Read it from top to bottom:

- **Legal time** is the legal time of the place;
- **Mean solar time deviation** is how far the mean solar time is from the legal time, because of your longitude and of daylight saving time;
- **Equation of time** is the difference between true and mean solar time;
- **True solar − legal** is the sum of the two previous offsets;
- **True solar time** is the result.

![The Details panel next to a dial](assets/details-panel.png){ width="600" }
/// caption
The Details panel, from legal time to true solar time.
///

______________________________________________________________________

## The date

The **Date** switch of the **Display** tab shows the day of the month. The day changes at midnight of the time the dial displays: legal midnight on the legal time dial, mean solar midnight on the mean solar time dial, and true solar midnight on the true solar time dial and on the Latin hours dial.

- **On the solar and legal dials**, the day appears in a small window at 3 o'clock, as on a wristwatch. In the 24-hour layout, this window takes the place of the numeral at 3 o'clock (6 or 18, depending on the zero position).
- **Weekday**, a switch below **Date** that only works when the date is shown, adds a second window to the left of the first one with the first three letters of the day of the week, in the language of your device.
- **On the Latin hours dial**, the date is written under the dial, with the full name of the day: for example, *Tuesday 22*. There is no separate switch for the weekday.

______________________________________________________________________

## Latin hours

Latin hours are temporal hours. The daylight between sunrise and sunset is divided into twelve equal parts, and so is the night between sunset and the next sunrise. A Latin hour lasts about an hour only at the equinoxes; the rest of the year, a day hour and a night hour have different lengths, which the Details panel gives in minutes (**Latin hour duration (day / night)**).

### Reading the hand

The twelve hours have Latin ordinal names: *prima*, *secunda*, *tertia*, *quarta*, *quinta*, *sexta*, *septima*, *octava*, *nona*, *decima*, *undecima* and *duodecima*. Each name is followed by *diei* (of the day) or *noctis* (of the night), as in *Hora tertia noctis*.

The Latin hours dial has a single hand, which moves continuously. Its position tells you both the hour and how far you are into it.

### The 12-hour layout

The hand turns once between sunrise and sunset, then once more between sunset and sunrise. It therefore points at the same place at sunrise and at sunset. Which of the two it is, day or night, is told by the readout (*diei* or *noctis*), by the **Day/night indicator** and by the sky ring. The dial shows the twelve hours as the numerals I to XII.

**Zero position** tells where sunrise and sunset fall.

- With **Bottom**, true noon and midnight are at the top, as on a conventional clock where 12 is at the top.
- With **Top**, sunrise and sunset are at the top, and noon and midnight are at the bottom.
- With **Switching**, hour 0 is at the bottom by day and at the top by night. Noon is therefore always at the top and midnight at the bottom, as on a 24-hour solar dial. The dial turns by half a turn at sunrise and at sunset, with a short fade.

**Bottom** and **Top** are only a matter of taste: the two layouts show the same time. **Switching** is the one that changes what you see, because the dial turns twice a day.

On this layout, the sky ring shows the whole current phase. By day, that is the two golden hours, the morning one and the evening one; by night, all the twilights you have chosen, dusk and dawn.

### The 24-hour layout

In the 24-hour layout, the hand makes one turn a day: sunrise is at the left, noon at the top, sunset at the right and midnight at the bottom. There is no zero position to choose. Two series of numerals, I to XII, run around the dial: the first, in larger type, for the hours of the day; the second, smaller and fainter, for the hours of the night. Each Latin hour has four divisions, and the half hour has a slightly longer mark.

<!-- TODO: ![The Latin hours dial in the 24-hour layout](assets/latin-24h.png){ width="400" } -->

### The readout

When **Time readout** is switched on, the Latin hours dial shows the Latin time as two numbers, followed by *diei* or *noctis*: for example, **03.25 diei**. The first number counts the Latin hours elapsed since sunrise (or since sunset at night), and the second is a hundredth of an hour. So 03.25 diei is a quarter of the way into the fourth hour of the day.

The name of the current hour, for example *Hora quarta diei*, has its own switch, **Latin hour name**. When both are on, the name comes first, in italic type, with the number below it. Each can also be shown alone.

![The same hand position by day and by night](assets/latin-day-night.png){ width="600" }
/// caption
The same hand position, by day (diei) and by night (noctis).
///

### When the Sun does not rise or set

Near the poles, around the solstices, the Sun may stay above or below the horizon all day. There is no sunrise, no sunset and so no Latin hours. In this case, the Latin hours dial shows the true solar time on an ordinary dial of the same layout, 12 or 24 hours, and the Details panel says **Polar day** or **No sunrise**. In the 24-hour layout, noon stays at the top, so the hand does not jump.

![A Latin hours dial in polar day](assets/latin-polar-fallback.png){ width="400" }
/// caption
At Tromsø in midsummer, the Latin hours dial falls back to true solar time.
///

______________________________________________________________________

## The sky ring

The sky ring is a band of colour around the dial. It marks the **golden hours** and the **twilights** (civil, nautical and astronomical) of the day, as they are at your place. The night itself is never drawn. The 24-hour sky strip, which you can switch on in the **Display** tab, is a separate indication: it always shows the whole day.

Each dial has its own settings, in the **Sky ring** group of the **Look** tab.

| Setting                 | Choices                             | What it does                                                 |
|-------------------------|-------------------------------------|--------------------------------------------------------------|
| **Show ring**           | Never, Near twilight, Always        | When the ring is drawn                                       |
| **Transition duration** | None, 10, 20, 30 or 60 minutes      | How long the ring takes to appear and to fade away around a golden hour or a twilight, with **Near twilight** |
| **Golden hour**         | On, Off                             | Whether the golden hours are displayed on the ring           |
| **Up to**               | None, Civil, Nautical, Astronomical | The darkest twilight to include. **None** keeps only the golden hours |

In the **Look** tab, **Night starts at** is a separate setting: it sets the instant you consider as the beginning of the night (sunset, or the end of civil, nautical or astronomical twilight). It determines the instant when the “Day/night indicator” switches.*

### When the ring is visible

- **Never**: no ring.
- **Always**: the ring is always drawn. On a 24-hour dial, it covers the whole day, with both dawn and dusk.
- **Near twilight**: the ring shows only while the hand is close to a golden hour or a twilight, and only the part close to the hand. Between two transitions, the dial stays clean.
- **Exploration**: when you explore another place or a fixed date and time, the ring is always fully visible, whatever you chose, so that you can see the sky of that day.

### What a 12-hour dial shows

On the 12-hour dials, the ring shows the half of the day you are in.

- **Solar and legal time**: the morning or the evening, depending on the time the dial displays (before or after 12:00).
- **Latin hours**: the whole current phase. By day, both golden hours; by night, all the twilights you have chosen, up to the limit set by **Up to**. With **Near twilight** and the real time, only the transition in progress.

When the Sun neither rises nor sets, there is nothing to mark, and the ring stays empty.

With **Differentiate Without Color** switched on, thin lines mark the boundaries between the zones of the ring.

## Sextant

Sextant Steel and Sextant Gold are watch-inspired designs with a black face, twelve dots, syringe-shaped hands and LCD-style segmented characters. Steel has a steel bezel; Gold combines a gold outer bezel with a steel inner ring. Both use a 12-hour analog layout and support true solar, mean solar and legal time, but not Latin hours.

The hour and minute hands advance in 30-second steps of the displayed time. This movement also applies to solar time; it does not change the underlying time calculation.

### Date and seconds on the dial

The following choices concern the indications inside the dial, not the separate time readout or date line below it. In Look, the Dial section offers Date and, for legal time, Seconds (Off, Numeric or Hand).

| Date | Seconds | Indication inside Sextant |
| --- | --- | --- |
| On | Off | Two weekday letters on the left and the day of the month on the right |
| On | Numeric | Two second digits on the left, replacing the weekday; the day of the month stays on the right |
| On | Hand | Weekday and day of the month, with a second hand |
| Off | Off | No date or numeric time groups |
| Off | Numeric | Hours on the left, minutes at 6 o’clock and seconds on the right |
| Off | Hand | A second hand, without date groups |

The weekday follows Date: there is no separate Weekday switch for Sextant. Numeric seconds and the second hand are available only for legal time. With solar time, Date shows the weekday and day of the month without seconds.

In the current design, the complete numeric time uses 24-hour hours without a leading zero, two-digit minutes and seconds, and a dot after the hours: for example, `1.02 03`. The analog face remains a 12-hour face.

### Day and night

When the day/night symbol is selected, it stays at the same position in every numeric display mode and uses the same colour as the characters. In the night variant, the characters are bronze, the hand bodies and hub are anthracite, and the hand inserts and hour dots are pale green. Only the hand inserts have a glow.

These colours and proportions are still being refined; the display behaviour is the current functional reference.
