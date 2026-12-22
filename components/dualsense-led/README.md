# DualSense LED

Matches a connected DualSense / DualSense Edge lightbar to your iNiR accent color.

- Open it from the app launcher (**DualSense LED**), or `inir dualsense-led toggle`.
- Turn **Sync on**: while enabled, the lightbar follows `Appearance.colors.colPrimary` as it changes. Turn off to stop.
- Its option lives in `~/.config/inir/plugins/dualsense-led.json`.

## How it works

Runs a small stdlib Python helper (`set_led.py`) that writes the DualSense HID output report to the controller's `hidraw` node (USB and Bluetooth). No `sudo`, no packages.

## Requirements / limits

- A DualSense or DualSense Edge connected (USB or Bluetooth).
- Works for the **active local session** (udev `uaccess` grants the hidraw device, like Steam). It does not work over SSH / non-seat sessions.
- If no controller is found or the device is not writable, it does nothing. The sync is opt-in and runs only on color changes (no polling/timer).
