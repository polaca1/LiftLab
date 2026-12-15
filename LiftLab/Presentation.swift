import Foundation

enum Language: String, CaseIterable {
    case spanish = "es"
    case english = "en"

    func text(_ spanish: String, _ english: String) -> String {
        self == .spanish ? spanish : english
    }
}

enum Shot: Int, CaseIterable {
    case opening, load, fixed, fixedReveal, moving, movingReveal, parallel, finish

    static let duration: Double = 180
    static let cuts: [Double] = [0, 15, 33, 59, 78, 106, 129, 159, duration]

    var start: Double { Self.cuts[rawValue] }
    var end: Double { Self.cuts[rawValue + 1] }

    static func at(_ seconds: Double) -> Shot {
        allCases.last(where: { seconds >= $0.start }) ?? .opening
    }

    func title(_ language: Language) -> String {
        switch self {
        case .opening: language.text("El peso de\nlevantar", "The weight\nof lifting")
        case .load: language.text("Una carga. Un metro.", "One load. One metre.")
        case .fixed: language.text("La rueda solo gira", "The wheel only turns")
        case .fixedReveal: language.text("La fuerza sigue ahí", "The force stays the same")
        case .moving: language.text("Ahora la rueda sube", "Now the wheel rises")
        case .movingReveal: language.text("La mitad de fuerza", "Half the force")
        case .parallel: language.text("La misma altura", "The same height")
        case .finish: language.text("La fuerza cambia.\nEl trabajo se conserva.", "Force changes.\nWork stays the same.")
        }
    }

    func caption(_ language: Language, second: Double) -> String {
        switch self {
        case .opening:
            language.text("Tres minutos para ver qué cambia al levantar una carga.", "Three minutes to see what changes when you lift a load.")
        case .load:
            language.text("Esta carga pesa 10 kg. Mira cómo dos poleas distintas la elevan hasta la misma marca.", "This load weighs 10 kg. Watch two different pulleys lift it to the same mark.")
        case .fixed:
            if second < 46 {
                language.text("La polea está sujeta al techo. Al tirar hacia abajo, la carga sube.", "The pulley hangs from the ceiling. Pull down, and the load rises.")
            } else {
                language.text("La carga sube tanto como baja el extremo libre de la cuerda.", "The load rises as far as the free end of the rope falls.")
            }
        case .fixedReveal:
            language.text("Un solo tramo sostiene la carga. Para subirla 1 m, tiramos de 1 m de cuerda con unos 98 N.", "One strand supports the load. To raise it 1 m, pull 1 m of rope with about 98 N.")
        case .moving:
            if second < 92 {
                language.text("La segunda rueda viaja junto a la carga. Fíjate en los dos tramos de cuerda que la sostienen.", "The second wheel travels with the load. Notice the two rope strands supporting it.")
            } else {
                language.text("Cada tramo se acorta un metro. Por eso el extremo libre recorre dos.", "Each strand shortens by one metre. That is why the free end travels two.")
            }
        case .movingReveal:
            language.text("Dos tramos comparten el peso. Bastan unos 49 N, a cambio de tirar de 2 m de cuerda.", "Two strands share the weight. You need about 49 N, and you pull 2 m of rope.")
        case .parallel:
            language.text("El ámbar usa más fuerza. El azul usa más cuerda. Ambos llegan juntos al mismo nivel.", "Amber uses more force. Blue uses more rope. Both arrive together at the same level.")
        case .finish:
            language.text("En el modelo ideal, las dos elevaciones requieren unos 98 J. En el mundo real, el rozamiento añade trabajo.", "In the ideal model, both lifts require about 98 J. In the real world, friction adds work.")
        }
    }
}

struct ProjectionFrame {
    let second: Double
    var shot: Shot { Shot.at(second) }
    var progress: Double { (second - shot.start) / (shot.end - shot.start) }
    var cutShade: Double {
        let start = min((second - shot.start) / 0.62, 1)
        let end = min((shot.end - second) / 0.38, 1)
        let visible = min(shot == .opening ? 1 : start, shot == .finish ? 1 : end)
        return (1 - max(visible, 0)) * 0.88
    }

    var lift: Float {
        switch shot {
        case .opening, .load: 0
        case .fixed: ease(36, 57)
        case .moving: ease(82, 105)
        case .parallel: ease(132, 155)
        default: 1
        }
    }

    private func ease(_ start: Double, _ end: Double) -> Float {
        let t = Float(min(max((second - start) / (end - start), 0), 1))
        return t * t * (3 - 2 * t)
    }
}
