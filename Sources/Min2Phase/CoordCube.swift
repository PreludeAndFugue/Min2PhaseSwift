final class CoordCube {
    static let N_MOVES = 18
    static let N_MOVES2 = 10

    static let N_SLICE = 495
    static let N_TWIST = 2187
    static let N_TWIST_SYM = 324
    static let N_FLIP = 2048
    static let N_FLIP_SYM = 336
    static let N_PERM = 40320
    static let N_PERM_SYM = 2768
    static let N_MPERM = 24
    static let N_COMB = Search.USE_COMBP_PRUN ? 140 : 70
    static let P2_PARITY_MOVE = Search.USE_COMBP_PRUN ? 0xA5 : 0

    static var UDSliceMove = Array(repeating: Array(repeating: 0, count: N_MOVES), count: N_SLICE)
    static var TwistMove = Array(repeating: Array(repeating: 0, count: N_MOVES), count: N_TWIST_SYM)
    static var FlipMove = Array(repeating: Array(repeating: 0, count: N_MOVES), count: N_FLIP_SYM)
    static var UDSliceConj = Array(repeating: Array(repeating: 0, count: 8), count: N_SLICE)
    static var UDSliceTwistPrun = Array(repeating: 0, count: N_SLICE * N_TWIST_SYM / 8 + 1)
    static var UDSliceFlipPrun = Array(repeating: 0, count: N_SLICE * N_FLIP_SYM / 8 + 1)
    static var TwistFlipPrun = Search.USE_TWIST_FLIP_PRUN ? Array(repeating: 0, count: N_FLIP * N_TWIST_SYM / 8 + 1) : []

    static var CPermMove = Array(repeating: Array(repeating: 0, count: N_MOVES2), count: N_PERM_SYM)
    static var EPermMove = Array(repeating: Array(repeating: 0, count: N_MOVES2), count: N_PERM_SYM)
    static var MPermMove = Array(repeating: Array(repeating: 0, count: N_MOVES2), count: N_MPERM)
    static var MPermConj = Array(repeating: Array(repeating: 0, count: 16), count: N_MPERM)
    static var CCombPMove = [[Int]]()
    static var CCombPConj = Array(repeating: Array(repeating: 0, count: 16), count: N_COMB)
    static var MCPermPrun = Array(repeating: 0, count: N_MPERM * N_PERM_SYM / 8 + 1)
    static var EPermCCombPPrun = Array(repeating: 0, count: N_COMB * N_PERM_SYM / 8 + 1)

    static var initLevel = 0

    static func initTables(_ fullInit: Bool) {
        _ = CubieCube.bootstrap
        if initLevel == 2 || (initLevel == 1 && !fullInit) {
            return
        }
        if initLevel == 0 {
            CubieCube.initPermSym2Raw()
            initCPermMove()
            initEPermMove()
            initMPermMoveConj()
            initCombPMoveConj()

            CubieCube.initFlipSym2Raw()
            CubieCube.initTwistSym2Raw()
            initFlipMove()
            initTwistMove()
            initUDSliceMoveConj()
        }
        initMCPermPrun(fullInit)
        initPermCombPPrun(fullInit)
        initSliceTwistPrun(fullInit)
        initSliceFlipPrun(fullInit)
        if Search.USE_TWIST_FLIP_PRUN {
            initTwistFlipPrun(fullInit)
        }
        initLevel = fullInit ? 2 : 1
    }

    static func setPruning(_ table: inout [Int], _ index: Int, _ value: Int) {
        table[index >> 3] ^= value << ((index & 7) << 2)
    }

    static func getPruning(_ table: [Int], _ index: Int) -> Int {
        return (table[index >> 3] >> ((index & 7) << 2)) & 0xf
    }

    static func initUDSliceMoveConj() {
        let c = CubieCube()
        let d = CubieCube()
        for i in 0..<N_SLICE {
            c.setUDSlice(i)
            for j in stride(from: 0, to: N_MOVES, by: 3) {
                CubieCube.EdgeMult(c, CubieCube.moveCube[j], d)
                UDSliceMove[i][j] = d.getUDSlice()
            }
            for j in stride(from: 0, to: 16, by: 2) {
                CubieCube.EdgeConjugate(c, CubieCube.SymMultInv[0][j], d)
                UDSliceConj[i][j >> 1] = d.getUDSlice()
            }
        }
        for i in 0..<N_SLICE {
            for j in stride(from: 0, to: N_MOVES, by: 3) {
                var udslice = UDSliceMove[i][j]
                for k in 1..<3 {
                    udslice = UDSliceMove[udslice][j]
                    UDSliceMove[i][j + k] = udslice
                }
            }
        }
    }

    static func initFlipMove() {
        let c = CubieCube()
        let d = CubieCube()
        for i in 0..<N_FLIP_SYM {
            c.setFlip(CubieCube.FlipS2R[i])
            for j in 0..<N_MOVES {
                CubieCube.EdgeMult(c, CubieCube.moveCube[j], d)
                FlipMove[i][j] = d.getFlipSym()
            }
        }
    }

    static func initTwistMove() {
        let c = CubieCube()
        let d = CubieCube()
        for i in 0..<N_TWIST_SYM {
            c.setTwist(CubieCube.TwistS2R[i])
            for j in 0..<N_MOVES {
                CubieCube.CornMult(c, CubieCube.moveCube[j], d)
                TwistMove[i][j] = d.getTwistSym()
            }
        }
    }

    static func initCPermMove() {
        let c = CubieCube()
        let d = CubieCube()
        for i in 0..<N_PERM_SYM {
            c.setCPerm(CubieCube.EPermS2R[i])
            for j in 0..<N_MOVES2 {
                CubieCube.CornMult(c, CubieCube.moveCube[Util.ud2std[j]], d)
                CPermMove[i][j] = d.getCPermSym()
            }
        }
    }

    static func initEPermMove() {
        let c = CubieCube()
        let d = CubieCube()
        for i in 0..<N_PERM_SYM {
            c.setEPerm(CubieCube.EPermS2R[i])
            for j in 0..<N_MOVES2 {
                CubieCube.EdgeMult(c, CubieCube.moveCube[Util.ud2std[j]], d)
                EPermMove[i][j] = d.getEPermSym()
            }
        }
    }

    static func initMPermMoveConj() {
        let c = CubieCube()
        let d = CubieCube()
        for i in 0..<N_MPERM {
            c.setMPerm(i)
            for j in 0..<N_MOVES2 {
                CubieCube.EdgeMult(c, CubieCube.moveCube[Util.ud2std[j]], d)
                MPermMove[i][j] = cSafe(d.getMPerm())
            }
            for j in 0..<16 {
                CubieCube.EdgeConjugate(c, CubieCube.SymMultInv[0][j], d)
                MPermConj[i][j] = d.getMPerm()
            }
        }
    }

    private static func cSafe(_ value: Int) -> Int {
        value
    }

    static func initCombPMoveConj() {
        let c = CubieCube()
        let d = CubieCube()
        CCombPMove = Array(repeating: Array(repeating: 0, count: N_MOVES2), count: N_COMB)
        for i in 0..<N_COMB {
            c.setCComb(i % 70)
            for j in 0..<N_MOVES2 {
                CubieCube.CornMult(c, CubieCube.moveCube[Util.ud2std[j]], d)
                CCombPMove[i][j] = d.getCComb() + 70 * (((P2_PARITY_MOVE >> j) & 1) ^ (i / 70))
            }
            for j in 0..<16 {
                CubieCube.CornConjugate(c, CubieCube.SymMultInv[0][j], d)
                CCombPConj[i][j] = d.getCComb() + 70 * (i / 70)
            }
        }
    }

    static func hasZero(_ val: Int) -> Bool {
        return ((val - 0x11111111) & ~val & 0x88888888) != 0
    }

    static func initRawSymPrun(
        _ prunTable: inout [Int],
        _ rawMove: [[Int]]?,
        _ rawConj: [[Int]]?,
        _ symMove: [[Int]],
        _ symState: [Int],
        _ prunFlag: Int,
        _ fullInit: Bool
    ) {
        let symShift = prunFlag & 0xf
        let symE2CMagic = ((prunFlag >> 4) & 1) == 1 ? CubieCube.SYM_E2C_MAGIC : 0
        let isPhase2 = ((prunFlag >> 5) & 1) == 1
        let invDepth = (prunFlag >> 8) & 0xf
        let maxDepth = (prunFlag >> 12) & 0xf
        let minDepth = (prunFlag >> 16) & 0xf
        let searchDepth = fullInit ? maxDepth : minDepth

        let symMask = (1 << symShift) - 1
        let isTFP = rawMove == nil
        let nRaw = isTFP ? N_FLIP : rawMove!.count
        let nSize = nRaw * symMove.count
        let nMoves = isPhase2 ? 10 : 18
        let nextAxisMagic = nMoves == 10 ? 0x42 : 0x92492

        var depth = getPruning(prunTable, nSize) - 1
        var done = 0

        if depth == -1 {
            for i in 0..<(nSize / 8 + 1) {
                prunTable[i] = 0x11111111
            }
            setPruning(&prunTable, 0, 0 ^ 1)
            depth = 0
            done = 1
        }

        while depth < searchDepth {
            let mask = ((depth + 1) * 0x11111111) ^ 0xffffffff
            for i in 0..<prunTable.count {
                var val = prunTable[i] ^ mask
                val &= val >> 1
                prunTable[i] += val & (val >> 2) & 0x11111111
            }

            let inv = depth > invDepth
            let select = inv ? (depth + 2) : depth
            let selArrMask = select * 0x11111111
            let check = inv ? depth : (depth + 2)
            depth += 1
            let xorVal = depth ^ (depth + 1)
            var val = 0
            var i = 0
            while i < nSize {
                if (i & 7) == 0 {
                    val = prunTable[i >> 3]
                    if !hasZero(val ^ selArrMask) {
                        i += 8
                        continue
                    }
                }
                if (val & 0xf) != select {
                    val >>= 4
                    i += 1
                    continue
                }
                let raw = i % nRaw
                let sym = i / nRaw
                var flip = 0
                var fsym = 0
                if isTFP {
                    flip = CubieCube.FlipR2S[raw]
                    fsym = flip & 7
                    flip >>= 3
                }

                var m = 0
                while m < nMoves {
                    var symx = symMove[sym][m]
                    let rawx: Int
                    if isTFP {
                        rawx = CubieCube.FlipS2RF[
                            FlipMove[flip][CubieCube.Sym8Move[m << 3 | fsym]] ^
                            fsym ^ (symx & symMask)
                        ]
                    } else {
                        rawx = rawConj![rawMove![raw][m]][symx & symMask]
                    }
                    symx >>= symShift
                    let idx = symx * nRaw + rawx
                    let prun = getPruning(prunTable, idx)
                    if prun != check {
                        if prun < depth - 1 {
                            m += (nextAxisMagic >> m) & 3
                        }
                        m += 1
                        continue
                    }
                    done += 1
                    if inv {
                        setPruning(&prunTable, i, xorVal)
                        break
                    }
                    setPruning(&prunTable, idx, xorVal)
                    var j = 1
                    var symStateVal = symState[symx] >> 1
                    while symStateVal != 0 {
                        if (symStateVal & 1) == 1 {
                            var idxx = symx * nRaw
                            if isTFP {
                                idxx += CubieCube.FlipS2RF[CubieCube.FlipR2S[rawx] ^ j]
                            } else {
                                idxx += rawConj![rawx][j ^ ((symE2CMagic >> (j << 1)) & 3)]
                            }
                            if getPruning(prunTable, idxx) == check {
                                setPruning(&prunTable, idxx, xorVal)
                                done += 1
                            }
                        }
                        j += 1
                        symStateVal >>= 1
                    }
                    m += 1
                }
                val >>= 4
                i += 1
            }
            _ = done
        }
    }

    static func initTwistFlipPrun(_ fullInit: Bool) {
        initRawSymPrun(&TwistFlipPrun, nil, nil, TwistMove, CubieCube.SymStateTwist, 0x19603, fullInit)
    }

    static func initSliceTwistPrun(_ fullInit: Bool) {
        initRawSymPrun(&UDSliceTwistPrun, UDSliceMove, UDSliceConj, TwistMove, CubieCube.SymStateTwist, 0x69603, fullInit)
    }

    static func initSliceFlipPrun(_ fullInit: Bool) {
        initRawSymPrun(&UDSliceFlipPrun, UDSliceMove, UDSliceConj, FlipMove, CubieCube.SymStateFlip, 0x69603, fullInit)
    }

    static func initMCPermPrun(_ fullInit: Bool) {
        initRawSymPrun(&MCPermPrun, MPermMove, MPermConj, CPermMove, CubieCube.SymStatePerm, 0x8ea34, fullInit)
    }

    static func initPermCombPPrun(_ fullInit: Bool) {
        initRawSymPrun(&EPermCCombPPrun, CCombPMove, CCombPConj, EPermMove, CubieCube.SymStatePerm, 0x7d824, fullInit)
    }

    var twist = 0
    var tsym = 0
    var flip = 0
    var fsym = 0
    var slice = 0
    var prun = 0

    var twistc = 0
    var flipc = 0

    init() {}

    func set(_ node: CoordCube) {
        twist = node.twist
        tsym = node.tsym
        flip = node.flip
        fsym = node.fsym
        slice = node.slice
        prun = node.prun

        if Search.USE_CONJ_PRUN {
            twistc = node.twistc
            flipc = node.flipc
        }
    }

    func calcPruning(_ isPhase1: Bool) {
        prun = max(
            max(
                CoordCube.getPruning(CoordCube.UDSliceTwistPrun, twist * CoordCube.N_SLICE + CoordCube.UDSliceConj[slice][tsym]),
                CoordCube.getPruning(CoordCube.UDSliceFlipPrun, flip * CoordCube.N_SLICE + CoordCube.UDSliceConj[slice][fsym])
            ),
            max(
                Search.USE_CONJ_PRUN ? CoordCube.getPruning(CoordCube.TwistFlipPrun, (twistc >> 3) << 11 | CubieCube.FlipS2RF[flipc ^ (twistc & 7)]) : 0,
                Search.USE_TWIST_FLIP_PRUN ? CoordCube.getPruning(CoordCube.TwistFlipPrun, twist << 11 | CubieCube.FlipS2RF[flip << 3 | (fsym ^ tsym)]) : 0
            )
        )
    }

    func setWithPrun(_ cc: CubieCube, _ depth: Int) -> Bool {
        twist = cc.getTwistSym()
        flip = cc.getFlipSym()
        tsym = twist & 7
        twist >>= 3

        prun = Search.USE_TWIST_FLIP_PRUN ? CoordCube.getPruning(CoordCube.TwistFlipPrun, twist << 11 | CubieCube.FlipS2RF[flip ^ tsym]) : 0
        if prun > depth {
            return false
        }

        fsym = flip & 7
        flip >>= 3

        slice = cc.getUDSlice()
        prun = max(prun, max(
            CoordCube.getPruning(CoordCube.UDSliceTwistPrun, twist * CoordCube.N_SLICE + CoordCube.UDSliceConj[slice][tsym]),
            CoordCube.getPruning(CoordCube.UDSliceFlipPrun, flip * CoordCube.N_SLICE + CoordCube.UDSliceConj[slice][fsym])
        ))
        if prun > depth {
            return false
        }

        if Search.USE_CONJ_PRUN {
            let pc = CubieCube()
            CubieCube.CornConjugate(cc, 1, pc)
            CubieCube.EdgeConjugate(cc, 1, pc)
            twistc = pc.getTwistSym()
            flipc = pc.getFlipSym()
            prun = max(prun, CoordCube.getPruning(CoordCube.TwistFlipPrun, (twistc >> 3) << 11 | CubieCube.FlipS2RF[flipc ^ (twistc & 7)]))
        }

        return prun <= depth
    }

    func doMovePrun(_ cc: CoordCube, _ m: Int, _ isPhase1: Bool) -> Int {
        slice = CoordCube.UDSliceMove[cc.slice][m]

        flip = CoordCube.FlipMove[cc.flip][CubieCube.Sym8Move[m << 3 | cc.fsym]]
        fsym = (flip & 7) ^ cc.fsym
        flip >>= 3

        twist = CoordCube.TwistMove[cc.twist][CubieCube.Sym8Move[m << 3 | cc.tsym]]
        tsym = (twist & 7) ^ cc.tsym
        twist >>= 3

        prun = max(
            max(
                CoordCube.getPruning(CoordCube.UDSliceTwistPrun, twist * CoordCube.N_SLICE + CoordCube.UDSliceConj[slice][tsym]),
                CoordCube.getPruning(CoordCube.UDSliceFlipPrun, flip * CoordCube.N_SLICE + CoordCube.UDSliceConj[slice][fsym])
            ),
            Search.USE_TWIST_FLIP_PRUN ? CoordCube.getPruning(CoordCube.TwistFlipPrun, twist << 11 | CubieCube.FlipS2RF[flip << 3 | (fsym ^ tsym)]) : 0
        )
        return prun
    }

    func doMovePrunConj(_ cc: CoordCube, _ m0: Int) -> Int {
        let m = CubieCube.SymMove[3][m0]
        flipc = CoordCube.FlipMove[cc.flipc >> 3][CubieCube.Sym8Move[m << 3 | (cc.flipc & 7)]] ^ (cc.flipc & 7)
        twistc = CoordCube.TwistMove[cc.twistc >> 3][CubieCube.Sym8Move[m << 3 | (cc.twistc & 7)]] ^ (cc.twistc & 7)
        return CoordCube.getPruning(CoordCube.TwistFlipPrun, (twistc >> 3) << 11 | CubieCube.FlipS2RF[flipc ^ (twistc & 7)])
    }
}
