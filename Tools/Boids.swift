import Foundation
import simd

enum Boids {
    static let count = 14
    private typealias Vector = SIMD3<Float>

    struct Pose {
        let centerAndSize: SIMD4<Float>
        let directionAndWing: SIMD4<Float>
    }

    private struct Bird {
        var p: Vector
        var v: Vector
    }

    static func poses(flight: Int, frames: Int, duration: Double) -> [Pose] {
        let tau = Float.pi * 2
        let omega = tau / Float(duration)
        let steps = 5
        let dt = Float(duration) / Float(frames * steps)
        var seed = UInt32(flight + 1) &* 0x9E3779B9
        func random() -> Float {
            seed ^= seed << 13
            seed ^= seed >> 17
            seed ^= seed << 5
            return Float(seed >> 8) / 16777216
        }
        let phase = random() * tau
        let depth = Float(1 - flight / 2) * 46
        let phases = (0..<count).map { _ in random() * tau }
        let delays = (0..<count).map { _ in (random() - 0.5) * 1.36 }
        let agility = (0..<count).map { _ in 0.75 + random() * 0.5 }
        let wingbeats = (0..<count).map { _ in Float(Int((1.85 + Double(random()) * 0.95) * duration)) }

        // Broad currents guide the flock. Each bird still steers according to its own neighbors.
        func current(_ t: Float) -> Vector {
            let a = (flight.isMultiple(of: 2) ? t : -t) + phase
            let s = sin(a), c = cos(a)
            let wave = sin(2*a + phase)
            let bend = cos(3*a - phase)
            switch flight {
            case 0: return Vector(132*s, 24*wave - 17*c, depth - 72*c)
            case 1: return Vector(122*c + 21*wave, 27*s + 10*bend, depth + 66*wave)
            case 2: return Vector(94*s + 32*wave, 31*c - 9*bend, depth + 68*cos(2*a))
            case 3: return Vector(112*c, 22*wave + 12*s, depth + 76*s + 14*bend)
            case 4: return Vector(92*s - 25*bend, 22*c + 15*wave, depth - 56*c)
            default: return Vector(106*c, 17*bend - 16*s, depth + 64*sin(a + 0.75))
            }
        }
        func guide(_ t: Float) -> Bird {
            Bird(p: current(t), v: (current(t + 0.01) - current(t - 0.01)) * (omega / 0.02))
        }
        var birds = delays.map(guide)
        for i in birds.indices {
            birds[i].p += Vector(random()-0.5, random()-0.5, random()-0.5)*40
        }

        func advance(_ t: Float) {
            let snapshot = birds
            for i in snapshot.indices {
                let bird = snapshot[i]
                var center = Vector.zero, heading = Vector.zero, repulsion = Vector.zero
                var neighbors: Float = 0
                for j in snapshot.indices where j != i {
                    let delta = snapshot[j].p - bird.p
                    let d = simd_length(delta)
                    guard d < 63 else { continue }
                    if d < 28 { repulsion -= delta * ((28 - d) / max(0.01, d)) }
                    center += delta
                    heading += snapshot[j].v
                    neighbors += 1
                }
                var force = repulsion * 15
                if neighbors > 0 {
                    force += (heading / neighbors - bird.v) * 1.25
                    force += center / neighbors * 1.2
                }
                let f = phases[i]
                let target = guide(t + delays[i] + 0.21*sin(t+f))
                let wind = Vector(30*sin(2*t+f), 51*sin(t+f) + 31*cos(3*t-f), 38*cos(2*t-f))
                force += (target.p - bird.p) * 3.9 + (target.v - bird.v) * 2.4 + wind
                let velocity = bird.v + force * (dt * agility[i])
                let speed = max(0.01, simd_length(velocity))
                birds[i].v = velocity * (min(189, max(43, speed)) / speed)
                birds[i].p += birds[i].v * dt
            }
        }

        // Warm up, then blend adjacent laps of the simulation to close the seam.
        var prior: [[Bird]] = []
        var result: [Pose] = []
        for lap in 0..<4 {
            for frame in 0..<frames {
                let t = Float(frame) / Float(frames)
                if lap == 2 { prior.append(birds) }
                if lap == 3 {
                    let blend = Vector(repeating: t*t*(3 - 2*t))
                    var poses: [Pose] = []
                    for i in birds.indices {
                        let p = simd_mix(birds[i].p, prior[frame][i].p, blend)
                        let v = simd_mix(birds[i].v, prior[frame][i].v, blend)
                        let f = phases[i]
                        let beat = t*tau*wingbeats[i] + f + 0.6*sin(f + tau*t)
                        let glide = max(0, cos(2*tau*t + f))
                        let flap = 0.12 + sin(beat) * (0.88 - 0.78*glide)
                        poses.append(Pose(centerAndSize: SIMD4(p, 1 + 0.15*sin(f)),
                                          directionAndWing: SIMD4(simd_normalize(v), flap)))
                    }
                    result += poses.sorted { $0.centerAndSize.z > $1.centerAndSize.z }
                }
                for step in 0..<steps { advance(t*tau + Float(step)*dt*omega) }
            }
        }
        return result
    }
}
