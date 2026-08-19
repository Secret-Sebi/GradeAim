import Foundation

enum Bundesland: String, Codable, CaseIterable, Identifiable {
    case badenWuerttemberg = "Baden-Württemberg"
    case bayern = "Bayern"
    case berlin = "Berlin"
    case brandenburg = "Brandenburg"
    case bremen = "Bremen"
    case hamburg = "Hamburg"
    case hessen = "Hessen"
    case mecklenburgVorpommern = "Mecklenburg-Vorpommern"
    case niedersachsen = "Niedersachsen"
    case nordrheinWestfalen = "Nordrhein-Westfalen"
    case rheinlandPfalz = "Rheinland-Pfalz"
    case saarland = "Saarland"
    case sachsen = "Sachsen"
    case sachsenAnhalt = "Sachsen-Anhalt"
    case schleswigHolstein = "Schleswig-Holstein"
    case thueringen = "Thüringen"

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .badenWuerttemberg: return "BW"
        case .bayern: return "BY"
        case .berlin: return "BE"
        case .brandenburg: return "BB"
        case .bremen: return "HB"
        case .hamburg: return "HH"
        case .hessen: return "HE"
        case .mecklenburgVorpommern: return "MV"
        case .niedersachsen: return "NI"
        case .nordrheinWestfalen: return "NW"
        case .rheinlandPfalz: return "RP"
        case .saarland: return "SL"
        case .sachsen: return "SN"
        case .sachsenAnhalt: return "ST"
        case .schleswigHolstein: return "SH"
        case .thueringen: return "TH"
        }
    }

    /// Anzahl der Schuljahre am Gymnasium (G8 = 12, G9 = 13)
    var gymnasiumYears: Int {
        switch self {
        case .berlin, .brandenburg, .mecklenburgVorpommern, .sachsen, .sachsenAnhalt, .thueringen:
            return 13
        default:
            return 12
        }
    }

    var gymnasiumModelLabel: String {
        gymnasiumYears == 12 ? "G8 (12 Jahre)" : "G9 (13 Jahre)"
    }

    static let oberstufenStufen = ["Q1", "Q2", "EF", "11", "12", "13"]
}
