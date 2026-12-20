/// τ de 0 à 24 → "00.00" … "23.99".
/// Le +1e-6 compense les erreurs binaires (ex. 6.005 × 100) ; `min(2399, …)` évite "24.00".
public func fmtTau(_ tau: Double) -> String {
    let c = min(2399, Int((modulo(tau, 24) * 100 + 1e-6).rounded(.down)))
    return pad(c / 100) + "." + pad(c % 100)
}
