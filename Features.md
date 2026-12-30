# Features

## Endoscope Camera
Live preview from the USB-C "supercamera" borescope (USB `2CE3:3828`) on iPhone via the
`ExternalAccessory` framework (MFi protocol `com.ihighsky.dptl`). Includes:
- Digital zoom (pinch, drag to pan, slider/±, double-tap to reset).
- Rotate (quarter turns), flip, and black-and-white buttons, plus a light/dark toggle.
- Photo and video capture, saved to the Photos library (on-screen shutter, or the camera's own button for photos).
- A cleaned-up, enlarged picture: noise reduction, Lanczos enlargement to 1280 px, and sharpening.
- An accessory diagnostics panel.

Protocol write-up: `Documentation/EndoscopeProtocol.md`.

Architecture notes:
- `Endoscope/Protocol` is pure value types (commands, device info, frame assembler, YUYV conversion), with
  no dependency on `ExternalAccessory`, so it's unit-tested against bytes captured from a real camera.
- `Endoscope/Transport/EndoscopeSession` owns the `EASession` on a dedicated run-loop thread.
- The frame assembler locks on the 7-byte trailer signature instead of trusting read sizes.
- `Endoscope/Imaging` turns raw 640×480 frames into the displayed picture: orient, crop (zoom), denoise,
  enlarge, sharpen, optional grayscale. The result is what is shown, saved and recorded, so all three match.
- `Endoscope/Capture` writes H.264 `.mp4` files (`EndoscopeVideoRecorder`) and saves to Photos
  (`EndoscopeMediaLibrary`, add-only access).
- Zoom is a crop (`EndoscopeZoom`); the camera has no hardware zoom, and its MFi resolution query is
  unsupported, so 640×480 is the only mode.
