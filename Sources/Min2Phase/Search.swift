/// Solves Rubik's Cube states using the min2phase two-phase search algorithm.
///
/// Create one `Search` instance per solve stream. After calling `solution`, use
/// `next` to continue searching from the same state for additional or shorter
/// solutions under a new probe budget.
public final class Search {
    /// Indicates whether the twist/flip pruning table is enabled in this build.
    public static let USE_TWIST_FLIP_PRUN = true

    static let MAX_PRE_MOVES = 20
    static let TRY_INVERSE = true
    static let TRY_THREE_AXES = true

    static let USE_COMBP_PRUN = USE_TWIST_FLIP_PRUN
    static let USE_CONJ_PRUN = USE_TWIST_FLIP_PRUN
    static var MIN_P1LENGTH_PRE = 7
    static var MAX_DEPTH2 = 12

    static var inited = false

    var move = Array(repeating: 0, count: 31)

    var nodeUD = Array(repeating: CoordCube(), count: 21)
    var nodeRL = Array(repeating: CoordCube(), count: 21)
    var nodeFB = Array(repeating: CoordCube(), count: 21)

    var selfSym = Int64(0)
    var conjMask = 0
    var urfIdx = 0
    var length1 = 0
    var depth1 = 0
    var maxDep2 = 0
    var solLen = 0
    var solutionValue: Util.Solution?
    var probe: Int64 = 0
    var probeMax: Int64 = 0
    var probeMin: Int64 = 0
    var verbose = 0
    var valid1 = 0
    var allowShorter = false
    var cc = CubieCube()
    var urfCubieCube = Array(repeating: CubieCube(), count: 6)
    var urfCoordCube = Array(repeating: CoordCube(), count: 6)
    var phase1Cubie = Array(repeating: CubieCube(), count: 21)

    var preMoveCubes = Array(repeating: CubieCube(), count: MAX_PRE_MOVES + 1)
    var preMoves = Array(repeating: 0, count: MAX_PRE_MOVES)
    var preMoveLen = 0
    var maxPreMoves = 0

    var isRec = false

    /// Verbose flag that inserts `.  ` between phase 1 and phase 2 moves.
    public static let USE_SEPARATOR = 0x1

    /// Verbose flag that returns the inverse solution as a scramble/state generator.
    public static let INVERSE_SOLUTION = 0x2

    /// Verbose flag that appends the solution length, for example `(21f)`.
    public static let APPEND_LENGTH = 0x4

    /// Verbose flag that requests an optimal solution search.
    public static let OPTIMAL_SOLUTION = 0x8

    /// Creates a reusable solver instance.
    public init() {
        for i in 0..<21 {
            nodeUD[i] = CoordCube()
            nodeRL[i] = CoordCube()
            nodeFB[i] = CoordCube()
            phase1Cubie[i] = CubieCube()
        }
        for i in 0..<6 {
            urfCubieCube[i] = CubieCube()
            urfCoordCube[i] = CoordCube()
        }
        for i in 0..<Search.MAX_PRE_MOVES {
            preMoveCubes[i + 1] = CubieCube()
        }
    }

    /// Computes a solution for a cube facelet string.
    ///
    /// The facelet string must contain 54 characters in `URFDLB` center-relative
    /// order, matching the original min2phase format. Use `Tools.fromScramble`
    /// to create this string from a move sequence.
    ///
    /// - Parameters:
    ///   - facelets: The cube state as 54 facelets.
    ///   - maxDepth: Maximum allowed solution length.
    ///   - probeMax: Maximum number of phase-2 probes before returning `Error 8`.
    ///   - probeMin: Minimum phase-2 probes to spend before accepting a found
    ///     solution; values above `probeMax` are clamped.
    ///   - verbose: Bitmask of `Search` verbose flags.
    /// - Returns: A solution string, or `Error 1` through `Error 8`.
    public func solution(_ facelets: String, _ maxDepth: Int, _ probeMax: Int64, _ probeMin: Int64, _ verbose: Int) -> String {
        let check = verify(facelets)
        if check != 0 {
            return "Error \(abs(check))"
        }
        solLen = maxDepth + 1
        probe = 0
        self.probeMax = probeMax
        self.probeMin = min(probeMin, probeMax)
        self.verbose = verbose
        solutionValue = nil
        isRec = false

        CoordCube.initTables(false)
        initSearch()

        return (verbose & Search.OPTIMAL_SOLUTION) == 0 ? search() : searchopt()
    }

    /// Computes a solution for a cube facelet string using Swift-native options.
    ///
    /// - Parameters:
    ///   - facelets: The cube state as 54 facelets.
    ///   - maxDepth: Maximum allowed solution length.
    ///   - probeMax: Maximum number of phase-2 probes before returning `Error 8`.
    ///   - probeMin: Minimum phase-2 probes to spend before accepting a found
    ///     solution; values above `probeMax` are clamped.
    ///   - options: Formatting and search options.
    /// - Returns: A solution string, or `Error 1` through `Error 8`.
    public func solution(
        _ facelets: String,
        maxDepth: Int = 21,
        probeMax: Int64 = 100_000,
        probeMin: Int64 = 0,
        options: SearchOptions = []
    ) -> String {
        solution(facelets, maxDepth, probeMax, probeMin, options.rawValue)
    }

    func initSearch() {
        conjMask = (Search.TRY_INVERSE ? 0 : 0x38) | (Search.TRY_THREE_AXES ? 0 : 0x36)
        selfSym = cc.selfSymmetry()
        conjMask |= ((selfSym >> 16) & 0xffff) != 0 ? 0x12 : 0
        conjMask |= ((selfSym >> 32) & 0xffff) != 0 ? 0x24 : 0
        conjMask |= ((selfSym >> 48) & 0xffff) != 0 ? 0x38 : 0
        selfSym &= 0xffffffffffff
        maxPreMoves = conjMask > 7 ? 0 : Search.MAX_PRE_MOVES

        for i in 0..<6 {
            urfCubieCube[i].copy(cc)
            _ = urfCoordCube[i].setWithPrun(urfCubieCube[i], 20)
            cc.URFConjugate()
            if i % 3 == 2 {
                cc.invCubieCube()
            }
        }
    }

    /// Continues searching the cube from the previous `solution` call.
    ///
    /// Use this to spend more probes after `solution` returns `Error 8`, or to
    /// look for a shorter solution after an initial solution has been found.
    ///
    /// - Parameters:
    ///   - probeMax: Maximum number of phase-2 probes for this continuation.
    ///   - probeMin: Minimum phase-2 probes to spend before accepting a found
    ///     solution; values above `probeMax` are clamped.
    ///   - verbose: Bitmask of `Search` verbose flags.
    /// - Returns: A solution string, or `Error 7`/`Error 8` if no solution is
    ///   found within the requested limits.
    public func next(_ probeMax: Int64, _ probeMin: Int64, _ verbose: Int) -> String {
        probe = 0
        self.probeMax = probeMax
        self.probeMin = min(probeMin, probeMax)
        solutionValue = nil
        isRec = (self.verbose & Search.OPTIMAL_SOLUTION) == (verbose & Search.OPTIMAL_SOLUTION)
        self.verbose = verbose
        return (verbose & Search.OPTIMAL_SOLUTION) == 0 ? search() : searchopt()
    }

    /// Continues searching the cube from the previous `solution` call.
    ///
    /// - Parameters:
    ///   - probeMax: Maximum number of phase-2 probes for this continuation.
    ///   - probeMin: Minimum phase-2 probes to spend before accepting a found
    ///     solution; values above `probeMax` are clamped.
    ///   - options: Formatting and search options.
    /// - Returns: A solution string, or `Error 7`/`Error 8` if no solution is
    ///   found within the requested limits.
    public func next(
        probeMax: Int64,
        probeMin: Int64 = 0,
        options: SearchOptions = []
    ) -> String {
        next(probeMax, probeMin, options.rawValue)
    }

    /// Returns whether the full pruning tables have been initialized.
    ///
    /// - Returns: `true` after `initialize()` has completed or compatible cached
    ///   tables have been loaded.
    public static func isInited() -> Bool {
        inited
    }

    /// Returns the number of phase-2 probes used by the most recent search call.
    ///
    /// - Returns: The probe count for the most recent `solution` or `next` call.
    public func numberOfProbes() -> Int64 {
        probe
    }

    /// The number of phase-2 probes used by the most recent search call.
    public var probeCount: Int64 {
        probe
    }

    /// Returns the length of the current best solution.
    ///
    /// - Returns: The number of face turns in the most recent accepted solution.
    public func length() -> Int {
        solLen
    }

    /// The length of the current best solution.
    public var solutionLength: Int {
        solLen
    }

    /// Builds all move and pruning tables eagerly.
    ///
    /// Calling this once at startup avoids the partial lazy initialization cost
    /// on the first solve.
    public static func initialize() {
        CoordCube.initTables(true)
        inited = true
    }

    func verify(_ facelets: String) -> Int {
        let chars = Array(facelets.utf8)
        if chars.count != 54 {
            return -1
        }
        var count = 0
        var f = Array(repeating: 0, count: 54)
        let centers = [chars[Util.U5], chars[Util.R5], chars[Util.F5], chars[Util.D5], chars[Util.L5], chars[Util.B5]]
        for i in 0..<54 {
            guard let idx = centers.firstIndex(of: chars[i]) else {
                return -1
            }
            f[i] = idx
            count += 1 << (f[i] << 2)
        }
        if count != 0x999999 {
            return -1
        }
        Util.toCubieCube(f, cc)
        return cc.verify()
    }

    func phase1PreMoves(_ maxl: Int, _ lm0: Int, _ cube: CubieCube, _ ssym: Int64) -> Int {
        var lm = lm0
        preMoveLen = maxPreMoves - maxl
        if isRec ? depth1 == length1 - preMoveLen : (preMoveLen == 0 || ((0x36FB7 >> lm) & 1) == 0) {
            depth1 = length1 - preMoveLen
            phase1Cubie[0] = cube
            allowShorter = depth1 == Search.MIN_P1LENGTH_PRE && preMoveLen != 0

            if nodeUD[depth1 + 1].setWithPrun(cube, depth1) && phase1(nodeUD[depth1 + 1], ssym, depth1, -1) == 0 {
                return 0
            }
        }

        if maxl == 0 || preMoveLen + Search.MIN_P1LENGTH_PRE >= length1 {
            return 1
        }

        var skipMoves = CubieCube.getSkipMoves(ssym)
        if maxl == 1 || preMoveLen + 1 + Search.MIN_P1LENGTH_PRE >= length1 {
            skipMoves |= 0x36FB7
        }

        lm = lm / 3 * 3
        var m = 0
        while m < 18 {
            if m == lm || m == lm - 9 || m == lm + 9 {
                m += 3
                continue
            }
            if (isRec && m != preMoves[maxPreMoves - maxl]) || ((skipMoves & (1 << m)) != 0) {
                m += 1
                continue
            }
            CubieCube.CornMult(CubieCube.moveCube[m], cube, preMoveCubes[maxl])
            CubieCube.EdgeMult(CubieCube.moveCube[m], cube, preMoveCubes[maxl])
            preMoves[maxPreMoves - maxl] = m
            let ret = phase1PreMoves(maxl - 1, m, preMoveCubes[maxl], ssym & CubieCube.moveCubeSym[m])
            if ret == 0 {
                return 0
            }
            m += 1
        }
        return 1
    }

    func search() -> String {
        var startLength = isRec ? length1 : 0
        while startLength < solLen {
            length1 = startLength
            maxDep2 = min(Search.MAX_DEPTH2, solLen - length1 - 1)
            var startUrf = isRec ? urfIdx : 0
            while startUrf < 6 {
                urfIdx = startUrf
                if (conjMask & (1 << urfIdx)) == 0 {
                    if phase1PreMoves(maxPreMoves, -30, urfCubieCube[urfIdx], selfSym & 0xffff) == 0 {
                        return solutionValue == nil ? "Error 8" : String(describing: solutionValue!)
                    }
                }
                startUrf += 1
            }
            isRec = false
            startLength += 1
        }
        return solutionValue == nil ? "Error 7" : String(describing: solutionValue!)
    }

    func initPhase2Pre() -> Int {
        isRec = false
        if probe >= (solutionValue == nil ? probeMax : probeMin) {
            return 0
        }
        probe += 1

        if valid1 < depth1 {
            for i in valid1..<depth1 {
                CubieCube.CornMult(phase1Cubie[i], CubieCube.moveCube[move[i]], phase1Cubie[i + 1])
                CubieCube.EdgeMult(phase1Cubie[i], CubieCube.moveCube[move[i]], phase1Cubie[i + 1])
            }
        }
        valid1 = depth1

        var p2corn = phase1Cubie[depth1].getCPermSym()
        var p2csym = p2corn & 0xf
        p2corn >>= 4
        var p2edge = phase1Cubie[depth1].getEPermSym()
        var p2esym = p2edge & 0xf
        p2edge >>= 4
        var p2mid = phase1Cubie[depth1].getMPerm()
        var edgei = CubieCube.getPermSymInv(p2edge, p2esym, false)
        var corni = CubieCube.getPermSymInv(p2corn, p2csym, true)

        let lastMove = depth1 == 0 ? -1 : move[depth1 - 1]
        let lastPre = preMoveLen == 0 ? -1 : preMoves[preMoveLen - 1]

        var ret = 0
        let p2switchMax = (preMoveLen == 0 ? 1 : 2) * (depth1 == 0 ? 1 : 2)
        var p2switchMask = (1 << p2switchMax) - 1
        for p2switch in 0..<p2switchMax {
            if ((p2switchMask >> p2switch) & 1) != 0 {
                p2switchMask &= ~(1 << p2switch)
                ret = initPhase2(p2corn, p2csym, p2edge, p2esym, p2mid, edgei, corni)
                if ret == 0 || ret > 2 {
                    break
                } else if ret == 2 {
                    p2switchMask &= 0x4 << p2switch
                }
            }
            if p2switchMask == 0 {
                break
            }
            if (p2switch & 1) == 0 && depth1 > 0 {
                let m = Util.std2ud[lastMove / 3 * 3 + 1]
                move[depth1 - 1] = Util.ud2std[m] * 2 - move[depth1 - 1]

                p2mid = CoordCube.MPermMove[p2mid][m]
                p2corn = CoordCube.CPermMove[p2corn][CubieCube.SymMoveUD[p2csym][m]]
                p2csym = CubieCube.SymMult[p2corn & 0xf][p2csym]
                p2corn >>= 4
                p2edge = CoordCube.EPermMove[p2edge][CubieCube.SymMoveUD[p2esym][m]]
                p2esym = CubieCube.SymMult[p2edge & 0xf][p2esym]
                p2edge >>= 4
                corni = CubieCube.getPermSymInv(p2corn, p2csym, true)
                edgei = CubieCube.getPermSymInv(p2edge, p2esym, false)
            } else if preMoveLen > 0 {
                let m = Util.std2ud[lastPre / 3 * 3 + 1]
                preMoves[preMoveLen - 1] = Util.ud2std[m] * 2 - preMoves[preMoveLen - 1]

                p2mid = CubieCube.MPermInv[CoordCube.MPermMove[CubieCube.MPermInv[p2mid]][m]]
                p2corn = CoordCube.CPermMove[corni >> 4][CubieCube.SymMoveUD[corni & 0xf][m]]
                corni = (p2corn & ~0xf) | CubieCube.SymMult[p2corn & 0xf][corni & 0xf]
                p2corn = CubieCube.getPermSymInv(corni >> 4, corni & 0xf, true)
                p2csym = p2corn & 0xf
                p2corn >>= 4
                p2edge = CoordCube.EPermMove[edgei >> 4][CubieCube.SymMoveUD[edgei & 0xf][m]]
                edgei = (p2edge & ~0xf) | CubieCube.SymMult[p2edge & 0xf][edgei & 0xf]
                p2edge = CubieCube.getPermSymInv(edgei >> 4, edgei & 0xf, false)
                p2esym = p2edge & 0xf
                p2edge >>= 4
            }
        }
        if depth1 > 0 {
            move[depth1 - 1] = lastMove
        }
        if preMoveLen > 0 {
            preMoves[preMoveLen - 1] = lastPre
        }
        return ret == 0 ? 0 : 2
    }

    func initPhase2(_ p2corn: Int, _ p2csym: Int, _ p2edge: Int, _ p2esym: Int, _ p2mid: Int, _ edgei: Int, _ corni: Int) -> Int {
        let prun = max(
            CoordCube.getPruning(CoordCube.EPermCCombPPrun, (edgei >> 4) * CoordCube.N_COMB + CoordCube.CCombPConj[CubieCube.Perm2CombP[corni >> 4]][CubieCube.SymMultInv[edgei & 0xf][corni & 0xf]]),
            max(
                CoordCube.getPruning(CoordCube.EPermCCombPPrun, p2edge * CoordCube.N_COMB + CoordCube.CCombPConj[CubieCube.Perm2CombP[p2corn]][CubieCube.SymMultInv[p2esym][p2csym]]),
                CoordCube.getPruning(CoordCube.MCPermPrun, p2corn * CoordCube.N_MPERM + CoordCube.MPermConj[p2mid][p2csym])
            )
        )

        if prun > maxDep2 {
            return prun - maxDep2
        }

        var depth2 = maxDep2
        while depth2 >= prun {
            let ret = phase2(p2edge, p2esym, p2corn, p2csym, p2mid, depth2, depth1, 10)
            if ret < 0 {
                break
            }
            depth2 -= ret
            solLen = 0
            let solution = Util.Solution()
            solution.setArgs(verbose, urfIdx, depth1)
            if depth1 + depth2 > 0 {
                for i in 0..<(depth1 + depth2) {
                    solution.appendSolMove(move[i])
                }
            }
            if preMoveLen > 0 {
                for i in stride(from: preMoveLen - 1, through: 0, by: -1) {
                    solution.appendSolMove(preMoves[i])
                }
            }
            solutionValue = solution
            solLen = solution.length
            depth2 -= 1
        }

        if depth2 != maxDep2 {
            maxDep2 = min(Search.MAX_DEPTH2, solLen - length1 - 1)
            return probe >= probeMin ? 0 : 1
        }
        return 1
    }

    func phase1(_ node: CoordCube, _ ssym: Int64, _ maxl: Int, _ lm: Int) -> Int {
        if node.prun == 0 && maxl < 5 {
            if allowShorter || maxl == 0 {
                depth1 -= maxl
                let ret = initPhase2Pre()
                depth1 += maxl
                return ret
            } else {
                return 1
            }
        }

        let skipMoves = CubieCube.getSkipMoves(ssym)
        var axis = 0
        while axis < 18 {
            if axis == lm || axis == lm - 9 {
                axis += 3
                continue
            }
            var power = 0
            while power < 3 {
                let m = axis + power

                if (isRec && m != move[depth1 - maxl]) || (skipMoves != 0 && (skipMoves & (1 << m)) != 0) {
                    power += 1
                    continue
                }

                var prun = nodeUD[maxl].doMovePrun(node, m, true)
                if prun > maxl {
                    break
                } else if prun == maxl {
                    power += 1
                    continue
                }

                if Search.USE_CONJ_PRUN {
                    prun = nodeUD[maxl].doMovePrunConj(node, m)
                    if prun > maxl {
                        break
                    } else if prun == maxl {
                        power += 1
                        continue
                    }
                }

                move[depth1 - maxl] = m
                valid1 = min(valid1, depth1 - maxl)
                let ret = phase1(nodeUD[maxl], ssym & CubieCube.moveCubeSym[m], maxl - 1, axis)
                if ret == 0 {
                    return 0
                } else if ret >= 2 {
                    break
                }
                power += 1
            }
            axis += 3
        }
        return 1
    }

    func searchopt() -> String {
        var maxprun1 = 0
        var maxprun2 = 0
        for i in 0..<6 {
            urfCoordCube[i].calcPruning(false)
            if i < 3 {
                maxprun1 = max(maxprun1, urfCoordCube[i].prun)
            } else {
                maxprun2 = max(maxprun2, urfCoordCube[i].prun)
            }
        }
        urfIdx = maxprun2 > maxprun1 ? 3 : 0
        phase1Cubie[0] = urfCubieCube[urfIdx]
        var startLength = isRec ? length1 : 0
        while startLength < solLen {
            length1 = startLength
            let ud = urfCoordCube[0 + urfIdx]
            let rl = urfCoordCube[1 + urfIdx]
            let fb = urfCoordCube[2 + urfIdx]

            if ud.prun <= length1 && rl.prun <= length1 && fb.prun <= length1 &&
                phase1opt(ud, rl, fb, selfSym, length1, -1) == 0 {
                return solutionValue == nil ? "Error 8" : String(describing: solutionValue!)
            }
            startLength += 1
        }
        return solutionValue == nil ? "Error 7" : String(describing: solutionValue!)
    }

    func phase1opt(_ ud: CoordCube, _ rl: CoordCube, _ fb: CoordCube, _ ssym: Int64, _ maxl: Int, _ lm: Int) -> Int {
        if ud.prun == 0 && rl.prun == 0 && fb.prun == 0 && maxl < 5 {
            maxDep2 = maxl
            depth1 = length1 - maxl
            return initPhase2Pre() == 0 ? 0 : 1
        }

        let skipMoves = CubieCube.getSkipMoves(ssym)
        var axis = 0
        while axis < 18 {
            if axis == lm || axis == lm - 9 {
                axis += 3
                continue
            }
            var power = 0
            while power < 3 {
                var m = axis + power

                if (isRec && m != move[length1 - maxl]) || (skipMoves != 0 && (skipMoves & (1 << m)) != 0) {
                    power += 1
                    continue
                }

                let prunUD = max(nodeUD[maxl].doMovePrun(ud, m, false), Search.USE_CONJ_PRUN ? nodeUD[maxl].doMovePrunConj(ud, m) : 0)
                if prunUD > maxl {
                    break
                } else if prunUD == maxl {
                    power += 1
                    continue
                }

                m = CubieCube.urfMove[2][m]
                let prunRL = max(nodeRL[maxl].doMovePrun(rl, m, false), Search.USE_CONJ_PRUN ? nodeRL[maxl].doMovePrunConj(rl, m) : 0)
                if prunRL > maxl {
                    break
                } else if prunRL == maxl {
                    power += 1
                    continue
                }

                m = CubieCube.urfMove[2][m]
                var prunFB = max(nodeFB[maxl].doMovePrun(fb, m, false), Search.USE_CONJ_PRUN ? nodeFB[maxl].doMovePrunConj(fb, m) : 0)
                if prunUD == prunRL && prunRL == prunFB && prunFB != 0 {
                    prunFB += 1
                }

                if prunFB > maxl {
                    break
                } else if prunFB == maxl {
                    power += 1
                    continue
                }

                m = CubieCube.urfMove[2][m]

                move[length1 - maxl] = m
                valid1 = min(valid1, length1 - maxl)
                let ret = phase1opt(nodeUD[maxl], nodeRL[maxl], nodeFB[maxl], ssym & CubieCube.moveCubeSym[m], maxl - 1, axis)
                if ret == 0 {
                    return 0
                }
                power += 1
            }
            axis += 3
        }
        return 1
    }

    func phase2(_ edge: Int, _ esym: Int, _ corn: Int, _ csym: Int, _ mid: Int, _ maxl: Int, _ depth: Int, _ lm: Int) -> Int {
        if edge == 0 && corn == 0 && mid == 0 {
            return maxl
        }
        let moveMask = Util.ckmv2bit[lm]
        var m = 0
        while m < 10 {
            if ((moveMask >> m) & 1) != 0 {
                m += ((0x42 >> m) & 3) + 1
                continue
            }
            let midx = CoordCube.MPermMove[mid][m]
            var cornx = CoordCube.CPermMove[corn][CubieCube.SymMoveUD[csym][m]]
            let csymx = CubieCube.SymMult[cornx & 0xf][csym]
            cornx >>= 4
            var edgex = CoordCube.EPermMove[edge][CubieCube.SymMoveUD[esym][m]]
            let esymx = CubieCube.SymMult[edgex & 0xf][esym]
            edgex >>= 4
            let edgei = CubieCube.getPermSymInv(edgex, esymx, false)
            let corni = CubieCube.getPermSymInv(cornx, csymx, true)

            var prun = CoordCube.getPruning(
                CoordCube.EPermCCombPPrun,
                (edgei >> 4) * CoordCube.N_COMB + CoordCube.CCombPConj[CubieCube.Perm2CombP[corni >> 4]][CubieCube.SymMultInv[edgei & 0xf][corni & 0xf]]
            )
            if prun > maxl + 1 {
                return maxl - prun + 1
            } else if prun >= maxl {
                m += (((0x42 >> m) & 3) & (maxl - prun)) + 1
                continue
            }
            prun = max(
                CoordCube.getPruning(CoordCube.MCPermPrun, cornx * CoordCube.N_MPERM + CoordCube.MPermConj[midx][csymx]),
                CoordCube.getPruning(CoordCube.EPermCCombPPrun, edgex * CoordCube.N_COMB + CoordCube.CCombPConj[CubieCube.Perm2CombP[cornx]][CubieCube.SymMultInv[esymx][csymx]])
            )
            if prun >= maxl {
                m += (((0x42 >> m) & 3) & (maxl - prun)) + 1
                continue
            }
            let ret = phase2(edgex, esymx, cornx, csymx, midx, maxl - 1, depth + 1, m)
            if ret >= 0 {
                move[depth] = Util.ud2std[m]
                return ret
            }
            if ret < -2 {
                break
            }
            if ret < -1 {
                m += (0x42 >> m) & 3
            }
            m += 1
        }
        return -1
    }
}
