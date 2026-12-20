//
//  LocationFetcher.swift
//  HorlogeSolaire
//
//  Created by Olivier Spinnler on 16.12.2026.
//


import CoreLocation

/// Position actuelle, à la demande (une seule mesure).
enum LocationFetcher {
    enum Failure: Error { case denied, unavailable, timedOut }

    /// Le délai laisse le temps de répondre à la demande d'autorisation système.
    static func current(timeout: Duration = .seconds(45)) async throws -> CLLocation {
        try await withThrowingTaskGroup(of: CLLocation.self) { group in
            group.addTask { try await firstLocation() }
            group.addTask {
                try await Task.sleep(for: timeout)
                throw Failure.timedOut
            }
            defer { group.cancelAll() }
            guard let location = try await group.next() else { throw Failure.unavailable }
            return location
        }
    }

    private static func firstLocation() async throws -> CLLocation {
        for try await update in CLLocationUpdate.liveUpdates() {
            if update.authorizationDenied || update.authorizationDeniedGlobally
                || update.authorizationRestricted {
                throw Failure.denied
            }
            if let location = update.location { return location }
        }
        throw Failure.unavailable
    }
}
