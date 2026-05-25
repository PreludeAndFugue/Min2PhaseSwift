/// Formatting and search options for `Search`.
///
/// These options are the Swift-native equivalent of the legacy integer verbose
/// flags on `Search`.
public struct SearchOptions: OptionSet {
    /// The underlying bitmask value.
    public let rawValue: Int

    /// Creates an option set from a raw bitmask.
    ///
    /// - Parameter rawValue: The bitmask value.
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// Inserts `.  ` between phase 1 and phase 2 moves.
    public static let useSeparator = SearchOptions(rawValue: Search.USE_SEPARATOR)

    /// Returns the inverse solution as a scramble/state generator.
    public static let inverseSolution = SearchOptions(rawValue: Search.INVERSE_SOLUTION)

    /// Appends the solution length, for example `(21f)`.
    public static let appendLength = SearchOptions(rawValue: Search.APPEND_LENGTH)

    /// Requests an optimal solution search.
    public static let optimalSolution = SearchOptions(rawValue: Search.OPTIMAL_SOLUTION)
}
