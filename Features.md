# Features

## Endoscope Camera
Live preview from USB-C borescopes on iPhone and iPad. Two kinds are supported (`Documentation/SupportedCameras.md`):
the MFi "supercamera" (USB `2CE3:3828`, via `ExternalAccessory`, protocol `com.ihighsky.dptl`), and
standard UVC borescopes such as the Klein ET16 (via `AVCaptureDevice` external cameras, **iPad only**). Includes:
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
- `Endoscope/Transport/UVCCameraSession` streams UVC cameras through `AVCaptureSession`. Both sources feed the same processing, capture and zoom code.
- The frame assembler locks on the 7-byte trailer signature instead of trusting read sizes.
- `Endoscope/Imaging` turns raw 640×480 frames into the displayed picture: orient, crop (zoom), denoise,
  enlarge, sharpen, optional grayscale. The result is what is shown, saved and recorded, so all three match.
- `Endoscope/Capture` writes H.264 `.mp4` files (`EndoscopeVideoRecorder`) and saves to Photos
  (`EndoscopeMediaLibrary`, add-only access).
- Zoom is a crop (`EndoscopeZoom`); the camera has no hardware zoom, and its MFi resolution query is
  unsupported, so 640×480 is the only mode.
