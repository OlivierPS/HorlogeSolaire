# Dials ⬩ Seven ways to read the time
!!! info "About the screenshots"
    Most of the screenshots in this guide were taken on an iPad mini, using the Place and Time exploration features. Generally, the place shown is Paris, France.

Analog Solar Clock has seven dials, in three families: two solar time dials, the legal time dial and four Latin hours dials. This page explains what each one shows and how to read it. To change dial, see [Interface](interface.md).

When you swipe from right to left, the dials follow one another in this order:

| # | Dial | Name shown on screen |
| --- | --- | --- |
| 1 | True solar time | True solar time |
| 2 | Mean solar time | Mean solar time |
| 3 | Latin hours, one hand, origin at the bottom | Latin hours |
| 4 | Latin hours, one hand, origin at the top | Latin hours |
| 5 | Latin hours, two hands, origin at the bottom | Latin hours |
| 6 | Latin hours, two hands, origin at the top | Latin hours |
| 7 | Legal time | Legal time |

After the legal time dial, you return to the true solar time dial. True solar time is also the dial you see the first time you open the app.

______________________________________________________________________

## Solar and legal time

The three dials of this family look alike: an ordinary 12-hour dial with an hour hand and a minute hand. When **Time readout** is switched on, the time is also written in 24-hour format, for example 13:05. They differ by the time scale they follow.

### True solar time

This is the time of the Sun itself, the time a simple sundial would read. The dial shows 12:00 when the Sun is at its highest in the sky at your place. The app calculates it from your longitude and from the equation of time.

### Mean solar time

This is the time of an ideal Sun moving at a constant pace, so it removes the equation of time. It depends only on your longitude: every degree of longitude east of Greenwich puts it four minutes ahead of UTC, and every degree west puts it four minutes behind.

### Legal time

This is the official time of the time zone of the place shown, daylight saving time included. It is the only dial that can have a second hand (**Display → Second hand**). When you explore another place or fix a date and time, the second hand stands still.

![True solar, mean solar and legal time dials side by side](assets/dials-three-times.png)
/// caption
The same instant, read on the legal time, true solar time and mean solar time dials.
///

### How far apart are they?

The Details panel gives the offsets in numbers. Read it from top to bottom:

- **Civil time** is the legal time of the place;
- **Mean solar time deviation** is how far the mean solar time is from the civil time, because of your longitude and of daylight saving time;
- **Equation of time** is the difference between true and mean solar time;
- **True solar − civil** is the sum of the two previous offsets;
- **True solar time** is the result.

![The Details panel next to a dial](assets/details-panel.png){ width="600" }
/// caption
The Details panel, from civil time to true solar time.
///

### The day of the month

When **Date** is switched on, the dial shows the day of the month. The day changes at midnight of the time the dial displays: legal midnight on the legal time dial, mean solar midnight on the mean solar time dial, and true solar midnight on the true solar time dial and on the Latin hours dials.

______________________________________________________________________

## Latin hours

Latin hours are temporal hours. The daylight between sunrise and sunset is divided into twelve equal parts, and so is the night between sunset and the next sunrise. A Latin hour lasts about an hour only at the equinoxes; the rest of the year, a day hour and a night hour have different lengths, which the Details panel gives in minutes (**Latin hour duration (day / night)**).

### Reading the hands

The twelve hours have Latin ordinal names: *prima*, *secunda*, *tertia*, *quarta*, *quinta*, *sexta*, *septima*, *octava*, *nona*, *decima*, *undecima* and *duodecima*. Each name is followed by *diei* (of the day) or *noctis* (of the night), as in *Hora tertia noctis*.

The hour hand turns once between sunrise and sunset, then once more between sunset and sunrise. It therefore points at the same place at sunrise and at sunset. Which of the two it is, day or night, is told by the readout (*diei* or *noctis*), by the **Day/night indicator** and by the twilight ring.

- With **one hand**, the hand moves continuously. Its position tells you both the hour and how far you are into it.
- With **two hands**, the short hand shows the hour, as on a conventional clock, and the long hand turns once during each Latin hour, like a minute hand.

### Origin at the bottom or at the top

The origin of the dial is the place where sunrise and sunset fall.

- With the origin **at the bottom**, true noon and midnight are at the top, as on a conventional clock where 12 is at the top.
- With the origin **at the top**, sunrise and sunset are at the top, and noon and midnight are at the bottom.

The choice is only a matter of taste. The two layouts show the same time.

![The four Latin hours dials](assets/latin-four-dials.png){ width="600" }
/// caption
The four Latin hours dials at the same instant. Top row: one hand. Bottom row: two hands. Left: origin at the bottom. Right: origin at the top.
///


### The readout

When **Time readout** is switched on, a Latin hours dial shows the Latin time as two numbers, followed by *diei* or *noctis*: for example, **03.25 diei**. The first number counts the Latin hours elapsed since sunrise (or since sunset at night), and the second is a hundredth of an hour. So 03.25 diei is a quarter of the way into the fourth hour of the day. Below it, the app gives the name of the current hour: *Hora quarta diei*.

![The same hand position by day and by night](assets/latin-day-night.png){ width="600" }
/// caption
The same hand position, by day (diei) and by night (noctis).
///

### When the Sun does not rise or set

Near the poles, around the solstices, the Sun may stay above or below the horizon all day. There is no sunrise, no sunset and so no Latin hours. In this case, a Latin hours dial shows the true solar time on an ordinary dial, and the Details panel says **Polar day** or **No sunrise**.

![A Latin hours dial in polar day](assets/latin-polar-fallback.png){ width="400" }
/// caption
At Tromsø in midsummer, a Latin hours dial falls back to true solar time.
///
