import SwiftUI

enum Trail {
    static let size = CGSize(width: 347, height: 2_629)

    // Bottom to top, in the map's design coordinates. Each row starts with
    // a milestone. The turns leave room for the guide and tappable labels.
    static let points: [CGPoint] = [
        (88, 2545), (138, 2543), (187, 2533), (234, 2515), (278, 2486),
        (275, 2391), (228, 2356), (182, 2331), (135, 2303), (86, 2265),
        (53, 2167), (68, 2076), (116, 2019), (180, 1997), (247, 1988),
        (280, 1878), (230, 1834), (173, 1809), (121, 1795), (73, 1773),
        (53, 1665), (98, 1623), (151, 1591), (214, 1553), (265, 1508),
        (278, 1411), (231, 1365), (180, 1334), (125, 1315), (75, 1288),
        (55, 1172), (108, 1128), (165, 1103), (222, 1084), (270, 1057),
        (259, 961), (206, 922), (151, 887), (98, 850), (53, 809),
        (61, 713), (107, 670), (155, 642), (204, 613), (254, 569),
        (278, 467), (225, 422), (170, 402), (106, 389), (60, 340),
        (169, 292), (259, 268), (261, 175), (202, 148), (137, 129),
        (66, 115)
    ].map { CGPoint(x: $0, y: $1) }

    // Catmull–Rom tangents make adjoining cubic segments meet smoothly.
    // Subdivide the last cubic at t so the guide and the colored trail end
    // at exactly the same point, even mid-animation or when reversing.
    static func path(to progress: CGFloat) -> Path {
        let end = min(max(0, progress), CGFloat(points.count - 1))
        var path = Path()
        path.move(to: points[0])

        for i in 0..<Int(end.rounded(.up)) {
            let a = points[max(i - 1, 0)]
            let b = points[i]
            let c = points[i + 1]
            let d = points[min(i + 2, points.count - 1)]
            let control1 = CGPoint(x: b.x + (c.x - a.x) / 6, y: b.y + (c.y - a.y) / 6)
            let control2 = CGPoint(x: c.x - (d.x - b.x) / 6, y: c.y - (d.y - b.y) / 6)
            let t = min(end - CGFloat(i), 1)
            if t == 1 {
                path.addCurve(to: c, control1: control1, control2: control2)
            } else {
                func mix(_ p: CGPoint, _ q: CGPoint) -> CGPoint {
                    CGPoint(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t)
                }
                let p = mix(b, control1)
                let q = mix(control1, control2)
                let r = mix(control2, c)
                let s = mix(p, q)
                path.addCurve(to: mix(s, mix(q, r)), control1: p, control2: s)
            }
        }
        return path
    }

    static let fullPath = path(to: CGFloat(points.count - 1))
}
