# Experiment E, WinUI 3 data point

Run on 2026-12-26 22:51. Borderless WinUI 3 window made see-through as in PowerToys' TransparentWindow, 280 by 280 paper, 40 pixel transparent margin, composition drop shadow, scale, rotate and window movement every frame for 4000 ms, after 700 ms at rest.

- Frames rendered: 240
- Average frame time: 16.67 ms (60.0 frames per second)
- 95th percentile frame time: 16.82 ms
- Worst frame time: 17.57 ms
- Frames longer than two 60 Hz intervals (33.4 ms): 0
- Display scale: 125 percent. Window: 450 by 450 physical pixels

See-through check, from a screen capture of the window's rectangle taken before the window showed and one taken at rest:

- Margin corners, four 8 by 8 blocks: 256 of 256 pixels unchanged from what was behind the window
- Paper center: #FFF5B8, expected #FFF5B8
- 6 pixels below the paper, inside the shadow: #0C0C0C before, #0C0C0C with the window

WinUI 3 reports its UI thread frame through CompositionTarget.Rendering, the same measure the WPF data point uses. The window is a normal composition window, not a layered one: the paper, shadow, scale and tilt are drawn by the GPU compositor.

Read from the capture afterward, because the automated shadow pixel fell on a near-black window behind the note, where a soft shadow cannot darken anything visibly:

- Over a white window behind the note's left edge, rows 120 and 200, the ten pixels left of the paper fade from #FBFBFB at 9 pixels away to #F0F0F0 beside the paper. The soft shadow is drawn and blends with whatever is behind the window.
- Directly below the paper, over the near-black window, the first six rows read #0B0B0B against #0C0C0C further down.
