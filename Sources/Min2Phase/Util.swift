enum Util {
    static let Ux1 = 0
    static let Ux2 = 1
    static let Ux3 = 2
    static let Rx1 = 3
    static let Rx2 = 4
    static let Rx3 = 5
    static let Fx1 = 6
    static let Fx2 = 7
    static let Fx3 = 8
    static let Dx1 = 9
    static let Dx2 = 10
    static let Dx3 = 11
    static let Lx1 = 12
    static let Lx2 = 13
    static let Lx3 = 14
    static let Bx1 = 15
    static let Bx2 = 16
    static let Bx3 = 17

    static let U1 = 0
    static let U2 = 1
    static let U3 = 2
    static let U4 = 3
    static let U5 = 4
    static let U6 = 5
    static let U7 = 6
    static let U8 = 7
    static let U9 = 8
    static let R1 = 9
    static let R2 = 10
    static let R3 = 11
    static let R4 = 12
    static let R5 = 13
    static let R6 = 14
    static let R7 = 15
    static let R8 = 16
    static let R9 = 17
    static let F1 = 18
    static let F2 = 19
    static let F3 = 20
    static let F4 = 21
    static let F5 = 22
    static let F6 = 23
    static let F7 = 24
    static let F8 = 25
    static let F9 = 26
    static let D1 = 27
    static let D2 = 28
    static let D3 = 29
    static let D4 = 30
    static let D5 = 31
    static let D6 = 32
    static let D7 = 33
    static let D8 = 34
    static let D9 = 35
    static let L1 = 36
    static let L2 = 37
    static let L3 = 38
    static let L4 = 39
    static let L5 = 40
    static let L6 = 41
    static let L7 = 42
    static let L8 = 43
    static let L9 = 44
    static let B1 = 45
    static let B2 = 46
    static let B3 = 47
    static let B4 = 48
    static let B5 = 49
    static let B6 = 50
    static let B7 = 51
    static let B8 = 52
    static let B9 = 53

    static let U = 0
    static let R = 1
    static let F = 2
    static let D = 3
    static let L = 4
    static let B = 5

    static let cornerFacelet = [
        [U9, R1, F3], [U7, F1, L3], [U1, L1, B3], [U3, B1, R3],
        [D3, F9, R7], [D1, L9, F7], [D7, B9, L7], [D9, R9, B7]
    ]

    static let edgeFacelet = [
        [U6, R2], [U8, F2], [U4, L2], [U2, B2], [D6, R8], [D2, F8],
        [D4, L8], [D8, B8], [F6, R4], [F4, L6], [B6, L4], [B4, R6]
    ]

    static var Cnk = Array(repeating: Array(repeating: 0, count: 13), count: 13)
    static let move2str = [
        "U ", "U2", "U'", "R ", "R2", "R'", "F ", "F2", "F'",
        "D ", "D2", "D'", "L ", "L2", "L'", "B ", "B2", "B'"
    ]
    static let ud2std = [Ux1, Ux2, Ux3, Rx2, Fx2, Dx1, Dx2, Dx3, Lx2, Bx2, Rx1, Rx3, Fx1, Fx3, Lx1, Lx3, Bx1, Bx3]
    static var std2ud = Array(repeating: 0, count: 18)
    static var ckmv2bit = Array(repeating: 0, count: 11)

    static let bootstrap: Void = {
        for i in 0..<18 {
            std2ud[ud2std[i]] = i
        }
        for i in 0..<10 {
            let ix = ud2std[i] / 3
            ckmv2bit[i] = 0
            for j in 0..<10 {
                let jx = ud2std[j] / 3
                ckmv2bit[i] |= ((ix == jx) || ((ix % 3 == jx % 3) && (ix >= jx)) ? 1 : 0) << j
            }
        }
        ckmv2bit[10] = 0
        for i in 0..<13 {
            Cnk[i][0] = 1
            Cnk[i][i] = 1
            if i > 1 {
                for j in 1..<i {
                    Cnk[i][j] = Cnk[i - 1][j - 1] + Cnk[i - 1][j]
                }
            }
        }
    }()

    final class Solution: CustomStringConvertible {
        var length = 0
        var depth1 = 0
        var verbose = 0
        var urfIdx = 0
        var moves = Array(repeating: 0, count: 31)

        func setArgs(_ verbose: Int, _ urfIdx: Int, _ depth1: Int) {
            self.verbose = verbose
            self.urfIdx = urfIdx
            self.depth1 = depth1
        }

        func appendSolMove(_ curMove: Int) {
            if length == 0 {
                moves[length] = curMove
                length += 1
                return
            }
            let axisCur = curMove / 3
            let axisLast = moves[length - 1] / 3
            if axisCur == axisLast {
                let pow = (curMove % 3 + moves[length - 1] % 3 + 1) % 4
                if pow == 3 {
                    length -= 1
                } else {
                    moves[length - 1] = axisCur * 3 + pow
                }
                return
            }
            if length > 1 && axisCur % 3 == axisLast % 3 && axisCur == moves[length - 2] / 3 {
                let pow = (curMove % 3 + moves[length - 2] % 3 + 1) % 4
                if pow == 3 {
                    moves[length - 2] = moves[length - 1]
                    length -= 1
                } else {
                    moves[length - 2] = axisCur * 3 + pow
                }
                return
            }
            moves[length] = curMove
            length += 1
        }

        var description: String {
            var sb = ""
            let urf = (verbose & Search.INVERSE_SOLUTION) != 0 ? (urfIdx + 3) % 6 : urfIdx
            if urf < 3 {
                for s in 0..<length {
                    if (verbose & Search.USE_SEPARATOR) != 0 && s == depth1 {
                        sb += ".  "
                    }
                    sb += move2str[CubieCube.urfMove[urf][moves[s]]] + " "
                }
            } else {
                if length > 0 {
                    for s in stride(from: length - 1, through: 0, by: -1) {
                        sb += move2str[CubieCube.urfMove[urf][moves[s]]] + " "
                        if (verbose & Search.USE_SEPARATOR) != 0 && s == depth1 {
                            sb += ".  "
                        }
                    }
                }
            }
            if (verbose & Search.APPEND_LENGTH) != 0 {
                sb += "(\(length)f)"
            }
            return sb
        }
    }

    static func toCubieCube(_ f: [Int], _ ccRet: CubieCube) {
        for i in 0..<8 {
            ccRet.ca[i] = 0
        }
        for i in 0..<12 {
            ccRet.ea[i] = 0
        }
        for i in 0..<8 {
            var ori = 0
            while ori < 3 {
                if f[cornerFacelet[i][ori]] == U || f[cornerFacelet[i][ori]] == D {
                    break
                }
                ori += 1
            }
            let col1 = f[cornerFacelet[i][(ori + 1) % 3]]
            let col2 = f[cornerFacelet[i][(ori + 2) % 3]]
            for j in 0..<8 where col1 == cornerFacelet[j][1] / 9 && col2 == cornerFacelet[j][2] / 9 {
                ccRet.ca[i] = (ori % 3) << 3 | j
                break
            }
        }
        for i in 0..<12 {
            for j in 0..<12 {
                if f[edgeFacelet[i][0]] == edgeFacelet[j][0] / 9 &&
                    f[edgeFacelet[i][1]] == edgeFacelet[j][1] / 9 {
                    ccRet.ea[i] = j << 1
                    break
                }
                if f[edgeFacelet[i][0]] == edgeFacelet[j][1] / 9 &&
                    f[edgeFacelet[i][1]] == edgeFacelet[j][0] / 9 {
                    ccRet.ea[i] = j << 1 | 1
                    break
                }
            }
        }
    }

    static func toFaceCube(_ cc: CubieCube) -> String {
        var f = [UInt8](repeating: 0, count: 54)
        let ts = Array("URFDLB".utf8)
        for i in 0..<54 {
            f[i] = ts[i / 9]
        }
        for c in 0..<8 {
            let j = cc.ca[c] & 0x7
            let ori = cc.ca[c] >> 3
            for n in 0..<3 {
                f[cornerFacelet[c][(n + ori) % 3]] = ts[cornerFacelet[j][n] / 9]
            }
        }
        for e in 0..<12 {
            let j = cc.ea[e] >> 1
            let ori = cc.ea[e] & 1
            for n in 0..<2 {
                f[edgeFacelet[e][(n + ori) % 2]] = ts[edgeFacelet[j][n] / 9]
            }
        }
        return String(bytes: f, encoding: .utf8)!
    }

    static func getNParity(_ idx0: Int, _ n: Int) -> Int {
        var idx = idx0
        var p = 0
        if n >= 2 {
            for i in stride(from: n - 2, through: 0, by: -1) {
                p ^= idx % (n - i)
                idx /= (n - i)
            }
        }
        return p & 1
    }

    static func setVal(_ val0: Int, _ val: Int, _ isEdge: Bool) -> Int {
        return isEdge ? (val << 1 | val0 & 1) : (val | val0 & ~7)
    }

    static func getVal(_ val0: Int, _ isEdge: Bool) -> Int {
        return isEdge ? val0 >> 1 : val0 & 7
    }

    static func setNPerm(_ arr: inout [Int], _ idx0: Int, _ n: Int, _ isEdge: Bool) {
        var idx = idx0
        var val: UInt64 = 0xFEDCBA9876543210
        var extract: UInt64 = 0
        if n >= 2 {
            for p in 2...n {
                extract = extract << 4 | UInt64(idx % p)
                idx /= p
            }
            for i in 0..<(n - 1) {
                let v = Int(extract & 0xf) << 2
                extract >>= 4
                arr[i] = setVal(arr[i], Int((val >> UInt64(v)) & 0xf), isEdge)
                let m = (UInt64(1) << UInt64(v)) - 1
                val = (val & m) | ((val >> 4) & ~m)
            }
        }
        arr[n - 1] = setVal(arr[n - 1], Int(val & 0xf), isEdge)
    }

    static func getNPerm(_ arr: [Int], _ n: Int, _ isEdge: Bool) -> Int {
        var idx = 0
        var val: UInt64 = 0xFEDCBA9876543210
        if n >= 2 {
            for i in 0..<(n - 1) {
                let v = getVal(arr[i], isEdge) << 2
                idx = (n - i) * idx + Int((val >> UInt64(v)) & 0xf)
                val &-= 0x1111111111111110 << UInt64(v)
            }
        }
        return idx
    }

    static func getComb(_ arr: [Int], _ mask: Int, _ isEdge: Bool) -> Int {
        let end = arr.count - 1
        var idxC = 0
        var r = 4
        for i in stride(from: end, through: 0, by: -1) {
            let perm = getVal(arr[i], isEdge)
            if (perm & 0xc) == mask {
                idxC += Cnk[i][r]
                r -= 1
            }
        }
        return idxC
    }

    static func setComb(_ arr: inout [Int], _ idxC0: Int, _ mask: Int, _ isEdge: Bool) {
        var idxC = idxC0
        let end = arr.count - 1
        var r = 4
        var fill = end
        for i in stride(from: end, through: 0, by: -1) {
            if idxC >= Cnk[i][r] {
                idxC -= Cnk[i][r]
                r -= 1
                arr[i] = setVal(arr[i], r | mask, isEdge)
            } else {
                if (fill & 0xc) == mask {
                    fill -= 4
                }
                arr[i] = setVal(arr[i], fill, isEdge)
                fill -= 1
            }
        }
    }
}
