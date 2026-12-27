# Experiment E, WPF data point

Run on 2026-12-26 21:27. Borderless WPF window with AllowsTransparency, 280 by 280 paper, 40 pixel transparent margin, drop shadow effect, scale, rotate and window movement every frame for 4000 ms.

- Frames rendered: 239
- Average frame time: 16.75 ms (59.7 frames per second)
- 95th percentile frame time: 18.2 ms
- Worst frame time: 82.66 ms
- Frames longer than two 60 Hz intervals (33.4 ms): 2
- Primary screen: 1920 by 1200 pixels before scaling

WPF reports its rendering tick through CompositionTarget.Rendering, which fires once per frame it draws. A transparent WPF window is drawn as a layered window, so every frame is composed on the CPU and copied to the desktop. These numbers are the cost of that path on this machine.
