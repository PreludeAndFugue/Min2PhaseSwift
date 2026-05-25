import Foundation

/// A source of bounded pseudo-random integers used by the cube random-state helpers.
public protocol Min2PhaseRandomSource: AnyObject {
    /// Returns a pseudo-random integer in `0..<bound`.
    ///
    /// - Parameter bound: The exclusive upper bound. Must be greater than zero.
    /// - Returns: A pseudo-random value less than `bound`.
    func nextInt(_ bound: Int) -> Int
}

/// A Swift implementation of Java's `java.util.Random` linear congruential generator.
///
/// Use this type when you need deterministic parity with the original Java
/// min2phase tests and benchmarks.
public final class JavaRandom: Min2PhaseRandomSource {
    private var seed: Int64

    /// Creates a random source seeded from the current time in milliseconds.
    public convenience init() {
        self.init(seed: Int64(DateSeed.defaultSeed))
    }

    /// Creates a random source with the same seeding behavior as `java.util.Random`.
    ///
    /// - Parameter seed: The external seed value.
    public init(seed: Int64) {
        self.seed = (seed ^ JavaRandom.multiplier) & JavaRandom.mask
    }

    /// Resets the generator to the same state Java would produce for `seed`.
    ///
    /// - Parameter seed: The external seed value.
    public func setSeed(_ seed: Int64) {
        self.seed = (seed ^ JavaRandom.multiplier) & JavaRandom.mask
    }

    /// Returns a pseudo-random integer in `0..<bound`.
    ///
    /// - Parameter bound: The exclusive upper bound. Must be greater than zero.
    /// - Returns: A pseudo-random value less than `bound`.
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

    /// Returns the next Java-compatible 64-bit pseudo-random value.
    ///
    /// - Returns: A value generated from two consecutive 32-bit Java random draws.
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
