/// Modulo mathématique : le résultat est toujours dans [0, n) pour n > 0.
/// `%` n’existe pas pour Double, et `truncatingRemainder` garde le signe du dividende,
/// comme le `%` de JavaScript : la formule d’origine se porte donc telle quelle.
public func modulo(_ a: Double, _ n: Double) -> Double {
    (a.truncatingRemainder(dividingBy: n) + n).truncatingRemainder(dividingBy: n)
}
