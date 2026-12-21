//
//  WorkingPlaceFields.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import SwiftUI
import SolarCore

/// Les champs de la zone de saisie : nom, latitude, longitude, fuseau.
struct WorkingPlaceFields: View {
    @Binding var draft: PlaceDraft

    private static let zoneIDs = TimeZone.knownTimeZoneIdentifiers.sorted()

    private var zoneChoices: [String] {
        Self.zoneIDs.contains(draft.timeZoneID) || draft.timeZoneID.isEmpty
            ? Self.zoneIDs : [draft.timeZoneID] + Self.zoneIDs
    }

    private var latitudeIsBlank: Bool {
        draft.latitudeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var latitudeIsInvalid: Bool {
        !latitudeIsBlank && CoordinateParser.parse(draft.latitudeText, axis: .latitude) == nil
    }

    private var longitudeIsInvalid: Bool {
        CoordinateParser.parse(draft.longitudeText, axis: .longitude) == nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingsSectionTitle("Location entry")
            SettingsField("Name (optional)") {
                TextField("Bern", text: $draft.name)
                    .fieldStyle()
            }
            SettingsField("Latitude (optional)") {
                TextField("46.9 or 46°54′ N", text: $draft.latitudeText)
                    .fieldStyle()
                    .numericKeyboard()
            }
            if latitudeIsInvalid {
                SettingsErrorText("Invalid latitude (−90° to 90°).")
            }
            SettingsField("Longitude") {
                TextField("7.43 or 7°26′ E", text: $draft.longitudeText)
                    .fieldStyle()
                    .numericKeyboard()
            }
            if longitudeIsInvalid {
                SettingsErrorText("Invalid longitude (−180° to 180°).")
            }
            if let record = draft.record {
                Text(record.coordinatesText)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Palette.textDim)
            }
            SettingsField("Time zone") {
                HStack {
                    Picker("Time zone", selection: $draft.timeZoneID) {
                        ForEach(zoneChoices, id: \.self) { Text($0).tag($0) }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    Spacer(minLength: 0)
                }
            }
            Button("Use device time zone") {
                draft.timeZoneID = TimeZone.current.identifier
            }
            .buttonStyle(.borderless)
            .font(.footnote)
            .foregroundStyle(Palette.gold)
        }
    }
}

#Preview {
    @Previewable @State var draft = PlaceDraft()
    WorkingPlaceFields(draft: $draft)
        .padding(16)
        .frame(width: 300)
        .foregroundStyle(Palette.ivory)
        .background(Palette.pageBackground)
}
