import Foundation

// MARK: - Random number generator

private struct SimpleRNG {
    private var state: UInt64

    init(seed: Int) {
        state = UInt64(bitPattern: Int64(seed))
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }

    mutating func nextInt(in range: Range<Int>) -> Int {
        let count = UInt64(range.upperBound - range.lowerBound)
        guard count > 0 else { return range.lowerBound }
        return Int(next() % count) + range.lowerBound
    }

    mutating func nextDouble() -> Double {
        return Double(next()) / Double(UInt64.max)
    }
}

// MARK: - DataFrame.sample

extension DataFrame {
    public func sample(n: Int? = nil, frac: Double? = nil, replace: Bool = false, seed: Int? = nil) -> DataFrame {
        let sampleSize: Int
        if let n = n {
            precondition(n >= 0, "Sample size n must be non-negative")
            sampleSize = n
        } else if let frac = frac {
            precondition(frac >= 0.0 && frac <= 1.0, "frac must be between 0 and 1")
            sampleSize = Int(Double(rowCount) * frac)
        } else {
            sampleSize = 1
        }

        guard sampleSize > 0, rowCount > 0 else {
            return DataFrame(cols: _columnOrder.map { ($0, AnySeries.fromScalars([], name: $0)) }, index: Index([String]()))
        }

        var rng: SimpleRNG
        if let seed = seed {
            rng = SimpleRNG(seed: seed)
        } else {
            rng = SimpleRNG(seed: Int(arc4random()))
        }

        var sampledPositions: [Int] = []
        if replace {
            for _ in 0..<sampleSize {
                sampledPositions.append(rng.nextInt(in: 0..<rowCount))
            }
        } else {
            let maxSample = Swift.min(sampleSize, rowCount)
            var pool = Array(0..<rowCount)
            for i in 0..<maxSample {
                let j = rng.nextInt(in: i..<rowCount)
                pool.swapAt(i, j)
            }
            sampledPositions = Array(pool[0..<maxSample])
        }

        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            if let col = _columns[name] {
                cols.append((name, col.take(sampledPositions)))
            }
        }
        let newLabels = sampledPositions.map { index.label(at: $0) }
        return DataFrame(cols: cols, index: Index(newLabels))
    }
}

// MARK: - Series.sample

extension Series {
    public func sample(n: Int? = nil, frac: Double? = nil, replace: Bool = false, seed: Int? = nil) -> Series<T> {
        let sampleSize: Int
        if let n = n {
            precondition(n >= 0, "Sample size n must be non-negative")
            sampleSize = n
        } else if let frac = frac {
            precondition(frac >= 0.0 && frac <= 1.0, "frac must be between 0 and 1")
            sampleSize = Int(Double(count) * frac)
        } else {
            sampleSize = 1
        }

        guard sampleSize > 0, count > 0 else {
            return Series([], name: name)
        }

        var rng: SimpleRNG
        if let seed = seed {
            rng = SimpleRNG(seed: seed)
        } else {
            rng = SimpleRNG(seed: Int(arc4random()))
        }

        var sampledPositions: [Int] = []
        if replace {
            for _ in 0..<sampleSize {
                sampledPositions.append(rng.nextInt(in: 0..<count))
            }
        } else {
            let maxSample = Swift.min(sampleSize, count)
            var pool = Array(0..<count)
            for i in 0..<maxSample {
                let j = rng.nextInt(in: i..<count)
                pool.swapAt(i, j)
            }
            sampledPositions = Array(pool[0..<maxSample])
        }

        let allScalars = scalars
        let selectedScalars = sampledPositions.map { allScalars[$0] }
        let newLabels = sampledPositions.map { index.label(at: $0) }
        return Series(storage: AnySeries.fromScalars(selectedScalars, name: name), index: Index(newLabels))
    }
}
