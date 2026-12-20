import Foundation

struct ReferenceData: Decodable, Sendable {
    let sun: [SunCase]
    let meeus_example_25a: MeeusExample
    let altitude: [AltitudeCase]
    let hourAngle: [HourAngleCase]
    let daylight: [DaylightCase]
    let zones: [ZonesCase]
    let seasons: [SeasonsCase]
    let eotPoints: [EotPointsCase]
    let timezone: TimezoneSection
    let format: [ReferenceFormatCase]
}

struct SunCase: Decodable, Sendable {
    struct Expected: Decodable, Sendable {
        let lambdaDeg: Double
        let declRad: Double
        let declDeg: Double
        let eotMinutes: Double
    }
    let id: String
    let instantUTC: String
    let expected: Expected
}

struct MeeusExample: Decodable, Sendable {
    struct Published: Decodable, Sendable {
        let lambdaDeg: Double
        let declinationDeg: Double
    }
    let instantUTC: String
    let published: Published
    let tolerance_abs_deg: Double
}

struct AltitudeCase: Decodable, Sendable {
    struct Expected: Decodable, Sendable { let altitudeDeg: Double }
    let id: String
    let latDeg: Double
    let declRad: Double
    let trueMin: Double
    let expected: Expected
}

struct HourAngleCase: Decodable, Sendable {
    struct Expected: Decodable, Sendable { let hourAngleDeg: Double }
    let id: String
    let altDeg: Double
    let latDeg: Double
    let declRad: Double
    let expected: Expected
}

struct DaylightCase: Decodable, Sendable {
    struct Expected: Decodable, Sendable {
        let H0: Double?
        let Hgold: Double?
        let Hcivil: Double?
        let Hnaut: Double?
        let Hastro: Double?
        let sunriseTrueMin: Double?
        let sunsetTrueMin: Double?
        let dayLengthMin: Double?
    }
    let id: String
    let latDeg: Double
    let instantUTC: String
    let declRad: Double
    let expected: Expected
}

struct ZonesCase: Decodable, Sendable {
    struct Hour: Decodable, Sendable {
        let trueMin: Double
        let zone: String
    }
    let id: String
    let nightSetting: String
    let latDeg: Double
    let declRad: Double
    let hourly: [Hour]
}

struct SeasonsCase: Decodable, Sendable {
    let year: Int
    let instantsUTC: [String]
    let names: [String]
}

struct EotPointsCase: Decodable, Sendable {
    struct Point: Decodable, Sendable {
        let date: String
        let type: String
        let eotMinutes: Double
    }
    let year: Int
    let points: [Point]
}

struct TimezoneSection: Decodable, Sendable {
    struct Offset: Decodable, Sendable {
        let tz: String
        let instantUTC: String
        let expectedOffsetMin: Int
    }
    struct CivilToInstant: Decodable, Sendable {
        let tz: String
        let civil: String
        let expectedInstantUTC: String
    }
    let offsets: [Offset]
    let civilToInstant: [CivilToInstant]
}

struct ReferenceFormatCase: Decodable, Sendable {
    let fn: String
    let args: [Double]
    let expected: String
}

enum ReferenceFile {
    enum LoadError: Error { case resourceMissing }

    static func load() throws -> ReferenceData {
        let name = "heure-solaire-tests-reference"
        let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Resources")
            ?? Bundle.module.url(forResource: name, withExtension: "json")
        guard let url else { throw LoadError.resourceMissing }
        return try JSONDecoder().decode(ReferenceData.self, from: Data(contentsOf: url))
    }
}
