import SwiftUI

// MARK: - Geometry primitives

enum PathSegment {
    case line(CGPoint, CGPoint)
    case quad(CGPoint, CGPoint, CGPoint)

    var startPoint: CGPoint {
        switch self {
        case .line(let a, _): return a
        case .quad(let a, _, _): return a
        }
    }

    var endPoint: CGPoint {
        switch self {
        case .line(_, let p): return p
        case .quad(_, _, let p): return p
        }
    }
}

struct HandStroke {
    var segments: [PathSegment]
    var length: CGFloat
}

extension Path {
    mutating func addSegment(_ segment: PathSegment) {
        switch segment {
        case .line(_, let p): addLine(to: p)
        case .quad(_, let c, let p): addQuadCurve(to: p, control: c)
        }
    }
}

// MARK: - Word model

struct HandWordModel: Identifiable {
    let id = UUID()
    let word: String
    let language: String
    let strokes: [HandStroke]
    let path: Path
    let width: CGFloat
    let height: CGFloat
    let totalLength: CGFloat

    init(word: String, language: String, strokes: [HandStroke]) {
        self.word = word
        self.language = language
        self.strokes = strokes
        self.totalLength = strokes.reduce(0) { $0 + $1.length }

        var built = Path()
        for stroke in strokes {
            guard let first = stroke.segments.first else { continue }
            built.move(to: first.startPoint)
            for segment in stroke.segments {
                built.addSegment(segment)
            }
            built.closeSubpath()
        }

        // Font space has Y pointing up: flip it for SwiftUI and normalise to origin.
        let flipped = built.applying(CGAffineTransform(scaleX: 1, y: -1))
        let bounds = flipped.boundingRect
        let normalised = flipped.applying(CGAffineTransform(translationX: -bounds.minX, y: -bounds.minY))

        self.path = normalised
        self.width = max(bounds.width, 1)
        self.height = max(bounds.height, 1)
    }
}

// MARK: - Contours from bundled font outlines

final class ContourLibrary {
    static let shared = ContourLibrary()

    struct RawFont: Decodable {
        let asc: Int
        let desc: Int
        let words: [RawWord]
    }

    struct RawWord: Decodable {
        let word: String
        let width: Double
        let subpaths: [RawSub]
    }

    struct RawSub: Decodable {
        let length: Double
        let cmds: [[Double]]
    }

    private var built: [String: [HandWordModel]] = [:]

    init() {
        guard let url = Bundle.main.url(forResource: "contours_en", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: RawFont].self, from: data)
        else { return }

        for (key, raw) in decoded {
            built[key] = raw.words.map { word in
                let strokes = word.subpaths.map { sub -> HandStroke in
                    var segments: [PathSegment] = []
                    var current = CGPoint.zero
                    for cmd in sub.cmds {
                        guard cmd.count >= 3 else { continue }
                        let code = Int(cmd[0])
                        if code == 0 {
                            current = CGPoint(x: cmd[1], y: cmd[2])
                        } else if code == 1 {
                            let p = CGPoint(x: cmd[1], y: cmd[2])
                            segments.append(.line(current, p))
                            current = p
                        } else if cmd.count >= 5 {
                            let c = CGPoint(x: cmd[1], y: cmd[2])
                            let p = CGPoint(x: cmd[3], y: cmd[4])
                            segments.append(.quad(current, c, p))
                            current = p
                        }
                    }
                    let length = segments.reduce(CGFloat(0)) { result, segment in
                        switch segment {
                        case .line(let a, let b):
                            return result + hypot(b.x - a.x, b.y - a.y)
                        case .quad(let a, let c, let b):
                            return result + hypot(c.x - a.x, c.y - a.y) + hypot(b.x - c.x, b.y - c.y)
                        }
                    }
                    return HandStroke(segments: segments, length: length)
                }
                return HandWordModel(word: word.word, language: "", strokes: strokes)
            }
        }
    }

    func words() -> [HandWordModel] { built["en"] ?? [] }
}

// MARK: - Library

enum HandWords {
    static let languages: [(String, String)] = [
        ("Hello", "АНГЛИЙСКИЙ"),
        ("Bonjour", "ФРАНЦУЗСКИЙ"),
        ("Ciao", "ИТАЛЬЯНСКИЙ"),
        ("Hola", "ИСПАНСКИЙ"),
        ("Hallo", "НЕМЕЦКИЙ"),
        ("Café", "ПОРТУГАЛЬСКИЙ"),
        ("Hej", "ШВЕДСКИЙ"),
        ("Ahoj", "ЧЕШСКИЙ"),
        ("Merhaba", "ТУРЕЦКИЙ"),
        ("Thanks", "СПАСИБО"),
        ("Love", "ЛЮБОВЬ"),
        ("Peace", "МИР"),
        ("Sky", "НЕБО")
    ]

    static let all: [HandWordModel] = ContourLibrary.shared.words().enumerated().map { index, model in
        HandWordModel(
            word: model.word,
            language: languages.first(where: { $0.0 == model.word })?.1 ?? "",
            strokes: model.strokes
        )
    }
}

// MARK: - Palettes

enum HandPalette: String, CaseIterable, Identifiable {
    case sunset, ocean, neon, candy, mono

    var id: String { rawValue }

    var name: String {
        switch self {
        case .sunset: return "Закат"
        case .ocean: return "Океан"
        case .neon: return "Неон"
        case .candy: return "Карамель"
        case .mono: return "Моно"
        }
    }

    var colors: [Color] {
        switch self {
        case .sunset:
            return [
                Color(red: 0.09, green: 0.47, blue: 0.70),
                Color(red: 0.16, green: 0.83, blue: 0.66),
                Color(red: 0.99, green: 0.86, blue: 0.13),
                Color(red: 0.99, green: 0.66, blue: 0.22),
                Color(red: 0.97, green: 0.38, blue: 0.30),
                Color(red: 0.85, green: 0.33, blue: 0.55),
                Color(red: 0.55, green: 0.38, blue: 0.75),
                Color(red: 0.33, green: 0.58, blue: 0.86)
            ]
        case .ocean:
            return [.cyan, .teal, .blue, .indigo, .purple]
        case .neon:
            return [.pink, .purple, .blue, .mint, .yellow]
        case .candy:
            return [.pink, .orange, .yellow, .green, .cyan]
        case .mono:
            return [.white, Color(white: 0.72), .white, Color(white: 0.84)]
        }
    }

    var gradient: LinearGradient {
        LinearGradient(
            stops: colors.enumerated().map { index, color in
                .init(color: color, location: Double(index) / Double(max(colors.count - 1, 1)))
            },
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Renderer

struct HandWritingView: View {
    let word: HandWordModel
    var progress: CGFloat
    var palette: HandPalette
    var showPen: Bool = true

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / max(word.width, 1), geo.size.height / max(word.height, 1)) * 0.86
            let ox = (geo.size.width - word.width * scale) / 2
            let oy = (geo.size.height - word.height * scale) / 2
            let transform = CGAffineTransform(translationX: ox, y: oy).scaledBy(x: scale, y: scale)
            let glyph = word.path.applying(transform)
            let reveal = max(0.001, min(1, progress))
            let rim = max(0.8, 1.1 * scale)

            ZStack {
                glyph
                    .fill(palette.gradient)
                    .blur(radius: 26)
                    .opacity(0.6)

                glyph
                    .fill(palette.gradient)

                // Glass sheen: translucent white sweep across the letters
                glyph
                    .fill(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.6),
                                .white.opacity(0.12),
                                .clear,
                                .white.opacity(0.25)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .blendMode(.plusLighter)
                    .opacity(0.75)

                // Edge light
                glyph
                    .stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.9), .white.opacity(0.3)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: rim
                    )
            }
            .mask(alignment: .leading) {
                GeometryReader { maskGeo in
                    LinearGradient(
                        stops: [
                            .init(color: .white, location: 0),
                            .init(color: .white, location: 0.9),
                            .init(color: .white.opacity(0.2), location: 1)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: max(2, maskGeo.size.width * reveal))
                }
            }
            .overlay {
                if showPen && progress > 0.01 && progress < 0.995 {
                    ZStack {
                        Circle()
                            .fill(.white.opacity(0.3))
                            .frame(width: 54, height: 54)
                            .blur(radius: 18)
                        Circle()
                            .fill(.white)
                            .frame(width: 8, height: 8)
                            .blur(radius: 2)
                    }
                    .position(x: geo.size.width * reveal, y: geo.size.height * 0.6)
                    .allowsHitTesting(false)
                }
            }
        }
    }
}
