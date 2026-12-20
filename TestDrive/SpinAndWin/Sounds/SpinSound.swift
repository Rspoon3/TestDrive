import AudioToolbox

/// Short, locally synthesized cues that respect the device's silent switch.
final class SpinSound {
    private var id: SystemSoundID = 0

    init(_ name: String) {
        if let url = Bundle.main.url(forResource: name, withExtension: "wav") {
            AudioServicesCreateSystemSoundID(url as CFURL, &id)
        }
    }

    func play() {
        if id != 0 { AudioServicesPlaySystemSound(id) }
    }

    deinit {
        if id != 0 { AudioServicesDisposeSystemSoundID(id) }
    }
}
