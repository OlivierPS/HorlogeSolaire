# Interface ⬩ Taps, swipes and controls

Analog Solar Clock keeps the screen calm: by default, you see the dial and little else. This page explains how to bring the controls back, change dial and open the panels.

## Two zones

The screen has two zones that react differently to a tap:

- **the dial**, which is a disc;
- **everything else**, including the corners of the square around the disc.

![The dial and the rest of the screen, marked on a screenshot](assets/interface-tap-zones.png){ width="400" }
/// caption
A tap on the disc hides the controls; a tap outside it shows them.
///


## Taps and swipes

| Gesture     | Where            | What happens                                                 |
|-------------|------------------|--------------------------------------------------------------|
| Tap         | Outside the dial | The controls appear. They disappear after five seconds without activity. |
| Tap         | On the dial      | If the name of the dial is invisible, it appears for two seconds.<br>If the controls are visible, they disappear immediately. |
| Swipe left  | On the dial      | Next dial.                                                   |
| Swipe right | On the dial      | Previous dial.                                               |

A swipe must be clear: a horizontal movement of about a centimetre or more, and clearly more horizontal than vertical. A swipe changes the dial and shows its name for two seconds, but it does not bring the controls back.

![A swipe from right to left on the dial](assets/interface-swipe.png){ width="400" }
/// caption
Swipe left on the dial to move to the next dial.
///

## Controls

Four round buttons appear on the dial:

- the **Previous Dial** and **Next Dial** arrows, on the left and right;
- the **Details** button (an *i*), at the top left, which reads **Show Details** or **Hide Details**;
- the **Settings** button (a gear), at the top right, which reads **Settings** or **Close settings**.

Using an arrow keeps the controls on screen for five more seconds. The button of an open panel stays visible. On iPhone and iPad, the status bar appears with the controls and stays while a panel is open.

![The dial with its four controls](assets/interface-controls.png){ width="400" }
/// caption
The previous and next arrows, the Details button and the Settings button.
///

## The dial name

The name of the dial appears for two seconds when you change dial or tap the dial. To keep it on screen, switch on **Dial name** in the **Display** tab.

## Panels

The **Details** and **Settings** panels open beside the clock when the window is wider than it is tall, and below it otherwise. Only one panel is open at a time, except when you explore another place or a fixed date and time: then **Details** stays above **Settings**, so that you can see the offsets while you change them. Opening a panel brings the controls back; closing it hides them at once.

![The Settings panel beside the clock on an iPad Mini in landscape orientation](assets/interface-wide.png){ width="600" }
/// caption
On a wide window, the panel opens beside the clock.
///


![The Settings panel below the clock on an iPad Mini in portrait orientation](assets/interface-narrow.png){ width="300" }
/// caption
On a narrow screen, the panel opens below the clock.
///


![Details above Settings during an exploration](assets/interface-details-exploration.png){ width="600" }
/// caption
While you explore another place or time, Details stays above Settings.
///

## Mac and keyboard

On a Mac, you can do everything from the keyboard:

| Action        | Shortcut | Menu                               |
|---------------|----------|------------------------------------|
| Next dial     | → or ⌥⌘→ | Dial → Next Dial                   |
| Previous dial | ← or ⌥⌘← | Dial → Previous Dial               |
| Settings      | ⌘,       | App menu → Settings…               |
| Details       | ⌘I       | View → Show Details / Hide Details |

The plain arrow keys change the dial without showing the controls. They are left to the text field when you are typing in one. On iPad, the same menu commands are available from the menu bar.

![The Dial menu on a Mac](assets/interface-mac-menu.png){ width="400" }
/// caption
The Dial menu, with its keyboard shortcuts.
///


## Accessibility

- **VoiceOver:** the dial is a single element, which reads its name and the time. Use the **Next Dial** and **Previous Dial** actions to change dial; the new name is announced.
- **VoiceOver and Switch Control:** the controls stay on screen, since a timer makes no sense for them.
- **Reduce Motion:** the dials cross-fade instead of sliding.
- **Larger Text** (iPhone and iPad): the texts around the dial grow with your setting, within a limit that keeps the dial readable.
