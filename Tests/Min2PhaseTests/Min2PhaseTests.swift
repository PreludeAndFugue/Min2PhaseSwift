import XCTest
@testable import Min2Phase

final class Min2PhaseTests: XCTestCase {
    func testSolvedCubeVerification() {
        let solved = Tools.fromScramble([Move]())
        XCTAssertEqual(solved, "UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB")
        XCTAssertEqual(Tools.verify(solved), 0)
    }

    func testStringAndArrayScrambleConversionMatch() {
        let moves: [Move] = [.r, .u, .rPrime, .uPrime, .f2]
        XCTAssertEqual(Tools.fromScramble(moves), Tools.fromScramble("R U R' U' F2"))
    }

    func testMoveArrayParsingAndInversion() {
        let moves = Tools.moves(from: "R U R' U' F2 . (5f)")
        XCTAssertEqual(moves, [.r, .u, .rPrime, .uPrime, .f2])

        let solved = Tools.fromScramble([Move]())
        XCTAssertEqual(Tools.fromScramble(moves + Tools.inverseMoves(moves)), solved)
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
        let solution = search.solution(cube, options: .inverseSolution)
        XCTAssertFalse(solution.hasPrefix("Error"), solution)
        XCTAssertEqual(Tools.fromScramble(solution), cube)
        XCTAssertEqual(search.probeCount, search.numberOfProbes())
        XCTAssertEqual(search.solutionLength, search.length())
    }

    func testMoveArrayFromCubeGeneratesSameState() {
        let cube = Tools.fromScramble("R U R' U' F2")
        let moves = Tools.moves(fromCube: cube)
        XCTAssertNotNil(moves)
        XCTAssertEqual(Tools.fromScramble(moves ?? []), cube)
    }

    func testSeededRandomCubeIsSolvable() {
        let random = JavaRandom(seed: 42)
        let cube = Tools.randomCube(using: random)
        XCTAssertEqual(Tools.verify(cube), 0)
    }
}
