//
//  DialSnapshot.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 25.12.2026.
//


import SwiftUI
import Testing
import ImageIO
import UniformTypeIdentifiers
import SolarCore
@testable import HorlogeSolaire

/// Rendu d’un `DialView` à un instant fixe, et comparaison tolérante avec une référence.
/// La fonction `render` ne dépend que d’un cadran, d’une mise en page et d’un instant :
/// elle pourra servir à des designs lus depuis du JSON (rendu identique après réécriture).
@MainActor
enum DialSnapshot {

    /// Scène figée, commune à tous les instantanés.
    enum Fixture {
        static let timeZone = TimeZone(identifier: "Europe/Zurich")!
        static let longitudeDeg = 6.6323
        static let latitudeDeg = 46.5197
        /// 21 juin 2026, 10:09:36 (heure légale de Zurich)
        static let instant: Date = {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let parts = DateComponents(year: 2026, month: 6, day: 21, hour: 10, minute: 9, second: 36)
            return calendar.date(from: parts)!
        }()
    }

    struct Tolerance {
        /// Écart maximal par canal (sur 255) pour qu’un pixel compte comme identique.
        var channel = 6
        /// Part maximale de pixels différents.
        var badPixelRatio = 0.002
    }

    #if os(macOS)
    static let platform = "mac"
    #else
    static let platform = "ios"
    #endif

    // MARK: Rendu

    static func render(timeType: TimeType,
                       layout: DialLayout = DialLayout(),
                       instant: Date = Fixture.instant,
                       ringConfig: SkyRingConfig = SkyRingConfig(visibility: .always),
                       colorScheme: ColorScheme = .light,
                       designID: String = ClockSlot.defaultDesignID,
                       handStyle: HandStyle = .dauphine,
                       dayNight: DayNightStyle = .symbol,
                       side: CGFloat = 240,
                       scale: CGFloat = 2) -> CGImage? {
        let input = ClockInput(instant: instant, longitudeDeg: Fixture.longitudeDeg,
                               latitudeDeg: Fixture.latitudeDeg, timeZone: Fixture.timeZone,
                               timeType: timeType, layout: layout)
        let state = ClockCalculator.state(for: input)
        let ring = SkyRingCalculator.frame(for: state, input: input, config: ringConfig,
                                           isExploring: false).fadedRing
        let view = DialView(state: state, ring: ring, dayNight: dayNight,
                            handStyle: handStyle,
                            dayOfMonth: ClockCalculator.dayOfMonth(for: state, input: input),
                            designID: designID)
            .frame(width: side, height: side)
            .background(colorScheme == .dark ? Color.black : Color.white)
            .environment(\.colorScheme, colorScheme)
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        return renderer.cgImage
    }

    // MARK: Comparaison

    static func assertMatches(_ image: CGImage, named name: String,
                              tolerance: Tolerance = Tolerance(),
                              sourceLocation: SourceLocation = #_sourceLocation) {
        let file = "\(name)-\(platform)"
        guard let reference = loadReference(named: file) else {
            let url = save(image, as: file)
            Issue.record("Missing reference ‘\(file).png’. Candidate saved to \(url.path). Check it by eye, then copy it into HorlogeSolaireTests/Snapshots.",
                         sourceLocation: sourceLocation)
            return
        }
        guard reference.width == image.width, reference.height == image.height,
              let a = rgba(reference), let b = rgba(image) else {
            let url = save(image, as: file)
            Issue.record("‘\(file)’: size differs from the reference (\(reference.width)×\(reference.height) vs \(image.width)×\(image.height)). Image saved to \(url.path).",
                         sourceLocation: sourceLocation)
            return
        }
        var bad = 0
        for pixel in 0..<(a.count / 4) {
            let i = pixel * 4
            let worst = (0..<4).map { abs(Int(a[i + $0]) - Int(b[i + $0])) }.max() ?? 0
            if worst > tolerance.channel { bad += 1 }
        }
        let ratio = Double(bad) / Double(a.count / 4)
        if ratio > tolerance.badPixelRatio {
            let url = save(image, as: file)
            Issue.record("‘\(file)’: \(bad) pixels differ (\(String(format: "%.3f", ratio * 100)) %, limit \(tolerance.badPixelRatio * 100) %). New image saved to \(url.path).",
                         sourceLocation: sourceLocation)
        }
    }

    // MARK: Utilitaires

    private final class BundleToken {}

    private static func loadReference(named name: String) -> CGImage? {
        guard let url = Bundle(for: BundleToken.self).url(forResource: name, withExtension: "png"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    private static func rgba(_ image: CGImage) -> [UInt8]? {
        let width = image.width, height = image.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height,
                                          bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drawn ? data : nil
    }

    @discardableResult
    private static func save(_ image: CGImage, as name: String) -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("HorlogeSolaireSnapshots")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("\(name).png")
        if let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) {
            CGImageDestinationAddImage(destination, image, nil)
            CGImageDestinationFinalize(destination)
        }
        return url
    }
}
