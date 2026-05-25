import Foundation

/// Utility functions for generating, converting, verifying, and caching cube states.
public enum Tools {
    /// Errors thrown while loading serialized min2phase table data.
    public enum CacheError: Error {
        /// The supplied table data ended before all expected values were read.
        case truncatedData
    }

    private static var gen: Min2PhaseRandomSource = JavaRandom()

    /// Loads precomputed move and pruning tables from Java-compatible cache data.
    ///
    /// The binary layout matches the original Java `Tools.initFrom(DataInput)`
    /// table order and big-endian primitive encoding.
    ///
    /// - Parameter data: Serialized table data previously produced by
    ///   `saveToData()` or a compatible Java cache.
    /// - Throws: `Tools.CacheError.truncatedData` when `data` is incomplete.
    public static func initFrom(_ data: Data) throws {
        if Search.inited && CoordCube.initLevel == 2 {
            return
        }
        _ = CubieCube.bootstrap
        var reader = TableReader(data)

        try reader.readIntArray(&CubieCube.FlipS2R, width: 2)
        try reader.readIntArray(&CubieCube.TwistS2R, width: 2)
        try reader.readIntArray(&CubieCube.EPermS2R, width: 2)
        try reader.readIntArray(&CubieCube.FlipR2S, width: 2)
        try reader.readIntArray(&CubieCube.TwistR2S, width: 2)
        try reader.readIntArray(&CubieCube.EPermR2S, width: 2)
        try reader.readIntArray(&CubieCube.Perm2CombP, width: 1)
        try reader.readIntArray(&CubieCube.MPermInv, width: 1)
        try reader.readIntArray(&CubieCube.PermInvEdgeSym, width: 2)

        try reader.readIntMatrix(&CoordCube.UDSliceMove, width: 2)
        try reader.readIntMatrix(&CoordCube.TwistMove, width: 2)
        try reader.readIntMatrix(&CoordCube.FlipMove, width: 2)
        try reader.readIntMatrix(&CoordCube.UDSliceConj, width: 2)
        try reader.readIntArray(&CoordCube.UDSliceTwistPrun, width: 4)
        try reader.readIntArray(&CoordCube.UDSliceFlipPrun, width: 4)
        try reader.readIntMatrix(&CoordCube.CPermMove, width: 2)
        try reader.readIntMatrix(&CoordCube.EPermMove, width: 2)
        try reader.readIntMatrix(&CoordCube.MPermMove, width: 2)
        try reader.readIntMatrix(&CoordCube.MPermConj, width: 2)
        try reader.readIntMatrix(&CoordCube.CCombPConj, width: 2)
        try reader.readIntArray(&CoordCube.MCPermPrun, width: 4)
        try reader.readIntArray(&CoordCube.EPermCCombPPrun, width: 4)

        if Search.USE_TWIST_FLIP_PRUN {
            try reader.readIntArray(&CubieCube.FlipS2RF, width: 2)
            try reader.readIntArray(&CoordCube.TwistFlipPrun, width: 4)
        }
        Search.inited = true
        CoordCube.initLevel = 2
    }

    /// Serializes the full move and pruning tables to Java-compatible cache data.
    ///
    /// This method fully initializes the solver tables before writing them.
    ///
    /// - Returns: A binary cache payload that can be passed to `initFrom`.
    public static func saveToData() -> Data {
        Search.initialize()
        while CoordCube.initLevel != 2 {
            CoordCube.initTables(true)
        }

        var writer = TableWriter()
        writer.write(CubieCube.FlipS2R, width: 2)
        writer.write(CubieCube.TwistS2R, width: 2)
        writer.write(CubieCube.EPermS2R, width: 2)
        writer.write(CubieCube.FlipR2S, width: 2)
        writer.write(CubieCube.TwistR2S, width: 2)
        writer.write(CubieCube.EPermR2S, width: 2)
        writer.write(CubieCube.Perm2CombP, width: 1)
        writer.write(CubieCube.MPermInv, width: 1)
        writer.write(CubieCube.PermInvEdgeSym, width: 2)

        writer.write(CoordCube.UDSliceMove, width: 2)
        writer.write(CoordCube.TwistMove, width: 2)
        writer.write(CoordCube.FlipMove, width: 2)
        writer.write(CoordCube.UDSliceConj, width: 2)
        writer.write(CoordCube.UDSliceTwistPrun, width: 4)
        writer.write(CoordCube.UDSliceFlipPrun, width: 4)
        writer.write(CoordCube.CPermMove, width: 2)
        writer.write(CoordCube.EPermMove, width: 2)
        writer.write(CoordCube.MPermMove, width: 2)
        writer.write(CoordCube.MPermConj, width: 2)
        writer.write(CoordCube.CCombPConj, width: 2)
        writer.write(CoordCube.MCPermPrun, width: 4)
        writer.write(CoordCube.EPermCCombPPrun, width: 4)

        if Search.USE_TWIST_FLIP_PRUN {
            writer.write(CubieCube.FlipS2RF, width: 2)
            writer.write(CoordCube.TwistFlipPrun, width: 4)
        }
        return writer.data
    }

    /// Sets the process-wide random source used by parameterless random helpers.
    ///
    /// - Parameter source: The random source to use for future calls such as
    ///   `randomCube()`.
    public static func setRandomSource(_ source: Min2PhaseRandomSource) {
        gen = source
    }

    /// Generates a uniformly random solvable cube state.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomCube() -> String {
        randomState(nil, nil, nil, nil, gen)
    }

    /// Generates a uniformly random solvable cube state using a supplied source.
    ///
    /// - Parameter gen: The random source used for this generation only.
    /// - Returns: A 54-character facelet string.
    public static func randomCube(_ gen: Min2PhaseRandomSource) -> String {
        randomState(nil, nil, nil, nil, gen)
    }

    /// Generates a uniformly random solvable cube state using a supplied source.
    ///
    /// - Parameter randomSource: The random source used for this generation only.
    /// - Returns: A 54-character facelet string.
    public static func randomCube(using randomSource: Min2PhaseRandomSource) -> String {
        randomCube(randomSource)
    }

    /// Finds a move array that generates the supplied cube state.
    ///
    /// This is useful for unbiased states returned by `randomCube()`. Because
    /// `randomCube()` samples the cube space directly, there is no original
    /// scramble to recover. This method solves the cube, parses that solution,
    /// and returns the inverse move array, which is a valid generator for the
    /// same state.
    ///
    /// - Parameters:
    ///   - facelets: The cube state as a 54-character facelet string.
    ///   - maxDepth: Maximum allowed solver depth.
    ///   - probeMax: Maximum number of phase-2 probes before giving up.
    ///   - probeMin: Minimum number of phase-2 probes to spend before accepting
    ///     a solution; values above `probeMax` are clamped by `Search`.
    ///   - verbose: Solver verbose flags. `INVERSE_SOLUTION` and
    ///     `APPEND_LENGTH` are ignored because this method needs a parseable
    ///     forward solution before inversion.
    /// - Returns: A move array that produces `facelets`, or `nil` if the solver
    ///   returns an error.
    public static func moveArray(
        fromCube facelets: String,
        maxDepth: Int = 21,
        probeMax: Int64 = 100_000,
        probeMin: Int64 = 0,
        verbose: Int = 0
    ) -> [Int]? {
        let parseableVerbose = verbose & ~Search.INVERSE_SOLUTION & ~Search.APPEND_LENGTH
        let solution = Search().solution(facelets, maxDepth, probeMax, probeMin, parseableVerbose)
        if solution.hasPrefix("Error") {
            return nil
        }
        return inverseMoveArray(moveArray(from: solution))
    }

    /// Finds typed moves that generate the supplied cube state.
    ///
    /// This is the Swift-native equivalent of `moveArray(fromCube:maxDepth:
    /// probeMax:probeMin:verbose:)`.
    ///
    /// - Parameters:
    ///   - facelets: The cube state as a 54-character facelet string.
    ///   - maxDepth: Maximum allowed solver depth.
    ///   - probeMax: Maximum number of phase-2 probes before giving up.
    ///   - probeMin: Minimum number of phase-2 probes to spend before accepting
    ///     a solution; values above `probeMax` are clamped by `Search`.
    ///   - options: Solver options. `.inverseSolution` and `.appendLength` are
    ///     ignored because this method needs a parseable forward solution before
    ///     inversion.
    /// - Returns: Moves that produce `facelets`, or `nil` if the solver returns
    ///   an error.
    public static func moves(
        fromCube facelets: String,
        maxDepth: Int = 21,
        probeMax: Int64 = 100_000,
        probeMin: Int64 = 0,
        options: SearchOptions = []
    ) -> [Move]? {
        var parseableOptions = options
        parseableOptions.remove(.inverseSolution)
        parseableOptions.remove(.appendLength)
        let solution = Search().solution(
            facelets,
            maxDepth: maxDepth,
            probeMax: probeMax,
            probeMin: probeMin,
            options: parseableOptions
        )
        if solution.hasPrefix("Error") {
            return nil
        }
        return inverseMoves(moves(from: solution))
    }

    /// Parses a move string into the internal min2phase move-array encoding.
    ///
    /// Recognized moves are `U`, `R`, `F`, `D`, `L`, and `B` with optional `2`
    /// or `'` suffixes. Separators such as spaces and `.` are ignored.
    ///
    /// - Parameter moves: A standard outer-move string.
    /// - Returns: Move indices in the order accepted by `fromScramble(_:)`.
    public static func moveArray(from moves: String) -> [Int] {
        parseMoveArray(moves)
    }

    /// Parses a move string into typed moves.
    ///
    /// Recognized moves are `U`, `R`, `F`, `D`, `L`, and `B` with optional `2`
    /// or `'` suffixes. Separators such as spaces and `.` are ignored.
    ///
    /// - Parameter moves: A standard outer-move string.
    /// - Returns: Typed moves in the order accepted by `fromScramble(_:)`.
    public static func moves(from moves: String) -> [Move] {
        moveArray(from: moves).compactMap(Move.init(rawValue:))
    }

    /// Returns the inverse of a move array.
    ///
    /// Applying the returned array after `moves` returns the cube to its prior
    /// state. Move values must be in `0..<18`.
    ///
    /// - Parameter moves: Move indices in the order accepted by
    ///   `fromScramble(_:)`.
    /// - Returns: The inverse move array.
    public static func inverseMoveArray(_ moves: [Int]) -> [Int] {
        moves.reversed().map { move in
            precondition((0..<18).contains(move), "move must be in 0..<18")
            let axis = move / 3 * 3
            switch move % 3 {
            case 0:
                return axis + 2
            case 1:
                return axis + 1
            default:
                return axis
            }
        }
    }

    /// Returns the inverse of typed moves.
    ///
    /// Applying the returned moves after `moves` returns the cube to its prior
    /// state.
    ///
    /// - Parameter moves: The moves to invert.
    /// - Returns: The inverse moves.
    public static func inverseMoves(_ moves: [Move]) -> [Move] {
        moves.reversed().map(\.inverse)
    }

    private static func resolveOri(_ arr: inout [Int], _ base: Int, _ gen: Min2PhaseRandomSource) -> Int {
        var sum = 0
        var idx = 0
        var lastUnknown = -1
        for i in 0..<arr.count {
            if arr[i] == -1 {
                arr[i] = gen.nextInt(base)
                lastUnknown = i
            }
            sum += arr[i]
        }
        if sum % base != 0 && lastUnknown != -1 {
            arr[lastUnknown] = (30 + arr[lastUnknown] - sum) % base
        }
        if arr.count > 1 {
            for i in 0..<(arr.count - 1) {
                idx *= base
                idx += arr[i]
            }
        }
        return idx
    }

    private static func countUnknown(_ arr: [Int]?) -> Int {
        guard let arr else {
            return 0
        }
        if arr.isEmpty {
            return 0
        }
        return arr.reduce(0) { $0 + ($1 == -1 ? 1 : 0) }
    }

    private static func resolvePerm(_ arr: inout [Int], _ cntU0: Int, _ parity: Int, _ gen: Min2PhaseRandomSource) -> Int {
        if arr.isEmpty {
            return 0
        }
        var cntU = cntU0
        var val = Array(0..<12)
        for i in 0..<arr.count where arr[i] != -1 {
            val[arr[i]] = -1
        }
        var idx = 0
        for i in 0..<arr.count where val[i] != -1 {
            let j = gen.nextInt(idx + 1)
            let temp = val[i]
            val[idx] = val[j]
            val[j] = temp
            idx += 1
        }
        var last = -1
        idx = 0
        while idx < arr.count && cntU > 0 {
            if arr[idx] == -1 {
                if cntU == 2 {
                    last = idx
                }
                cntU -= 1
                arr[idx] = val[cntU]
            }
            idx += 1
        }
        let p = Util.getNParity(getNPerm(arr, arr.count), arr.count)
        if p == 1 - parity && last != -1 {
            let temp = arr[idx - 1]
            arr[idx - 1] = arr[last]
            arr[last] = temp
        }
        return p
    }

    static func getNPerm(_ arr: [Int], _ n: Int) -> Int {
        var idx = 0
        for i in 0..<n {
            idx *= (n - i)
            if i + 1 < n {
                for j in (i + 1)..<n where arr[j] < arr[i] {
                    idx += 1
                }
            }
        }
        return idx
    }

    private static func randomState(_ cpInput: [Int]?, _ coInput: [Int]?, _ epInput: [Int]?, _ eoInput: [Int]?, _ gen: Min2PhaseRandomSource) -> String {
        var cp = cpInput
        var co = coInput
        var ep = epInput
        var eo = eoInput
        let cntUE = ep == nil ? 12 : countUnknown(ep)
        let cntUC = cp == nil ? 8 : countUnknown(cp)
        var parity: Int
        let cpVal: Int
        let epVal: Int
        if cntUE < 2 {
            if ep?.isEmpty == true {
                epVal = 0
                parity = 0
            } else {
                var epArr = ep!
                parity = resolvePerm(&epArr, cntUE, -1, gen)
                epVal = getNPerm(epArr, 12)
                ep = epArr
            }
            if cp?.isEmpty == true {
                cpVal = 0
            } else if cp == nil {
                var value: Int
                repeat {
                    value = gen.nextInt(40320)
                } while Util.getNParity(value, 8) != parity
                cpVal = value
            } else {
                var cpArr = cp!
                _ = resolvePerm(&cpArr, cntUC, parity, gen)
                cpVal = getNPerm(cpArr, 8)
                cp = cpArr
            }
        } else {
            if cp?.isEmpty == true {
                cpVal = 0
                parity = 0
            } else if cp == nil {
                cpVal = gen.nextInt(40320)
                parity = Util.getNParity(cpVal, 8)
            } else {
                var cpArr = cp!
                parity = resolvePerm(&cpArr, cntUC, -1, gen)
                cpVal = getNPerm(cpArr, 8)
                cp = cpArr
            }
            if ep == nil {
                var value: Int
                repeat {
                    value = gen.nextInt(479001600)
                } while Util.getNParity(value, 12) != parity
                epVal = value
            } else {
                var epArr = ep!
                _ = resolvePerm(&epArr, cntUE, parity, gen)
                epVal = getNPerm(epArr, 12)
                ep = epArr
            }
        }

        let coVal: Int
        if co == nil {
            coVal = gen.nextInt(2187)
        } else if co!.isEmpty {
            coVal = 0
        } else {
            var arr = co!
            coVal = resolveOri(&arr, 3, gen)
            co = arr
        }

        let eoVal: Int
        if eo == nil {
            eoVal = gen.nextInt(2048)
        } else if eo!.isEmpty {
            eoVal = 0
        } else {
            var arr = eo!
            eoVal = resolveOri(&arr, 2, gen)
            eo = arr
        }

        _ = cp
        _ = co
        _ = ep
        _ = eo
        return Util.toFaceCube(CubieCube(cpVal, coVal, epVal, eoVal))
    }

    private static func parseMoveArray(_ s: String) -> [Int] {
        var moves = [Int]()
        var pendingAxis: Int?

        func appendPending() {
            if let axis = pendingAxis {
                moves.append(axis)
                pendingAxis = nil
            }
        }

        for ch in s {
            switch ch {
            case "U":
                appendPending()
                pendingAxis = 0
            case "R":
                appendPending()
                pendingAxis = 3
            case "F":
                appendPending()
                pendingAxis = 6
            case "D":
                appendPending()
                pendingAxis = 9
            case "L":
                appendPending()
                pendingAxis = 12
            case "B":
                appendPending()
                pendingAxis = 15
            case "2":
                if let axis = pendingAxis {
                    moves.append(axis + 1)
                    pendingAxis = nil
                }
            case "'":
                if let axis = pendingAxis {
                    moves.append(axis + 2)
                    pendingAxis = nil
                }
            case " ", "\t", "\n", "\r", ".":
                appendPending()
            default:
                appendPending()
            }
        }
        appendPending()
        return moves
    }

    /// Generates a random cube with the last-layer pieces constrained to the last layer.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomLastLayer() -> String {
        randomState(
            [-1, -1, -1, -1, 4, 5, 6, 7],
            [-1, -1, -1, -1, 0, 0, 0, 0],
            [-1, -1, -1, -1, 4, 5, 6, 7, 8, 9, 10, 11],
            [-1, -1, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0],
            gen
        )
    }

    /// Generates a random cube with the last F2L slot and last layer unsolved.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomLastSlot() -> String {
        randomState(
            [-1, -1, -1, -1, -1, 5, 6, 7],
            [-1, -1, -1, -1, -1, 0, 0, 0],
            [-1, -1, -1, -1, 4, 5, 6, 7, -1, 9, 10, 11],
            [-1, -1, -1, -1, 0, 0, 0, 0, -1, 0, 0, 0],
            gen
        )
    }

    /// Generates a random ZB last-layer cube state with all edges oriented.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomZBLastLayer() -> String {
        randomState(
            [-1, -1, -1, -1, 4, 5, 6, 7],
            [-1, -1, -1, -1, 0, 0, 0, 0],
            [-1, -1, -1, -1, 4, 5, 6, 7, 8, 9, 10, 11],
            [],
            gen
        )
    }

    /// Generates a random last-layer corner-only cube state.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomCornerOfLastLayer() -> String {
        randomState(
            [-1, -1, -1, -1, 4, 5, 6, 7],
            [-1, -1, -1, -1, 0, 0, 0, 0],
            [],
            [],
            gen
        )
    }

    /// Generates a random last-layer edge-only cube state.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomEdgeOfLastLayer() -> String {
        randomState(
            [],
            [],
            [-1, -1, -1, -1, 4, 5, 6, 7, 8, 9, 10, 11],
            [-1, -1, -1, -1, 0, 0, 0, 0, 0, 0, 0, 0],
            gen
        )
    }

    /// Generates a random cube with the cross edges solved.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomCrossSolved() -> String {
        randomState(
            nil,
            nil,
            [-1, -1, -1, -1, 4, 5, 6, 7, -1, -1, -1, -1],
            [-1, -1, -1, -1, 0, 0, 0, 0, -1, -1, -1, -1],
            gen
        )
    }

    /// Generates a random cube with all edge pieces solved.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomEdgeSolved() -> String {
        randomState(nil, nil, [], [], gen)
    }

    /// Generates a random cube with all corner pieces solved.
    ///
    /// - Returns: A 54-character facelet string.
    public static func randomCornerSolved() -> String {
        randomState([], [], nil, nil, gen)
    }

    /// Returns the SuperFlip cube state.
    ///
    /// - Returns: A 54-character facelet string for the SuperFlip position.
    public static func superFlip() -> String {
        Util.toFaceCube(CubieCube(0, 0, 0, 2047))
    }

    /// Converts a move array into the resulting cube facelet string.
    ///
    /// Move values use the internal min2phase order: `U`, `U2`, `U'`, `R`,
    /// `R2`, `R'`, `F`, `F2`, `F'`, `D`, `D2`, `D'`, `L`, `L2`, `L'`, `B`,
    /// `B2`, `B'`.
    ///
    /// - Parameter scramble: The move indices to apply to the solved cube.
    /// - Returns: A 54-character facelet string.
    public static func fromScramble(_ scramble: [Int]) -> String {
        _ = CubieCube.bootstrap
        var c1 = CubieCube()
        var c2 = CubieCube()
        for move in scramble {
            CubieCube.CornMult(c1, CubieCube.moveCube[move], c2)
            CubieCube.EdgeMult(c1, CubieCube.moveCube[move], c2)
            swap(&c1, &c2)
        }
        return Util.toFaceCube(c1)
    }

    /// Converts typed moves into the resulting cube facelet string.
    ///
    /// - Parameter scramble: The moves to apply to the solved cube.
    /// - Returns: A 54-character facelet string.
    public static func fromScramble(_ scramble: [Move]) -> String {
        fromScramble(scramble.map(\.rawValue))
    }

    /// Converts a standard outer-move scramble string into a cube facelet string.
    ///
    /// Recognized moves are `U`, `R`, `F`, `D`, `L`, and `B` with optional `2`
    /// or `'` suffixes. Other characters are ignored.
    ///
    /// - Parameter s: The scramble string to apply to the solved cube.
    /// - Returns: A 54-character facelet string.
    public static func fromScramble(_ s: String) -> String {
        fromScramble(parseMoveArray(s))
    }

    /// Verifies whether a facelet string describes a solvable cube.
    ///
    /// - Parameter facelets: The cube state as 54 facelets.
    /// - Returns: `0` for a solvable cube, or a negative error code matching the
    ///   min2phase verifier: `-1` invalid facelet counts, `-2` missing edges,
    ///   `-3` edge flip error, `-4` missing corners, `-5` corner twist error,
    ///   `-6` permutation parity error.
    public static func verify(_ facelets: String) -> Int {
        Search().verify(facelets)
    }
}

private struct TableReader {
    private let bytes: [UInt8]
    private var offset = 0

    init(_ data: Data) {
        self.bytes = Array(data)
    }

    mutating func readIntArray(_ array: inout [Int], width: Int) throws {
        for i in array.indices {
            array[i] = try readInt(width: width)
        }
    }

    mutating func readIntMatrix(_ matrix: inout [[Int]], width: Int) throws {
        for i in matrix.indices {
            try readIntArray(&matrix[i], width: width)
        }
    }

    private mutating func readInt(width: Int) throws -> Int {
        guard offset + width <= bytes.count else {
            throw Tools.CacheError.truncatedData
        }
        defer { offset += width }
        switch width {
        case 1:
            return Int(bytes[offset])
        case 2:
            return Int(UInt16(bytes[offset]) << 8 | UInt16(bytes[offset + 1]))
        case 4:
            let value = UInt32(bytes[offset]) << 24 |
                UInt32(bytes[offset + 1]) << 16 |
                UInt32(bytes[offset + 2]) << 8 |
                UInt32(bytes[offset + 3])
            return Int(Int32(bitPattern: value))
        default:
            preconditionFailure("unsupported width")
        }
    }
}

private struct TableWriter {
    private(set) var data = Data()

    mutating func write(_ array: [Int], width: Int) {
        for value in array {
            write(value, width: width)
        }
    }

    mutating func write(_ matrix: [[Int]], width: Int) {
        for array in matrix {
            write(array, width: width)
        }
    }

    private mutating func write(_ value: Int, width: Int) {
        switch width {
        case 1:
            data.append(UInt8(truncatingIfNeeded: value))
        case 2:
            let value = UInt16(truncatingIfNeeded: value)
            data.append(UInt8((value >> 8) & 0xff))
            data.append(UInt8(value & 0xff))
        case 4:
            let value = UInt32(bitPattern: Int32(truncatingIfNeeded: value))
            data.append(UInt8((value >> 24) & 0xff))
            data.append(UInt8((value >> 16) & 0xff))
            data.append(UInt8((value >> 8) & 0xff))
            data.append(UInt8(value & 0xff))
        default:
            preconditionFailure("unsupported width")
        }
    }
}
