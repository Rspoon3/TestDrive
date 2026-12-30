# Supported cameras

TestDrive talks to two kinds of USB borescope. Neither needs Wi-Fi or Bluetooth.

## "supercamera" endoscopes (MFi)
USB `2CE3:3828`, protocol string `com.ihighsky.dptl`. Not a webcam: it is an MFi accessory, so iOS only
exposes it through `ExternalAccessory`. See `EndoscopeProtocol.md`. Implemented by `EndoscopeSession`.

## Standard USB video (UVC) borescopes
Example: Klein Tools ET16 ("Borescope for Android devices"), USB `05E3:F12A`, which reports itself as
"Integrated Camera" from "QJY-210227" with device class `EF/02/01` (interface association).

UVC cameras need no protocol work, but only on iPad. Apple documents `AVCaptureDevice.DeviceType.external`
as "on iPad, external devices are those that conform to the UVC specification", and the AVCam sample
likewise says "in iPadOS, connected external cameras". On a USB-C iPad running iOS 17+ the camera shows up
as an `AVCaptureDevice`; implemented by `UVCCameraSession`. On a Mac, the ET16 enumerates as 640×480 at
30 fps (`yuvs` / `420v`).

**iPhone does not list UVC cameras to apps**, so the ET16 cannot be used on an iPhone by this app (or any
app built on public APIs). The app shows a hint when it sees an iPhone with no camera found. The app must
declare `NSCameraUsageDescription`.

## Why Klein's own iOS app asks for Wi-Fi
The Klein Scope iOS app (`com.kleintools.et20`) is for Klein's Wi-Fi borescope, not the USB ET16. It joins
the camera's `KT-Borescope` access point and plays an MJPEG stream from
`http://192.168.168.1:8888/?action=stream`. The USB ET16 is sold for Android and Windows, which is why
Klein's iOS app can't use it.
