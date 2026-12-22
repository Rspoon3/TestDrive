import SwiftUI

enum MapGuide: String, CaseIterable {
    case yumi = "Yumi"
    case carl = "Carl"

    var character: ImageResource { self == .yumi ? .mapYumi : .mapCarl }
    var camp: ImageResource { self == .yumi ? .mapYumiCamp : .mapCarlCamp }

    var background: Color {
        self == .yumi ? Color(red: 0.10, green: 0.30, blue: 0.345) : Color(red: 0.10, green: 0.09, blue: 0.30)
    }

    var paper: Color {
        self == .yumi ? Color(red: 1, green: 0.985, blue: 0.941) : Color(red: 0.81, green: 0.96, blue: 0.985)
    }

    var trail: Color {
        self == .yumi ? Color(red: 0.25, green: 0.58, blue: 0.55) : Color(red: 0.27, green: 0.26, blue: 0.56)
    }

    var stone: Color {
        self == .yumi ? Color(red: 0.47, green: 0.81, blue: 0.78) : Color(red: 1, green: 0.60, blue: 0.56)
    }

    var accent: Color {
        self == .yumi ? Color(red: 1, green: 0.75, blue: 0.32) : Color(red: 1, green: 0.70, blue: 0.64)
    }
}
