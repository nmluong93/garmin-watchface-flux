# Watch face reference (Forerunner 55)

`fr55-expected-ui.jpg` is the **target look** of the watch face on a real Forerunner 55
(208x208 MIP screen), cropped and straightened from a photo of the watch.

Every CI run of **Simulator Tests (Forerunner 55)** puts it next to the simulator
screenshot in `simulator-comparison.png` (artifact `simulator-results-fr55`, folder `<face>/`), so you can
check a layout change against the target without a watch.

What the reference shows (values are live data, not fixed):

| Area | Content |
|---|---|
| Top | Battery % with battery icon |
| Upper left | A value with icon (6.9); temperature (27°C) with weather icon |
| Upper right | Sunrise/sunset-style time (05:58) with icon; short text field (VVCT) |
| Centre | Large hour:minute (21:50), seconds (04) to the right |
| Below time | Day + date (THU 3, 23 below) |
| Lower left | Heart rate (69) with arc gauge |
| Lower right | A value (28) with arc gauge + icon |
| Bottom | Steps (8237) |
| Edge | Accent-coloured tick marks around the bezel |

This is a visual reference only: the comparison is reviewed by eye, it is not an automatic
pixel match (a photo of a real watch can't be compared pixel-for-pixel with the simulator).
