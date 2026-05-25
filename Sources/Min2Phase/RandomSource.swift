import Foundation

public protocol Min2PhaseRandomSource: AnyObject {
    func nextInt(_ bound: Int) -> Int
}

public final class JavaRandom: Min2PhaseRandomSource {
    private var seed: Int64

    public convenience init() {
        self.init(seed: Int64(DateSeed.defaultSeed))
    }

    public init(seed: Int64) {
        self.seed = (seed ^ JavaRandom.multiplier) & JavaRandom.mask
    }

    public func setSeed(_ seed: Int64) {
        self.seed = (seed ^ JavaRandom.multiplier) & JavaRandom.mask
    }

    public func nextInt(_ bound: Int) -> Int {
        precondition(bound > 0, "bound must be positive")
        if (bound & -bound) == bound {
            return Int((Int64(bound) * Int64(next(31))) >> 31)
        }
        var bits: Int
        var value: Int
        repeat {
            bits = Int(next(31))
            value = bits % bound
        } while bits - value + (bound - 1) < 0
        return value
    }

    public func nextLong() -> Int64 {
        return (Int64(next(32)) << 32) + Int64(next(32))
    }

    private func next(_ bits: Int) -> Int32 {
        seed = (seed &* JavaRandom.multiplier &+ JavaRandom.addend) & JavaRandom.mask
        return Int32(truncatingIfNeeded: seed >> (48 - bits))
    }

    private static let multiplier: Int64 = 0x5DEECE66D
    private static let addend: Int64 = 0xB
    private static let mask: Int64 = (1 << 48) - 1
}

private enum DateSeed {
    static var defaultSeed: UInt64 {
        UInt64(Date().timeIntervalSince1970 * 1000)
    }
}
