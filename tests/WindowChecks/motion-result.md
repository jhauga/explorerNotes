# Motion checks

Run on 2026-12-27 14:13 by Run-MotionChecks.ps1: 20 of 20 passed. No keystrokes or mouse input were simulated. Monitors: 1, at 125 percent scaling.

| Check | Result | Detail |
| --- | --- | --- |
| At rest: full size, straight | passed | scale 1, tilt 0 degrees, shadow 0.07 |
| Picked up: grows to about 1.03 and stays straight | passed | scale 1.0286, tilt 0 degrees, shadow 13.74 |
| Picked up: the shadow deepens | passed | 13.74 against 0.07 at rest |
| Picked up: the shadow is not cut off by the window edge | passed | step 0 at the window's bottom edge |
| Moving right: tilts clockwise, up to 3 degrees | passed | scale 1.0325, tilt 2.04 degrees, shadow 6.45 |
| Moving left: tilts the other way | passed | scale 1.0267, tilt -2.05 degrees, shadow 7.3 |
| Held still: straightens and stays lifted | passed | scale 1.0286, tilt 0 degrees, shadow 13.73 |
| Let go: back to full size, straight, rest shadow | passed | scale 1, tilt 0 degrees, shadow 0.07 |
| Frames while dragging with effects: 60 a second, no long frame | passed | 145 frames, average 16.63 ms, 95th percentile 17.99 ms, worst 32.74 ms, 0 over 33.4 ms |
| The note saw the setting turn off while it was held | passed |  |
| Setting turned off mid-drag: the note drops the lift and tilt at once | passed | scale 1, tilt 0 degrees, shadow 0.07 |
| Let go with the setting off: at rest | passed | scale 1, tilt 0 degrees, shadow 0.07 |
| Picked up with the setting off: no lift | passed | scale 1, tilt 0 degrees, shadow 0.07 |
| Moving with the setting off: no tilt | passed | scale 1, tilt 0 degrees, shadow 0.07 |
| The note saw the setting come back on | passed |  |
| Setting back on: the lift returns | passed | scale 1.0286, tilt 0 degrees, shadow 13.74 |
| Let go at the end: at rest | passed | scale 1, tilt 0 degrees, shadow 0.07 |
| The note closed cleanly | passed | exit code 0 |
| Windows' animation setting is as it was | passed |  |
| No error inside the check | passed |  |

## Measured on the screen

Scale is the paper's side against its size at rest. Tilt is read from the slope of the paper's top edge. Shadow is how much darker the white backdrop is from 10 to 30 device-independent pixels below the paper, on a scale of 0 to 255.

The last two columns are what the note's motion code held at that moment: whether it was lifted, and the tilt it had set on the paper.

| Moment | Effects on | Scale | Tilt, degrees | Shadow | Edge step | Lifted | Tilt set |
| --- | --- | --- | --- | --- | --- | --- | --- |
| at rest | True | 1 | 0 | 0.07 | 0 | False | 0 |
| picked up and held still | True | 1.0286 | 0 | 13.74 | 0 | True | 0 |
| moving right at full speed | True | 1.0325 | 2.04 | 6.45 | 0 | True | 2.43 |
| moving left at full speed | True | 1.0267 | -2.05 | 7.3 | 0 | True | -2.39 |
| held still after moving | True | 1.0286 | 0 | 13.73 | 0 | True | -0.02 |
| let go and settled | True | 1 | 0 | 0.07 | 0 | False | 0 |
| moving after the setting turned off | False | 1 | 0 | 0.07 | 0 | False | 0 |
| let go with the setting off | False | 1 | 0 | 0.07 | 0 | False | 0 |
| picked up with the setting off | False | 1 | 0 | 0.07 | 0 | False | 0 |
| moving right with the setting off | False | 1 | 0 | 0.07 | 0 | False | 0 |
| picked up after the setting came back on | True | 1.0286 | 0 | 13.74 | 0 | True | 0 |
| let go at the end | True | 1 | 0 | 0.07 | 0 | False | 0 |

## Frames

- drag with effects: 145 frames, average 16.63 ms, 95th percentile 17.99 ms, worst 32.74 ms, 0 over 33.4 ms
- drag while the setting turned off: 63 frames, average 16.32 ms, 95th percentile 17.93 ms, worst 29.69 ms, 0 over 33.4 ms
- drag with the setting off: 112 frames, average 16.55 ms, 95th percentile 17.85 ms, worst 31.68 ms, 0 over 33.4 ms
- drag after the setting came back on: 50 frames, average 16.68 ms, 95th percentile 17.86 ms, worst 34.42 ms, 1 over 33.4 ms

## Setting changes

- Windows' animation setting before the check: on
- Turned the setting off while the note was held and moving, as the check asked. Windows accepted it: True. Reads back as off
- Turned the setting back on while the note was open, as the check asked. Windows accepted it: True. Reads back as on
- Windows' animation setting after the check: on

## Events inside the note

- effects on at the start: True
- effects off 30 ms after the signal
- effects turned off during the drag: True
- effects on 62 ms after the signal
- effects back on: True
- long frame: : 108.4 ms, ending 918 ms after the drag began
- long frame: drag after the setting came back on: 34.4 ms, ending 344 ms after the drag began
