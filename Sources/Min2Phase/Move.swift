/// A single outer-layer Rubik's Cube move in min2phase move order.
///
/// The raw values match the Java min2phase encoding used by the legacy
/// `[Int]` APIs.
public enum Move: Int, CaseIterable, CustomStringConvertible {
    /// `U`
    case u = 0
    /// `U2`
    case u2 = 1
    /// `U'`
    case uPrime = 2
    /// `R`
    case r = 3
    /// `R2`
    case r2 = 4
    /// `R'`
    case rPrime = 5
    /// `F`
    case f = 6
    /// `F2`
    case f2 = 7
    /// `F'`
    case fPrime = 8
    /// `D`
    case d = 9
    /// `D2`
    case d2 = 10
    /// `D'`
    case dPrime = 11
    /// `L`
    case l = 12
    /// `L2`
    case l2 = 13
    /// `L'`
    case lPrime = 14
    /// `B`
    case b = 15
    /// `B2`
    case b2 = 16
    /// `B'`
    case bPrime = 17

    /// The standard cube notation for this move.
    public var notation: String {
        Util.move2str[rawValue].trimmingCharacters(in: .whitespaces)
    }

    /// The inverse move.
    public var inverse: Move {
        let axis = rawValue / 3 * 3
        switch rawValue % 3 {
        case 0:
            return Move(rawValue: axis + 2)!
        case 1:
            return self
        default:
            return Move(rawValue: axis)!
        }
    }

    /// The standard cube notation for this move.
    public var description: String {
        notation
    }
}
