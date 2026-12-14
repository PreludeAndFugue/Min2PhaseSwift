# Min2Phase Swift

Min2Phase Swift is a 3x3 Rubik's Cube solver and scrambler. It ports Shuang Chen's
Java `cs.min2phase` implementation of Herbert Kociemba's two-phase algorithm.
Use it to solve a cube, generate a scramble from a uniformly sampled cube
state, or convert between move sequences and facelet strings.

## Installation

The package requires Swift 5.9 or later and provides the `Min2Phase` library
product. It has no external dependencies.

In Xcode, add the GitHub repository as a package dependency and select the
`Min2Phase` product for your target. Use a branch requirement until the repo has
a version tag.

For a Swift package, add this entry to the `dependencies` array in
`Package.swift`. Replace `YOUR-ACCOUNT` and `your-repository` with the GitHub
account and repository name, and use the published branch name in place of
`master` if it differs.

```swift
.package(url: "https://github.com/YOUR-ACCOUNT/your-repository.git", branch: "master")
```

Add the product to the `dependencies` array of the target that imports it.
Use the same repository name for the `package` argument.

```swift
.product(name: "Min2Phase", package: "your-repository")
```

## Solve a Cube

```swift
import Min2Phase

let cube = Tools.fromScramble("R U R' U' F2")
let solution = Search().solution(cube)

if solution.hasPrefix("Error") {
    print("Solve failed: \(solution)")
} else {
    let moves: [Move] = Tools.moves(from: solution)
    print(moves.map(\.notation).joined(separator: " "))
}
```

`Search.solution(_:)` returns the moves that take the input cube back to solved,
or an `Error N` string if the search fails. Pass `options: .inverseSolution` to
get a sequence that takes the solved cube to the input state.

Facelet strings contain 54 characters, nine per face, in `U R F D L B` order
(up, right, front, down, left, back). `Tools.verify(_:)` returns `0` for a
solvable state.

## Generate a Move Array for a Random Cube

`Tools.randomCube()` samples a solvable state uniformly. `Tools.moves(fromCube:)`
solves that state and inverts the solution to produce a scramble from solved.
The returned array represents the sampled state, and its length can vary.

`Tools.moves(fromCube:)` returns `nil` for an invalid state or if the search
cannot find a solution within the configured limits.

```swift
import Min2Phase

let cube = Tools.randomCube()

if let moves = Tools.moves(fromCube: cube) {
    let scramble = moves.map(\.notation).joined(separator: " ")
    print(scramble)
    assert(Tools.fromScramble(moves) == cube)
}
```

You can also solve and invert the sequence explicitly with `Tools.inverseMoves(_:)`.

```swift
import Min2Phase

let cube = Tools.randomCube()
let solution = Search().solution(cube)

if !solution.hasPrefix("Error") {
    let solutionMoves = Tools.moves(from: solution)
    let scrambleMoves = Tools.inverseMoves(solutionMoves)
    assert(Tools.fromScramble(scrambleMoves) == cube)
}
```

To use the original min2phase integer encoding, call `Tools.moveArray(from:)`
for notation or `Tools.moveArray(fromCube:)` for a facelet string.

```swift
import Min2Phase

let integerMoves = Tools.moveArray(from: "R U R' U'")
let cube = Tools.fromScramble(integerMoves)
```

## Running Tests

From the repository root, run the correctness tests.

```sh
swift test
```

The suite checks facelet validation, scramble conversion, seeded random states,
and solve round trips. Benchmarks are opt-in.

## Running Benchmark Tests

The [benchmark suite](Tests/Min2PhaseTests/Min2PhaseBenchmarkTests.swift) ports
the upstream Java benchmarks for initialization, cache serialization, and solving.

To run all benchmarks, enable them and filter the suite.

```sh
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests
```

To run one benchmark, select its test name.

```sh
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testInitializationBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testCacheSerializationBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testRandomScrambleSolvingBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testMultiThreadRandomSolvingBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testSelectedScrambleSolvingBenchmark
```

For a shorter run of the random solving benchmark, set the sample count.

```sh
MIN2PHASE_RUN_BENCHMARKS=1 \
MIN2PHASE_BENCHMARK_SOLVES=10 \
swift test --filter Min2PhaseBenchmarkTests/testRandomScrambleSolvingBenchmark
```

The random solving benchmarks accept these environment variables.

- `MIN2PHASE_BENCHMARK_SOLVES`: number of random cubes to solve, default `1000`.
- `MIN2PHASE_BENCHMARK_MAX_LENGTH`: maximum allowed solution length, default `21`.
- `MIN2PHASE_BENCHMARK_PROBE_MAX`: phase-2 probe limit, default `100000`.
- `MIN2PHASE_BENCHMARK_PROBE_MIN`: minimum probe count before accepting shorter
  alternatives, default `0`.
- `MIN2PHASE_BENCHMARK_VERBOSE`: solver verbose bitmask, default `0`.

Some converted benchmark cases, especially selected 20-depth scrambles and
optimal searches, can take a long time in Swift debug builds. Use smaller random
benchmark counts when doing quick local checks.

## Upstream

The original Java implementation is by Shuang Chen. Its README records the
upstream copyright and license notices. [Java min2phase](https://github.com/cs0x7f/min2phase#license-gplv3)
