import Foundation
import XCTest
@testable import Min2Phase

final class Min2PhaseBenchmarkTests: XCTestCase {
    private static var cumNProbe: Int64 = 0
    private static var maxNProbe: Int64 = 0
    private static let probesPerNext: Int64 = 1

    private func requireBenchmarksEnabled() throws {
        try XCTSkipUnless(
            ProcessInfo.processInfo.environment["MIN2PHASE_RUN_BENCHMARKS"] == "1",
            "Set MIN2PHASE_RUN_BENCHMARKS=1 to run the converted Java benchmark tests."
        )
    }

    func testInitializationBenchmark() throws {
        try requireBenchmarksEnabled()

        let start = DispatchTime.now().uptimeNanoseconds
        Search.initialize()
        print("Initialization Time: \(elapsedNanoseconds(since: start)) ns")
    }

    func testCacheSerializationBenchmark() throws {
        try requireBenchmarksEnabled()

        let writeStart = DispatchTime.now().uptimeNanoseconds
        let data = Tools.saveToData()
        print("Cache Save Time: \(elapsedNanoseconds(since: writeStart)) ns")
        print("Cache Size: \(data.count) bytes")

        let readStart = DispatchTime.now().uptimeNanoseconds
        try Tools.initFrom(data)
        print("Cache Read Time: \(elapsedNanoseconds(since: readStart)) ns")
    }

    func testSelectedScrambleSolvingBenchmark() throws {
        try requireBenchmarksEnabled()

        Search.initialize()
        let search = Search()
        selectedScrambleSolvingTest(isOptimal: true, search: search, maxDepth: 13)
        selectedScrambleSolvingTest(isOptimal: false, search: search, maxDepth: 14)

        print("SuperFlip: ", terminator: "")
        let start = DispatchTime.now().uptimeNanoseconds
        var solution = search.solution(Tools.superFlip(), 20, 1_000_000_000, 0, 0)
        while solution.hasPrefix("Error") || search.length() > 20 {
            if solution.hasPrefix("Error") && !solution.hasPrefix("Error 8") {
                XCTFail("Cannot find the optimal solution: \(solution)")
                return
            }
            solution = search.next(100_000, 0, 0)
        }
        print("OK:\n\(solution)\nTime: \(milliseconds(since: start)) ms.")

        print("20-Depth: ", terminator: "")
        let depth20 = [
            "B2 L  B2 R' F' U' B' L  D' F' L  U  L2 B2 L' D2 B2 D2 R2 B2",
            "R  U2 R  D2 R2 B2 L' D' B' F  U  B' R' U2 L' D  R2 F' U2 L2",
            "D2 R2 F2 D2 F2 D2 R' F2 D' L2 R  B  L' F  U  R' B  F2 R2 F'",
            "D' F' U  B2 R2 F  R' U2 B' L  D  F  R  D2 R2 L2 D' R2 F2 D'",
            "U2 R2 F2 D' U  F2 U2 B  U  B' R  U' F  L  B  R' F  L2 D' B ",
            "D  B2 D' B2 R2 D' R2 U  L  R' D  B' D  R  F' D2 R2 U' F' R ",
            "B  D' L' F' L  F  B  U' D2 F' R2 B' U  F2 R' L  U2 R2 F2 B2",
            "U2 L' U2 F2 L' R  D2 L2 B' D2 L  F' R' U' L  U2 F' D' R  B ",
            "F' L  B2 R  U' B' L  U2 D' F  L' R2 U2 D2 B2 R2 D  R2 L2 F2",
            "U2 R2 D2 B  U2 B' F  D' B' R' D  U2 B2 F2 R' D' B  U' F' R2"
        ]
        let depthStart = DispatchTime.now().uptimeNanoseconds
        for scramble in depth20 {
            let cube = Tools.fromScramble(scramble)
            solution = search.solution(cube, 20, 100_000, 0, Search.INVERSE_SOLUTION)
            XCTAssertEqual(Tools.fromScramble(solution), cube)
        }
        print("OK, Random \(depth20.count) Cube(s) Solved. AvgTime: \(milliseconds(since: depthStart) / Double(depth20.count)) ms.")
    }

    func testRandomScrambleSolvingBenchmark() throws {
        try requireBenchmarksEnabled()

        Search.initialize()
        let result = randomScrambleSolving(
            nSolves: benchmarkInt("MIN2PHASE_BENCHMARK_SOLVES", defaultValue: 1000),
            maxLength: benchmarkInt("MIN2PHASE_BENCHMARK_MAX_LENGTH", defaultValue: 21),
            probeMax: benchmarkInt("MIN2PHASE_BENCHMARK_PROBE_MAX", defaultValue: 100_000),
            probeMin: benchmarkInt("MIN2PHASE_BENCHMARK_PROBE_MIN", defaultValue: 0),
            verbose: benchmarkInt("MIN2PHASE_BENCHMARK_VERBOSE", defaultValue: 0)
        )
        print(result.report)
    }

    func testMultiThreadRandomSolvingBenchmark() throws {
        try requireBenchmarksEnabled()

        Search.initialize()
        let nSolves = benchmarkInt("MIN2PHASE_BENCHMARK_SOLVES", defaultValue: 1000)
        let result = multiThreadRandomSolving(
            nThreads: ProcessInfo.processInfo.activeProcessorCount,
            nSolves: nSolves,
            maxLength: benchmarkInt("MIN2PHASE_BENCHMARK_MAX_LENGTH", defaultValue: 21),
            probeMax: benchmarkInt("MIN2PHASE_BENCHMARK_PROBE_MAX", defaultValue: 100_000),
            probeMin: benchmarkInt("MIN2PHASE_BENCHMARK_PROBE_MIN", defaultValue: 0),
            verbose: benchmarkInt("MIN2PHASE_BENCHMARK_VERBOSE", defaultValue: 0)
        )
        print(result.report)
    }

    @discardableResult
    private func testOptimal(maxl: Int, length: Int, arr: inout [Int], lastMove: Int, search: Search, verbose: Int) -> Int {
        if maxl == 0 {
            let cube = Tools.fromScramble(arr)
            var solution = search.solution(cube, 100, 0, 0, verbose | Search.INVERSE_SOLUTION)
            var nProbe: Int64 = 0
            while solution.hasPrefix("Error") || search.length() > length {
                if solution.hasPrefix("Error") && !solution.hasPrefix("Error 8") {
                    XCTFail("Cannot find the optimal solution: \(solution)\n\(cube)")
                    return 0
                }
                solution = search.next(Self.probesPerNext, 0, verbose | Search.INVERSE_SOLUTION)
                nProbe += search.numberOfProbes()
            }
            Self.maxNProbe = max(Self.maxNProbe, nProbe)
            Self.cumNProbe += nProbe
            XCTAssertEqual(Tools.fromScramble(solution), cube)
            return 1
        }

        var ret = 0
        for axis in stride(from: 0, to: 18, by: 3) where axis != lastMove && axis != lastMove - 9 {
            for power in 0..<3 {
                arr[length] = axis + power
                ret += testOptimal(maxl: maxl - 1, length: length + 1, arr: &arr, lastMove: axis, search: search, verbose: verbose)
            }
        }
        return ret
    }

    private func testRandomOptimal(length: Int, search: Search, random: JavaRandom, verbose: Int) {
        var arr = Array(repeating: 0, count: length)
        for i in 0..<length {
            var axis: Int
            repeat {
                axis = random.nextInt(6) * 3
            } while i != 0 && (axis == arr[i - 1] / 3 * 3 || axis == arr[i - 1] / 3 * 3 - 9)
            arr[i] = axis + random.nextInt(3)
        }

        let cube = Tools.fromScramble(arr)
        var solution = search.solution(cube, 100, 0, 0, verbose | Search.INVERSE_SOLUTION)
        var nProbe: Int64 = 0
        while solution.hasPrefix("Error") || search.length() > length {
            if solution.hasPrefix("Error") && !solution.hasPrefix("Error 8") {
                XCTFail("Cannot find the optimal solution: \(solution)\n\(cube)")
                return
            }
            solution = search.next(Self.probesPerNext, 0, verbose | Search.INVERSE_SOLUTION)
            nProbe += search.numberOfProbes()
        }
        Self.maxNProbe = max(Self.maxNProbe, nProbe)
        Self.cumNProbe += nProbe
        XCTAssertEqual(Tools.fromScramble(solution), cube)
    }

    private func selectedScrambleSolvingTest(isOptimal: Bool, search: Search, maxDepth: Int) {
        print(isOptimal
            ? "========== Selected Scramble Solving Test (Optimal Solver) =========="
            : "========== Selected Scramble Solving Test (Two-phase Solver) ==========")
        let identityCube = Tools.fromScramble([Move]())
        print("IdCube Test: \"\(search.solution(identityCube, 21, 100_000, 0, Search.OPTIMAL_SOLUTION))\"")

        let maxOptAll = 3
        if maxOptAll > 0 {
            for length in 1...maxOptAll {
                let start = DispatchTime.now().uptimeNanoseconds
                Self.cumNProbe = 0
                Self.maxNProbe = 0
                var arr = Array(repeating: 0, count: length)
                let count = testOptimal(
                    maxl: length,
                    length: 0,
                    arr: &arr,
                    lastMove: -1,
                    search: search,
                    verbose: isOptimal ? Search.OPTIMAL_SOLUTION : 0
                )
                print("\(length)-Move: OK, All \(count) Cube(s) Solved Optimally. AvgTime: \(milliseconds(since: start) / Double(max(count, 1))) ms. TotP: \(Self.cumNProbe). MaxP: \(Self.maxNProbe)")
            }
        }

        let maxTestTimeNanos: UInt64 = 100_000_000
        if maxDepth > maxOptAll {
            for length in (maxOptAll + 1)...maxDepth {
                let gen0 = JavaRandom(seed: 42)
                let gen = JavaRandom(seed: 0)
                let start = DispatchTime.now().uptimeNanoseconds
                var count = 0
                Self.cumNProbe = 0
                Self.maxNProbe = 0
                while DispatchTime.now().uptimeNanoseconds - start < maxTestTimeNanos {
                    gen.setSeed(gen0.nextLong())
                    testRandomOptimal(length: length, search: search, random: gen, verbose: isOptimal ? Search.OPTIMAL_SOLUTION : 0)
                    count += 1
                }
                print("\(length)-Move: OK, All \(count) Cube(s) Solved Optimally. AvgTime: \(milliseconds(since: start) / Double(max(count, 1))) ms. TotP: \(Self.cumNProbe). MaxP: \(Self.maxNProbe)")
            }
        }
    }

    private func randomScrambleSolving(nSolves: Int, maxLength: Int, probeMax: Int, probeMin: Int, verbose: Int) -> BenchmarkStats {
        let search = Search()
        let random = JavaRandom(seed: 42)
        var stats = BenchmarkStats(sampleCount: nSolves)

        for _ in 0..<nSolves {
            let cube = Tools.randomCube(random)
            let start = DispatchTime.now().uptimeNanoseconds
            let solution = search.solution(cube, maxLength, Int64(probeMax), Int64(probeMin), verbose | Search.INVERSE_SOLUTION)
            let elapsed = elapsedNanoseconds(since: start)
            XCTAssertFalse(solution.hasPrefix("Error"), solution)
            XCTAssertEqual(Tools.fromScramble(solution), cube)
            stats.record(length: search.length(), nanoseconds: elapsed, probes: search.numberOfProbes())
        }
        return stats
    }

    private func multiThreadRandomSolving(nThreads: Int, nSolves: Int, maxLength: Int, probeMax: Int, probeMin: Int, verbose: Int) -> BenchmarkStats {
        let random = JavaRandom(seed: 42)
        let cubes = (0..<nSolves).map { _ in Tools.randomCube(random) }
        var results = Array(repeating: SolveResult(length: 0, nanoseconds: 0, probes: 0, valid: false), count: nSolves)
        let resultLock = NSLock()
        let indexLock = NSLock()
        var nextIndex = 0

        DispatchQueue.concurrentPerform(iterations: nThreads) { _ in
            let search = Search()
            while true {
                indexLock.lock()
                let index = nextIndex
                nextIndex += 1
                indexLock.unlock()

                if index >= nSolves {
                    return
                }

                let cube = cubes[index]
                let start = DispatchTime.now().uptimeNanoseconds
                let solution = search.solution(cube, maxLength, Int64(probeMax), Int64(probeMin), verbose | Search.INVERSE_SOLUTION)
                let elapsed = elapsedNanoseconds(since: start)
                let valid = !solution.hasPrefix("Error") && Tools.fromScramble(solution) == cube

                resultLock.lock()
                results[index] = SolveResult(length: search.length(), nanoseconds: elapsed, probes: search.numberOfProbes(), valid: valid)
                resultLock.unlock()
            }
        }

        var stats = BenchmarkStats(sampleCount: nSolves)
        for result in results {
            XCTAssertTrue(result.valid)
            stats.record(length: result.length, nanoseconds: result.nanoseconds, probes: result.probes)
        }
        return stats
    }

    private func benchmarkInt(_ key: String, defaultValue: Int) -> Int {
        ProcessInfo.processInfo.environment[key].flatMap(Int.init) ?? defaultValue
    }
}

private struct SolveResult {
    let length: Int
    let nanoseconds: UInt64
    let probes: Int64
    let valid: Bool
}

private struct BenchmarkStats {
    let sampleCount: Int
    private(set) var minTime: UInt64 = UInt64.max
    private(set) var maxTime: UInt64 = 0
    private(set) var totalTime: UInt64 = 0
    private(set) var totalLength = 0
    private(set) var totalProbes: Int64 = 0
    private(set) var lengthDistribution = Array(repeating: 0, count: 30)
    private(set) var timeList = [UInt64]()

    mutating func record(length: Int, nanoseconds: UInt64, probes: Int64) {
        minTime = min(minTime, nanoseconds)
        maxTime = max(maxTime, nanoseconds)
        totalTime += nanoseconds
        totalLength += length
        totalProbes += probes
        if length >= lengthDistribution.count {
            lengthDistribution.append(contentsOf: Array(repeating: 0, count: length - lengthDistribution.count + 1))
        }
        lengthDistribution[length] += 1
        timeList.append(nanoseconds)
    }

    var report: String {
        let count = max(sampleCount, 1)
        let sortedTimes = timeList.sorted()
        func percentile(_ fraction: Double) -> Double {
            guard !sortedTimes.isEmpty else { return 0 }
            let index = min(Int(Double(sortedTimes.count) * fraction), sortedTimes.count - 1)
            return Double(sortedTimes[index]) / 1_000_000
        }
        let distribution = lengthDistribution.enumerated()
            .filter { $0.element != 0 }
            .map { String(format: "%2d: %d", $0.offset, $0.element) }
            .joined(separator: "\n")

        return String(
            format: """

            AvgT: %6.3f ms
            MaxT: %8.3f ms
            MinT: %6.3f ms
            L50T: %6.3f ms
            L75T: %6.3f ms
            L90T: %6.3f ms
            L95T: %6.3f ms
            L99T: %6.3f ms
            AvgL: %6.3f
            AvgP: %6.3f
            \(sampleCount) Random Cube(s) Solved
            Length Distribution:
            \(distribution)
            """,
            Double(totalTime) / 1_000_000 / Double(count),
            Double(maxTime) / 1_000_000,
            Double(minTime == UInt64.max ? 0 : minTime) / 1_000_000,
            percentile(0.50),
            percentile(0.75),
            percentile(0.90),
            percentile(0.95),
            percentile(0.99),
            Double(totalLength) / Double(count),
            Double(totalProbes) / Double(count)
        )
    }
}

private func elapsedNanoseconds(since start: UInt64) -> UInt64 {
    DispatchTime.now().uptimeNanoseconds - start
}

private func milliseconds(since start: UInt64) -> Double {
    Double(elapsedNanoseconds(since: start)) / 1_000_000
}
