# "supercamera" USB endoscope protocol

Reverse-engineered notes for the cheap dual-lens USB-C borescopes (Amazon "Kinpthy W400-B" and many
look-alikes). They show up as:

| Field | Value |
|-------|-------|
| USB ID | `2CE3:3828` |
| Manufacturer / product | `Geek szitman` / `supercamera` |
| Firmware family | vendor `i4season`, product `su4p-002`, fw `5.0.13` |
| Sensor output | 640×480, YUYV 4:2:2, ~18 fps |

## Why it doesn't work as a normal camera on iPhone

It isn't a UVC webcam. The two USB interfaces are vendor-specific `FF/F0` — Apple's **iAP2 / MFi
accessory** interfaces — and the device carries an Apple authentication chip. On iOS the only way
in is the `ExternalAccessory` framework:

* Interface 0 (`iAP Interface`): iAP2 control link, handled by iOS.
* Interface 1, named **`com.ihighsky.dptl`**: the accessory data channel (bulk IN `0x82`, bulk OUT
  `0x02`, 512-byte packets, on alt-setting 1). That string is the `EAAccessory` protocol name.

Add it to the app's Info.plist:

```xml
<key>UISupportedExternalAccessoryProtocols</key>
<array><string>com.ihighsky.dptl</string></array>
```

then open `EASession(accessory:forProtocol: "com.ihighsky.dptl")`.

## Commands (host → camera)

Five bytes: `CC BB <id> 00 00`.

| id | Meaning |
|----|---------|
| `01` | Device info |
| `05` | Start streaming |
| `06` | Stop streaming |

(The vendor SDK also has an optional `CC BB EE 02 00 <idx> <rand>` challenge; a failure is only logged
and the camera streams fine without it.)

## Device info response

500 bytes, `CC BB 01 …`. Offsets below are after the first 6 bytes:

| Offset | Size | Field |
|--------|------|-------|
| `0x00` | 1 | config version |
| `0x01` | 16 | vendor (NUL-terminated) |
| `0x11` | 16 | product |
| `0x21` | 16 | firmware |
| `0x29` | 1 | pixel format (`2` = YUYV) |
| `0x2A` | 4 | max payload, LE (`0x96000` = 614400) |
| `0x2E` | 2 | width, LE (640) |
| `0x30` | 2 | height, LE (480) |

## Video stream

After `start`, the stream is `T D T D T D …` where

* `D` = `width × height × 2` bytes of **full-range YUYV** (`Y0 U Y1 V`, BT.601),
* `T` = 511-byte trailer that **precedes** the frame it describes:
  `DD CC 01 <payloadLen LE32> <button> <hasGyro> …`. Byte 7 is 1 while the camera's physical
  snapshot button is held.

Over raw USB each `D+T` is one bulk transfer (614 911 bytes). The camera occasionally sends a short
frame; drop it and re-lock on the next trailer signature. Don't depend on read boundaries — iOS may
chunk `EAInputStream` reads differently.

## Zoom

There is no zoom command or zoom field in this protocol. Zoom is digital (crop) in the app.

## Reproducing on a Mac

`Tools/UsbProbe/usb_probe.c` (needs `brew install libusb`) prints the device info and saves a frame.
View it with e.g. `ffmpeg -f rawvideo -pixel_format yuyv422 -video_size 640x480 -i frame.yuv frame.png`.
