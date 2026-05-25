import XCTest
@testable import Min2Phase

final class Min2PhaseTests: XCTestCase {
    func testSolvedCubeVerification() {
        let solved = Tools.fromScramble([])
        XCTAssertEqual(solved, "UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB")
        XCTAssertEqual(Tools.verify(solved), 0)
    }

    func testStringAndArrayScrambleConversionMatch() {
        let moves = [Util.Rx1, Util.Ux1, Util.Rx3, Util.Ux3, Util.Fx2]
        XCTAssertEqual(Tools.fromScramble(moves), Tools.fromScramble("R U R' U' F2"))
    }

    func testMoveArrayParsingAndInversion() {
        let moves = Tools.moveArray(from: "R U R' U' F2 . (5f)")
        XCTAssertEqual(moves, [Util.Rx1, Util.Ux1, Util.Rx3, Util.Ux3, Util.Fx2])

        let solved = Tools.fromScramble([])
        XCTAssertEqual(Tools.fromScramble(moves + Tools.inverseMoveArray(moves)), solved)
    }

    func testPermutationCoordinateRoundTrips() {
        var corners = [0, 1, 2, 3, 4, 5, 6, 7]
        var edges = [0, 2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22]
        for idx in stride(from: 0, to: 40320, by: 137) {
            Util.setNPerm(&corners, idx, 8, false)
            XCTAssertEqual(Util.getNPerm(corners, 8, false), idx)
            Util.setNPerm(&edges, idx, 8, true)
            XCTAssertEqual(Util.getNPerm(edges, 8, true), idx)
        }
    }

    func testSelectedScrambleSolvesBackToSameCube() {
        let cube = Tools.fromScramble("R U R' U' F2")
        let search = Search()
        let solution = search.solution(cube, 21, 100_000, 0, Search.INVERSE_SOLUTION)
        XCTAssertFalse(solution.hasPrefix("Error"), solution)
        XCTAssertEqual(Tools.fromScramble(solution), cube)
    }

    func testMoveArrayFromCubeGeneratesSameState() {
        let cube = Tools.fromScramble("R U R' U' F2")
        let moves = Tools.moveArray(fromCube: cube, maxDepth: 21, probeMax: 100_000)
        XCTAssertNotNil(moves)
        XCTAssertEqual(Tools.fromScramble(moves ?? []), cube)
    }

    func testSeededRandomCubeIsSolvable() {
        let random = JavaRandom(seed: 42)
        let cube = Tools.randomCube(random)
        XCTAssertEqual(Tools.verify(cube), 0)
    }
}
