//
//  DialSettings.swift
//  SolarCore
//
//  Created by Olivier Spinnler on 13.12.2026.
//


public enum DialStyle: String, Sendable, CaseIterable {
    case solar
    case latinTwoHands
    case latinIndex
}

public enum SolarMode: String, Sendable, CaseIterable {
    case trueTime
    case meanTime
}

public enum LatinNoon: String, Sendable, CaseIterable {
    case bottom
    case top
}
