# Min2Phase Swift

Min2Phase Swift is a Swift Package Manager port of the Java `cs.min2phase`
Rubik's Cube solver and scrambler. It implements Shuang Chen's two-phase
Rubik's Cube solving algorithm, including cubie coordinates, symmetry-reduced
move/pruning tables, scramble conversion, random cube generation, and cube
state verification.

## What It Provides

- `Search`: solves a cube facelet string and returns a move sequence or an
  error code.
- `Tools`: helper APIs for scramble-to-facelet conversion, random cube
  generation, SuperFlip generation, verification, and pruning table cache
  serialization.
- `JavaRandom`: a Java-compatible random source, useful for reproducing the
  original Java benchmark/test behavior.

The package is a library target named `Min2Phase`.

## Example

```swift
import Min2Phase

let cube = Tools.fromScramble("R U R' U' F2")
let search = Search()

let solution = search.solution(
    cube,
    21,
    100_000,
    0,
    Search.INVERSE_SOLUTION
)

print(solution)
```


## Getting A Move Array For An Unbiased Random Cube

`Tools.randomCube()` samples a cube state directly, so there is no original move
array to recover. To get a move array that produces the same state, solve the
cube and invert the solution.

The package exposes this as `Tools.moveArray(fromCube:)`:

```swift
let cube = Tools.randomCube()

if let moves = Tools.moveArray(fromCube: cube) {
    let regeneratedCube = Tools.fromScramble(moves)
    print(regeneratedCube == cube) // true
}
```

You can also use the lower-level helpers directly:

```swift
let cube = Tools.randomCube()
let solution = Search().solution(cube, 21, 100_000, 0, 0)

let solutionMoves = Tools.moveArray(from: solution)
let scrambleMoves = Tools.inverseMoveArray(solutionMoves)

print(Tools.fromScramble(scrambleMoves) == cube) // true
```

`Tools.moveArray(fromCube:)` returns `nil` if the solver returns an error, such
as an invalid cube state or a probe/depth limit failure.

## Running Tests

From this directory:

```sh
swift test
```

The default test suite runs lightweight correctness tests:

- solved cube verification
- scramble string and move-array conversion
- permutation coordinate round-trips
- seeded random cube validity
- a real solve round-trip

The benchmark tests are compiled during `swift test`, but skipped by default so
normal package checks stay fast.

## Running Benchmark Tests

Benchmark tests are converted from `min2phase-master/test/test.java` and live in
`Tests/Min2PhaseTests/Min2PhaseBenchmarkTests.swift`.

Run all benchmark tests explicitly:

```sh
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests
```

Run one benchmark group:

```sh
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testInitializationBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testCacheSerializationBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testRandomScrambleSolvingBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testMultiThreadRandomSolvingBenchmark
MIN2PHASE_RUN_BENCHMARKS=1 swift test --filter Min2PhaseBenchmarkTests/testSelectedScrambleSolvingBenchmark
```

The random solving benchmarks can be configured with environment variables:

```sh
MIN2PHASE_RUN_BENCHMARKS=1 \
MIN2PHASE_BENCHMARK_SOLVES=100 \
MIN2PHASE_BENCHMARK_MAX_LENGTH=21 \
MIN2PHASE_BENCHMARK_PROBE_MAX=100000 \
MIN2PHASE_BENCHMARK_PROBE_MIN=0 \
MIN2PHASE_BENCHMARK_VERBOSE=0 \
swift test --filter Min2PhaseBenchmarkTests/testRandomScrambleSolvingBenchmark
```

Available benchmark environment variables:

- `MIN2PHASE_BENCHMARK_SOLVES`: number of random cubes to solve, default `1000`.
- `MIN2PHASE_BENCHMARK_MAX_LENGTH`: maximum allowed solution length, default `21`.
- `MIN2PHASE_BENCHMARK_PROBE_MAX`: phase-2 probe limit, default `100000`.
- `MIN2PHASE_BENCHMARK_PROBE_MIN`: minimum probe count before accepting shorter
  alternatives, default `0`.
- `MIN2PHASE_BENCHMARK_VERBOSE`: solver verbose bitmask, default `0`.

Some converted benchmark cases, especially selected 20-depth scrambles and
optimal searches, can take a long time in Swift debug builds. Use smaller random
benchmark counts when doing quick local checks.
