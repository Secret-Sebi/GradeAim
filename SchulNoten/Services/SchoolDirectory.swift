import Foundation

private final class SchulNotenModuleBundleToken {}

struct SchoolCatalogEntry: Codable, Hashable {
    let id: String
    let name: String
    let city: String
    let state: String
    let zip: String

    var displayName: String {
        city.isEmpty ? name : "\(name), \(city)"
    }

    var bundesland: Bundesland? {
        Bundesland.allCases.first { $0.shortName == state }
    }
}

enum SchoolDirectory {
    static let suggestionLimit = 80

    private static let realschuleCatalog: [SchoolCatalogEntry] = loadRealschuleCatalog()
    private static let realschuleByState: [String: [SchoolCatalogEntry]] = {
        Dictionary(grouping: realschuleCatalog, by: \.state)
    }()

    static func schools(for bundesland: Bundesland, schoolType: SchoolType) -> [String] {
        switch schoolType {
        case .gymnasium:
            return gymnasiumNames(for: bundesland)
        case .realschule:
            return (realschuleByState[bundesland.shortName] ?? []).map(\.displayName)
        }
    }

    static func suggestions(
        query: String,
        bundesland: Bundesland,
        schoolType: SchoolType,
        limit: Int = suggestionLimit
    ) -> [String] {
        switch schoolType {
        case .gymnasium:
            return rankedNameSuggestions(
                query: query,
                names: gymnasiumNames(for: bundesland),
                bundesland: bundesland,
                limit: limit
            )
        case .realschule:
            return rankedRealschuleSuggestions(query: query, bundesland: bundesland, limit: limit)
        }
    }

    static func filter(_ query: String, in schools: [String]) -> [String] {
        rankedNameSuggestions(query: query, names: schools, bundesland: nil, limit: schools.count)
    }

    private static func gymnasiumNames(for bundesland: Bundesland) -> [String] {
        switch bundesland {
        case .bayern: return bayern
        case .badenWuerttemberg: return badenWuerttemberg
        case .berlin: return berlin
        case .brandenburg: return brandenburg
        case .bremen: return bremen
        case .hamburg: return hamburg
        case .hessen: return hessen
        case .mecklenburgVorpommern: return mecklenburgVorpommern
        case .niedersachsen: return niedersachsen
        case .nordrheinWestfalen: return nordrheinWestfalen
        case .rheinlandPfalz: return rheinlandPfalz
        case .saarland: return saarland
        case .sachsen: return sachsen
        case .sachsenAnhalt: return sachsenAnhalt
        case .schleswigHolstein: return schleswigHolstein
        case .thueringen: return thueringen
        }
    }

    private static func loadRealschuleCatalog() -> [SchoolCatalogEntry] {
        let bundle = Bundle(for: SchulNotenModuleBundleToken.self)
        guard
            let url = bundle.url(forResource: "RealschuleSchools", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let decoded = try? JSONDecoder().decode([SchoolCatalogEntry].self, from: data)
        else {
            return []
        }
        return decoded
    }

    private static func rankedRealschuleSuggestions(
        query: String,
        bundesland: Bundesland,
        limit: Int
    ) -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return Array((realschuleByState[bundesland.shortName] ?? []).prefix(limit)).map(\.displayName)
        }

        let tokens = searchTokens(from: trimmed)
        var scored: [(Int, String)] = []
        scored.reserveCapacity(min(realschuleCatalog.count, 512))

        for entry in realschuleCatalog {
            let score = matchScore(for: entry, tokens: tokens, preferredState: bundesland.shortName)
            guard score > 0 else { continue }
            scored.append((score, entry.displayName))
        }

        return deduplicatedSortedNames(from: scored, limit: limit)
    }

    private static func rankedNameSuggestions(
        query: String,
        names: [String],
        bundesland: Bundesland?,
        limit: Int
    ) -> [String] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return Array(names.prefix(limit))
        }

        let tokens = searchTokens(from: trimmed)
        var scored: [(Int, String)] = []
        scored.reserveCapacity(names.count)

        for name in names {
            let foldedName = folded(name)
            var score = 0
            for token in tokens {
                if foldedName.hasPrefix(token) {
                    score += 120
                } else if foldedName.contains(token) {
                    score += 80
                } else {
                    score = 0
                    break
                }
            }
            if score > 0 {
                if let bundesland, foldedName.contains(folded(bundesland.rawValue)) {
                    score += 10
                }
                scored.append((score, name))
            }
        }

        return deduplicatedSortedNames(from: scored, limit: limit)
    }

    private static func matchScore(
        for entry: SchoolCatalogEntry,
        tokens: [String],
        preferredState: String
    ) -> Int {
        let haystacks = [
            folded(entry.name),
            folded(entry.city),
            folded(entry.zip),
            folded(entry.id),
            folded(entry.state)
        ]

        var score = 0
        for token in tokens {
            var tokenScore = 0
            if folded(entry.name).hasPrefix(token) {
                tokenScore = max(tokenScore, 140)
            }
            if haystacks.contains(where: { $0.contains(token) }) {
                tokenScore = max(tokenScore, 90)
            }
            if tokenScore == 0 {
                return 0
            }
            score += tokenScore
        }

        if entry.state == preferredState {
            score += 200
        }
        return score
    }

    private static func deduplicatedSortedNames(from scored: [(Int, String)], limit: Int) -> [String] {
        scored
            .sorted { lhs, rhs in
                if lhs.0 != rhs.0 { return lhs.0 > rhs.0 }
                return lhs.1.localizedCaseInsensitiveCompare(rhs.1) == .orderedAscending
            }
            .reduce(into: ([String](), Set<String>())) { partial, item in
                guard partial.0.count < limit else { return }
                guard partial.1.insert(item.1).inserted else { return }
                partial.0.append(item.1)
            }
            .0
    }

    private static func searchTokens(from query: String) -> [String] {
        query
            .split(whereSeparator: \.isWhitespace)
            .map { folded(String($0)) }
            .filter { !$0.isEmpty }
    }

    private static func folded(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "de_DE"))
    }

    private static let bayern: [String] = [
        "Adalbert-Stifter-Gymnasium Passau", "Albert-Einstein-Gymnasium München", "Albrecht-Altdorfer-Gymnasium Regensburg",
        "Andreas-Gymnasium München", "Arnold-Gymnasium Neustadt", "Asam-Gymnasium München",
        "Benedikt-Stattler-Gymnasium Bad Kissingen", "Bertolt-Brecht-Gymnasium München",
        "Dom-Gymnasium Freising", "Dominikus-Zimmermann-Gymnasium Landsberg", "Ernst-Moritz-Arndt-Gymnasium Greifswald",
        "Franz-Marc-Gymnasium Kochel", "Gabelsberger-Gymnasium München", "Garching-Gymnasium",
        "Gymnasium Ebersberg", "Gymnasium Erding", "Gymnasium Freising", "Gymnasium Fürstenfeldbruck",
        "Gymnasium Germering", "Gymnasium Gräfelfing", "Gymnasium Haar", "Gymnasium Herrsching",
        "Gymnasium Ismaning", "Gymnasium Karlsfeld", "Gymnasium Markt Schwaben", "Gymnasium München Berg am Laim",
        "Gymnasium München Feldmoching", "Gymnasium München Laim", "Gymnasium München Milbertshofen",
        "Gymnasium München Moosach", "Gymnasium München-Nord", "Gymnasium München Pasing",
        "Gymnasium München Riem", "Gymnasium München Sendling", "Gymnasium München Trudering",
        "Gymnasium Neubiberg", "Gymnasium Neuperlach", "Gymnasium Olching", "Gymnasium Ottobrunn",
        "Gymnasium Poing", "Gymnasium Pullach", "Gymnasium Rosenheim", "Gymnasium Starnberg",
        "Gymnasium Unterföhring", "Gymnasium Unterhaching", "Gymnasium Vaterstetten", "Gymnasium Wolfratshausen",
        "Hans-Carossa-Gymnasium Landshut", "Hans-Fischer-Gymnasium Burghausen", "Helene-Lange-Gymnasium Fürth",
        "Humboldt-Gymnasium Vaterstetten", "Ignaz-Günther-Gymnasium Freising", "Karolinen-Gymnasium Ansbach",
        "Kepler-Gymnasium Weilheim", "Luitpold-Gymnasium München", "Maria-Theresia-Gymnasium München",
        "Max-Planck-Gymnasium Garching", "Max-Planck-Gymnasium München", "Maximilianeum München",
        "Michaeli-Gymnasium München", "Mittelschule/Gymnasium Erding", "Münchner Marienschule",
        "Nymphenburger Gymnasium München", "Otto-von-Taube-Gymnasium Gauting", "Rupprecht-Gymnasium München",
        "Siebold-Gymnasium Würzburg", "St.-Anna-Gymnasium München", "St.-Georg-Gymnasium München",
        "Tassilo-Gymnasium Freising", "Theresiengymnasium München", "Werner-Heisenberg-Gymnasium Garching",
        "Wilhelm-Diß-Gymnasium München", "Wittelsbacher-Gymnasium München",
        "Adolf-Weber-Gymnasium München", "Burkhart-Gymnasium München",
        "Christophorus-Gymnasium Alzenau", "Dietrich-Bonhoeffer-Gymnasium Füssen", "Einstein-Gymnasium München",
        "Gymnasium Bad Aibling", "Gymnasium Bad Reichenhall", "Gymnasium Dachau", "Gymnasium Dingolfing",
        "Gymnasium Eichstätt", "Gymnasium Fürth", "Gymnasium Grafing", "Gymnasium Ingolstadt",
        "Gymnasium Kaufbeuren", "Gymnasium Kempten", "Gymnasium Landsberg am Lech", "Gymnasium Lindau",
        "Gymnasium Memmingen", "Gymnasium Miesbach", "Gymnasium Neumarkt", "Gymnasium Neusäß",
        "Gymnasium Pfaffenhofen", "Gymnasium Regensburg", "Gymnasium Schwabach", "Gymnasium Straubing",
        "Gymnasium Traunstein", "Gymnasium Weiden", "Gymnasium Würzburg", "Heinrich-Heine-Gymnasium München",
        "Johannes-Kepler-Gymnasium Weiden", "Lessing-Gymnasium München",
        "Ludwig-Thoma-Gymnasium Prien", "Marien-Gymnasium Würzburg", "Max-Joseph-Gymnasium München",
        "Montessori-Gymnasium Regensburg", "Oskar-Maria-Graf-Gymnasium Neuried", "Pindar-Gymnasium München",
        "Ricarda-Huch-Gymnasium München", "Schyren-Gymnasium Pfaffenhofen",
        "St.-Michael-Gymnasium München", "Staatliches Gymnasium Weilheim", "Wilhelm-Hausenstein-Gymnasium Dachau"
    ].sorted()

    private static let badenWuerttemberg: [String] = [
        "Albert-Schweitzer-Gymnasium Sindelfingen", "Bismarck-Gymnasium Karlsruhe", "Elly-Heuss-Gymnasium Stuttgart",
        "Friedrich-Ebert-Gymnasium Mannheim", "Gewerbliche Schule Göppingen", "Gymnasium Balingen",
        "Gymnasium Esslingen", "Gymnasium Heilbronn", "Gymnasium Leonberg", "Gymnasium Riedlingen",
        "Gymnasium Schramberg", "Gymnasium Tübingen", "Gymnasium Weingarten", "Hebel-Gymnasium Schwäbisch Hall",
        "Helmholtz-Gymnasium Heidelberg", "Hölderlin-Gymnasium Heidelberg", "Hohenstaufen-Gymnasium Göppingen",
        "Käthe-Kollwitz-Gymnasium Reutlingen", "Kepler-Gymnasium Freudenstadt", "Konrad-Adenauer-Gymnasium Heidelberg",
        "Lessing-Gymnasium Mannheim", "Lise-Meitner-Gymnasium Kirchheim", "Mörike-Gymnasium Göppingen",
        "Parler-Gymnasium Schwäbisch Gmünd", "Robert-Bosch-Gymnasium Ulm", "Schiller-Gymnasium Offenburg",
        "Spohn-Gymnasium Ravensburg", "Theodor-Heuss-Gymnasium Heilbronn", "Uhland-Gymnasium Tübingen",
        "Wagenburg-Gymnasium Stuttgart", "Wilhelmsgymnasium Stuttgart",
        "Gymnasium Böblingen", "Gymnasium Calw", "Gymnasium Ehingen", "Gymnasium Fellbach",
        "Gymnasium Freudenstadt", "Gymnasium Heidenheim", "Gymnasium Kirchheim", "Gymnasium Lörrach",
        "Gymnasium Mühlacker", "Gymnasium Nagold", "Gymnasium Pforzheim", "Gymnasium Reutlingen",
        "Gymnasium Sindelfingen", "Gymnasium Sinsheim", "Gymnasium Villingen-Schwenningen", "Gymnasium Waiblingen",
        "Hölderlin-Gymnasium Tübingen", "Königin-Olga-Stift-Gymnasium Stuttgart", "Lessing-Gymnasium Karlsruhe"
    ].sorted()

    private static let berlin: [String] = [
        "Arndt-Gymnasium Berlin", "Carl-von-Ossietzky-Gymnasium Berlin", "Evangelisches Gymnasium zum Grauen Kloster",
        "Fichte-Gymnasium Berlin", "Gymnasium am Park Friedrichshain", "Gymnasium Köllnische Heide",
        "Gymnasium Lankwitz", "Gymnasium Mariendorf", "Gymnasium Steglitz", "Gymnasium Tiergarten",
        "Heinrich-Hertz-Gymnasium Berlin", "Herder-Gymnasium Berlin", "Humboldt-Gymnasium Berlin",
        "John-Lennon-Gymnasium Berlin", "John-F.-Kennedy-Schule Berlin", "Lessing-Gymnasium Berlin",
        "Max-Delbrück-Gymnasium Berlin", "Max-Taut-Schule Berlin", "Nelson-Mandela-Schule Berlin",
        "Otto-Nagel-Gymnasium Berlin", "Paul-Natorp-Gymnasium Berlin", "Paulsen-Gymnasium Berlin",
        "Rosa-Luxemburg-Gymnasium Berlin", "Schiller-Gymnasium Berlin", "Sophie-Scholl-Schule Berlin",
        "Werner-von-Siemens-Gymnasium Berlin", "Willi-Graf-Gymnasium Berlin"
    ].sorted()

    private static let brandenburg: [String] = [
        "Albert-Einstein-Gymnasium Neuruppin", "Carl-Friedrich-Gauss-Gymnasium Halle",
        "Ernst-Barlach-Gymnasium Rathenow", "Fontane-Gymnasium Strausberg", "Gymnasium Am Stern Potsdam",
        "Gymnasium Potsdam", "Gymnasium Templin", "Gymnasium Wildau", "Heinrich-von-Kleist-Gymnasium Frankfurt (Oder)",
        "Herder-Gymnasium Berlin", "Humboldt-Gymnasium Potsdam", "Karl-Friedrich-Schinkel-Gymnasium Neuruppin",
        "Lise-Meitner-Gymnasium Königs Wusterhausen", "Max-Planck-Gymnasium Potsdam", "Oberstufenzentrum Potsdam",
        "Paul-Fahlisch-Gymnasium Lübben", "Rudolf-Breitscheid-Gymnasium Cottbus", "Schinkel-Gymnasium Brandenburg",
        "Theodor-Fontane-Gymnasium Rangsdorf", "Teltow-Fläming-Gymnasium Ludwigsfelde"
    ].sorted()

    private static let bremen: [String] = [
        "Alexander-von-Humboldt-Gymnasium Bremen", "Alte Gymnasium Bremen", "Bremen International School",
        "Gymnasium Bremen-Mitte", "Gymnasium Horn-Lehe", "Gymnasium Vegesack", "Hanse-Gymnasium Bremen",
        "Hermann-Böse-Gymnasium Bremen", "Oberschule am Leibnizplatz Bremen", "Oberschule an der Gartenstraße Bremen",
        "Oberschule an der Hermannstraße Bremen", "Oberschule an der Parkstraße Bremen",
        "Oberschule an der Waller Heerstraße Bremen", "Oberschule Findorff Bremen", "Oberschule Gete Bremen",
        "Oberschule Goethestraße Bremen", "Oberschule Hasenbüren Bremen", "Oberschule Huchting Bremen",
        "Oberschule Neustadt Bremen", "Oberschule Schwachhausen Bremen", "Schule am Leher Markt Bremen",
        "St.-Jürgen-Gymnasium Bremen", "Werder-Gymnasium Bremen"
    ].sorted()

    private static let hamburg: [String] = [
        "Albrecht-Thaer-Gymnasium Hamburg", "Christianeum Hamburg", "Gelehrtenschule des Johanneums Hamburg",
        "Gymnasium Altona", "Gymnasium Blankenese", "Gymnasium Eppendorf", "Gymnasium Farmsen",
        "Gymnasium Harvestehude", "Gymnasium Ohlsdorf", "Gymnasium Rahlstedt", "Gymnasium Stellingen",
        "Gymnasium Winterhude", "Heilwig-Gymnasium Hamburg", "Helene-Lange-Gymnasium Hamburg",
        "Heinrich-Hertz-Gymnasium Hamburg", "Humboldt-Gymnasium Hamburg", "Immanuel-Kant-Schule Hamburg",
        "Johanneum zu Lüneburg", "Lessing-Gymnasium Hamburg", "Lise-Meitner-Gymnasium Hamburg",
        "Max-Planck-Gymnasium Hamburg", "Oberalster-Gymnasium Hamburg", "Schule am Meer Hamburg",
        "Stadtteilschule Bramfeld", "Stadtteilschule Eidelstedt", "Stadtteilschule Winterhude",
        "Wilhelm-Gymnasium Hamburg",
        "Gymnasium Altona-Altstadt", "Gymnasium Barmbek", "Gymnasium Billstedt", "Gymnasium Horn",
        "Gymnasium Langenhorn", "Gymnasium Lokstedt", "Gymnasium Rahlstedt-Ost", "Gymnasium St. Pauli",
        "Heinrich-Hertz-Gymnasium Hamburg", "Helene-Lange-Gymnasium Hamburg", "Immanuel-Kant-Gymnasium Hamburg",
        "Lessing-Gymnasium Hamburg", "Max-Planck-Gymnasium Hamburg", "Oberalster-Gymnasium Hamburg",
        "Schule an der Alster Hamburg", "Stadtteilschule Bergedorf", "Stadtteilschule Harburg",
        "Stadtteilschule Jenfeld", "Stadtteilschule Lurup", "Stadtteilschule Wandsbek"
    ].sorted()

    private static let hessen: [String] = [
        "Albert-Schweitzer-Schule Wetzlar", "Bertolt-Brecht-Schule Wiesbaden", "Christian-Wirth-Schule Usingen",
        "Elisabethenschule Frankfurt", "Friedrich-Dessauer-Schule Frankfurt", "Goetheschule Wetzlar",
        "Gymnasium Bad Homburg", "Gymnasium Bad Nauheim", "Gymnasium Bad Vilbel", "Gymnasium Darmstadt",
        "Gymnasium Friedberg", "Gymnasium Gelnhausen", "Gymnasium Hanau", "Gymnasium Kassel",
        "Gymnasium Königstein", "Gymnasium Michelstadt", "Gymnasium Oberursel", "Gymnasium Rüsselsheim",
        "Gymnasium Weilburg", "Gymnasium Wetzlar", "Heinrich-von-Gagern-Gymnasium Frankfurt",
        "Humboldt-Schule Bad Homburg", "Karl-Rehbein-Schule Hanau", "Lessing-Gymnasium Frankfurt",
        "Liebig-Schule Frankfurt", "Max-Planck-Gymnasium Wiesbaden", "Musterschule Wiesbaden",
        "Philipp-Matthäus-Hahn-Schule Bingen", "Schiller-Schule Frankfurt", "Wolfgang-Ernst-Gymnasium Büdingen"
    ].sorted()

    private static let mecklenburgVorpommern: [String] = [
        "Alexander-von-Humboldt-Gymnasium Greifswald", "Bertolt-Brecht-Gymnasium Schwerin",
        "Gymnasium Franzburg", "Gymnasium Greifswald", "Gymnasium Güstrow", "Gymnasium Neubrandenburg",
        "Gymnasium Neustrelitz", "Gymnasium Parchim", "Gymnasium Ribnitz-Damgarten", "Gymnasium Rostock",
        "Gymnasium Schwerin", "Gymnasium Stralsund", "Gymnasium Waren", "Gymnasium Wismar",
        "Heinrich-Schliemann-Gymnasium Neubrandenburg", "Johannes-Gutenberg-Gymnasium Rostock",
        "Katharinen-Gymnasium Rostock", "Lessing-Gymnasium Schwerin", "Lise-Meitner-Gymnasium Rostock",
        "Martin-Andersen-Nexö-Gymnasium Dresden", "Oberstufenzentrum Rostock", "Schiller-Gymnasium Schwerin"
    ].sorted()

    private static let niedersachsen: [String] = [
        "Albrecht-Thaer-Gymnasium Hannover", "Bismarckschule Hannover", "Gymnasium Achim", "Gymnasium Alfeld",
        "Gymnasium Bad Pyrmont", "Gymnasium Celle", "Gymnasium Delmenhorst", "Gymnasium Gifhorn",
        "Gymnasium Goslar", "Gymnasium Hameln", "Gymnasium Hannover", "Gymnasium Hildesheim",
        "Gymnasium Lehrte", "Gymnasium Lüneburg", "Gymnasium Nienburg", "Gymnasium Osnabrück",
        "Gymnasium Papenburg", "Gymnasium Peine", "Gymnasium Salzgitter", "Gymnasium Stade",
        "Gymnasium Uelzen", "Gymnasium Verden", "Gymnasium Wolfenbüttel", "Gymnasium Wolfsburg",
        "Herder-Gymnasium Hannover", "Leibnizschule Hannover", "Max-Planck-Gymnasium Göttingen",
        "Ratsgymnasium Osnabrück", "Schiller-Gymnasium Hameln", "Wilhelm-Raabe-Schule Braunschweig"
    ].sorted()

    private static let nordrheinWestfalen: [String] = [
        "Albert-Einstein-Gymnasium Hamm", "Archigymnasium Münster", "Beethoven-Gymnasium Bonn",
        "Burggymnasium Essen", "Christian-Rohlfs-Gymnasium Hagen", "Dietrich-Bonhoeffer-Gymnasium Wuppertal",
        "Elisabeth-Gymnasium Bochum", "Friedrich-Ebert-Gymnasium Essen", "Goethe-Gymnasium Bochum",
        "Gymnasium am Oelberg Bonn", "Gymnasium Bergisch Gladbach", "Gymnasium Bielefeld",
        "Gymnasium Düsseldorf", "Gymnasium Essen", "Gymnasium Gelsenkirchen", "Gymnasium Köln",
        "Gymnasium Mönchengladbach", "Gymnasium Münster", "Gymnasium Paderborn", "Gymnasium Recklinghausen",
        "Gymnasium Siegen", "Gymnasium Wuppertal", "Heinrich-Heine-Gymnasium Düsseldorf",
        "Helmholtz-Gymnasium Köln", "Kaiserin-Augusta-Gymnasium Köln", "Lessing-Gymnasium Düsseldorf",
        "Liebfrauenschule Bonn", "Marienschule Münster", "Max-Planck-Gymnasium Dortmund",
        "Städtisches Gymnasium Bergisch Gladbach", "Theodor-Heuss-Gymnasium Heilbronn",
        "Gymnasium Aachen", "Gymnasium Ahlen", "Gymnasium Arnsberg", "Gymnasium Bad Salzuflen",
        "Gymnasium Bergheim", "Gymnasium Bocholt", "Gymnasium Bottrop", "Gymnasium Dinslaken",
        "Gymnasium Dormagen", "Gymnasium Düren", "Gymnasium Euskirchen", "Gymnasium Gladbeck",
        "Gymnasium Grevenbroich", "Gymnasium Gütersloh", "Gymnasium Hagen", "Gymnasium Hamm",
        "Gymnasium Herne", "Gymnasium Iserlohn", "Gymnasium Kleve", "Gymnasium Krefeld",
        "Gymnasium Leverkusen", "Gymnasium Lippstadt", "Gymnasium Marl", "Gymnasium Minden",
        "Gymnasium Moers", "Gymnasium Neuss", "Gymnasium Oberhausen", "Gymnasium Remscheid",
        "Gymnasium Rheine", "Gymnasium Solingen", "Gymnasium Troisdorf", "Gymnasium Unna",
        "Gymnasium Velbert", "Gymnasium Wesel", "Gymnasium Witten"
    ].sorted()

    private static let rheinlandPfalz: [String] = [
        "Albert-Schweitzer-Gymnasium Kaiserslautern", "Friedrich-Ebert-Gymnasium Ludwigshafen",
        "Gymnasium Bad Kreuznach", "Gymnasium Frankenthal", "Gymnasium Germersheim", "Gymnasium Kaiserslautern",
        "Gymnasium Koblenz", "Gymnasium Landau", "Gymnasium Ludwigshafen", "Gymnasium Mainz",
        "Gymnasium Neustadt", "Gymnasium Pirmasens", "Gymnasium Speyer", "Gymnasium Trier",
        "Gymnasium Worms", "Gymnasium Zweibrücken", "Humboldt-Gymnasium Trier", "Kurfürst-Ruprecht-Gymnasium Neustadt",
        "Lessing-Gymnasium Ludwigshafen", "Maria-Ward-Gymnasium Mainz", "Max-Planck-Gymnasium Trier",
        "Moseltal-Gymnasium Traben-Trarbach", "Rhein-Mosel-Gymnasium Koblenz", "Schiller-Gymnasium Kaiserslautern"
    ].sorted()

    private static let saarland: [String] = [
        "Albert-Einstein-Gymnasium Saarbrücken", "Gymnasium am Rotenbühl Saarbrücken",
        "Gymnasium Dudweiler", "Gymnasium Ensdorf", "Gymnasium Homburg", "Gymnasium Merzig",
        "Gymnasium Neunkirchen", "Gymnasium Ottweiler", "Gymnasium Saarbrücken", "Gymnasium Saarlouis",
        "Gymnasium Sankt Ingbert", "Gymnasium St. Wendel", "Gymnasium Sulzbach", "Gymnasium Völklingen",
        "Humboldt-Gymnasium Saarbrücken", "Johannes-Gymnasium Saarbrücken", "Ludwigsgymnasium Saarbrücken",
        "Maria-Ward-Gymnasium Saarbrücken", "Max-Planck-Gymnasium Saarbrücken", "Rastpfuhl-Gymnasium Saarbrücken"
    ].sorted()

    private static let sachsen: [String] = [
        "Alexander-von-Humboldt-Gymnasium Dresden", "Bertolt-Brecht-Gymnasium Dresden", "Gymnasium Bautzen",
        "Gymnasium Chemnitz", "Gymnasium Dresden", "Gymnasium Freiberg", "Gymnasium Görlitz",
        "Gymnasium Leipzig", "Gymnasium Meißen", "Gymnasium Plauen", "Gymnasium Radebeul",
        "Gymnasium Riesa", "Gymnasium Zwickau", "Heinrich-Schütz-Gymnasium Dresden",
        "Johann-Gottfried-Herder-Gymnasium Dresden", "Käthe-Kollwitz-Gymnasium Dresden",
        "Lessing-Gymnasium Dresden", "Lise-Meitner-Gymnasium Dresden", "Martin-Andersen-Nexö-Gymnasium Dresden",
        "Max-Planck-Gymnasium Dresden", "Moritzburg-Gymnasium Dresden", "Romain-Rolland-Gymnasium Dresden",
        "Schiller-Gymnasium Dresden", "Vitztum-Gymnasium Dresden", "Werner-Heisenberg-Gymnasium Dresden"
    ].sorted()

    private static let sachsenAnhalt: [String] = [
        "August-Bebel-Gymnasium Halle", "Domgymnasium Magdeburg", "Gymnasium Bernburg", "Gymnasium Dessau",
        "Gymnasium Halberstadt", "Gymnasium Halle", "Gymnasium Köthen", "Gymnasium Magdeburg",
        "Gymnasium Merseburg", "Gymnasium Naumburg", "Gymnasium Quedlinburg", "Gymnasium Stendal",
        "Gymnasium Wernigerode", "Gymnasium Wittenberg", "Gymnasium Zeitz", "Heinrich-Heine-Gymnasium Magdeburg",
        "Herder-Gymnasium Halle", "Johanneum Halle", "Lessing-Gymnasium Halle", "Lise-Meitner-Gymnasium Halle",
        "Martin-Luther-Gymnasium Eisleben", "Schiller-Gymnasium Halle", "Thomas-Müntzer-Gymnasium Halle"
    ].sorted()

    private static let schleswigHolstein: [String] = [
        "Albrecht-Thaer-Gymnasium Nortorf", "Gymnasium Bad Segeberg", "Gymnasium Eckernförde",
        "Gymnasium Flensburg", "Gymnasium Geesthacht", "Gymnasium Glücksstadt", "Gymnasium Henstedt-Ulzburg",
        "Gymnasium Kiel", "Gymnasium Lübeck", "Gymnasium Neumünster", "Gymnasium Norderstedt",
        "Gymnasium Plön", "Gymnasium Rendsburg", "Gymnasium Schenefeld", "Gymnasium Schwentinental",
        "Gymnasium Segeberg", "Gymnasium Stormarn", "Gymnasium Süderbrarup", "Gymnasium Tornesch",
        "Heinrich-Heine-Schule Heikendorf", "Humboldt-Schule Kiel", "Johanneum zu Lüneburg",
        "Lessing-Gymnasium Plön", "Max-Planck-Schule Kiel", "Schleswig-Gymnasium Schleswig"
    ].sorted()

    private static let thueringen: [String] = [
        "Albert-Schweitzer-Gymnasium Erfurt", "Angergymnasium Jena", "Gymnasium Arnstadt", "Gymnasium Erfurt",
        "Gymnasium Gera", "Gymnasium Gotha", "Gymnasium Ilmenau", "Gymnasium Jena", "Gymnasium Meiningen",
        "Gymnasium Nordhausen", "Gymnasium Rudolstadt", "Gymnasium Saalfeld", "Gymnasium Sömmerda",
        "Gymnasium Suhl", "Gymnasium Weimar", "Heinrich-Heine-Gymnasium Erfurt", "Herder-Gymnasium Weimar",
        "Johann-Wolfgang-von-Goethe-Gymnasium Erfurt", "Lessing-Gymnasium Erfurt", "Lise-Meitner-Gymnasium Jena",
        "Max-Planck-Gymnasium Erfurt", "Salzmannschule Schnepfenthal", "Schiller-Gymnasium Jena",
        "Staatliches Gymnasium \"Franziska Specht\" Erfurt", "Ursulinaschule Erfurt"
    ].sorted()
}
