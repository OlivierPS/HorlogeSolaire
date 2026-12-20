/// Équivalent de `String(n).padStart(2, "0")`.
public func pad(_ n: Int) -> String {
    let s = String(n)
    return String(repeating: "0", count: max(0, 2 - s.count)) + s
}
