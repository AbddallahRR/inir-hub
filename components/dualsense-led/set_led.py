#!/usr/bin/env python3
# Set DualSense/DualSense Edge lightbar color over hidraw (stdlib only).
# Usage: set_led.py R G B  (0-255). Works for the active local session via uaccess.
import glob, os, sys, zlib

VID = "054C"
PIDS = {"0CE6", "0DF2", "0DF3"}  # DualSense, DualSense Edge


def clamp(v):
    return max(0, min(255, int(v)))


def find_controllers():
    out = []
    for ue in glob.glob("/sys/class/hidraw/hidraw*/device/uevent"):
        info = {}
        try:
            for line in open(ue):
                if "=" in line:
                    k, v = line.rstrip().split("=", 1)
                    info[k] = v
        except OSError:
            continue
        hid = info.get("HID_ID", "")  # BUS:VID:PID (each 8 hex chars)
        parts = hid.split(":")
        if len(parts) != 3:
            continue
        vid = parts[1].upper()[-4:]
        pid = parts[2].upper()[-4:]
        bus = parts[0].upper()[-4:]
        if vid != VID:
            continue
        if pid not in PIDS and "DualSense" not in info.get("HID_NAME", ""):
            continue
        dev = "/dev/" + os.path.basename(os.path.dirname(os.path.dirname(ue)))
        out.append((dev, bus == "0005"))  # 0005=BT, 0003=USB
    return out


def usb_report(r, g, b):
    # Report 0x02, common block at +1. Layout/flags match DualSenseClient.
    rpt = bytearray(48)
    rpt[0] = 0x02
    c = 1
    rpt[c + 1] = 0x01 | 0x04        # flag1: AllowMuteLight | AllowLedColor
    rpt[c + 38] = 0x01 | 0x02       # flag2: AllowBrightnessChange | AllowColorFadeAnim
    rpt[c + 41] = 0x00              # light fade animation
    rpt[c + 42] = 0x00              # light brightness: high
    rpt[c + 44], rpt[c + 45], rpt[c + 46] = r, g, b
    return bytes(rpt)


def bt_report(r, g, b, seq=0):
    # Report 0x31, tag 0x10, common block at +3. Layout/CRC match DualSenseClient.
    rpt = bytearray(78)
    rpt[0] = 0x31
    rpt[1] = (seq & 0x0F) << 4
    rpt[2] = 0x10
    c = 3
    rpt[c + 1] = 0x01 | 0x04        # flag1: AllowMuteLight | AllowLedColor
    rpt[c + 38] = 0x01 | 0x02       # flag2: AllowBrightnessChange | AllowColorFadeAnim
    rpt[c + 41] = 0x00              # light fade animation
    rpt[c + 42] = 0x00              # light brightness: high
    rpt[c + 44], rpt[c + 45], rpt[c + 46] = r, g, b
    crc = zlib.crc32(bytes(rpt[:-4]), zlib.crc32(bytes([0xA2]))) & 0xFFFFFFFF
    rpt[-4:] = crc.to_bytes(4, "little")
    return bytes(rpt)


def main():
    if len(sys.argv) != 4:
        print("usage: set_led.py R G B", file=sys.stderr)
        return 2
    r, g, b = map(clamp, sys.argv[1:4])
    ctrls = find_controllers()
    if not ctrls:
        print("no DualSense controller found", file=sys.stderr)
        return 1
    ok = False
    for dev, is_bt in ctrls:
        payload = bt_report(r, g, b) if is_bt else usb_report(r, g, b)
        try:
            fd = os.open(dev, os.O_WRONLY)
            try:
                os.write(fd, payload)
            finally:
                os.close(fd)
            print(f"{dev}: {'bt' if is_bt else 'usb'} -> {r} {g} {b}")
            ok = True
        except OSError as e:
            print(f"{dev}: {e}", file=sys.stderr)
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
