import Foundation

@available(macOS 10.15, *)
public struct ConcurrentOps {

    public static var useConcurrency = true
    public static var minTaskSize = 10_000

    // MARK: - Parallel column map

    /// Apply a transform to multiple columns in parallel using TaskGroup.
    /// Each column gets its own task.
    public static func parallelMapColumns<T>(
        _ columns: [String: [T]],
        transform: @escaping (String, [T]) -> (String, [T])
    ) async -> [String: [T]] {
        var result: [String: [T]] = [:]
        await withTaskGroup(of: (String, [T]).self) { group in
            for (name, values) in columns {
                group.addTask {
                    transform(name, values)
                }
            }
            for await (name, resultValues) in group {
                result[name] = resultValues
            }
        }
        return result
    }

    /// Parallel reduce across chunks of a single array.
    /// Splits into N chunks, reduces each concurrently, combines.
    public static func parallelSum(_ values: [Double], chunks: Int? = nil) async -> Double {
        let n = values.count
        let numChunks = chunks ?? Swift.max(1, n / minTaskSize)
        let chunkSize = Swift.max(1, n / numChunks)

        return await withTaskGroup(of: Double.self) { group in
            for c in 0..<numChunks {
                let start = c * chunkSize
                let end = c == numChunks - 1 ? n : (c + 1) * chunkSize
                group.addTask {
                    values[start..<end].reduce(0, +)
                }
            }
            var total = 0.0
            for await chunkSum in group { total += chunkSum }
            return total
        }
    }

    public static func parallelMean(_ values: [Double], chunks: Int? = nil) async -> Double {
        let s = await parallelSum(values, chunks: chunks)
        return s / Double(values.count)
    }

    // MARK: - Parallel element-wise operations

    /// Parallel element-wise operation on two arrays, chunked.
    public static func parallelElementOp(
        _ a: [Double], _ b: [Double], op: @escaping (Double, Double) -> Double,
        chunks: Int? = nil
    ) async -> [Double] {
        let n = a.count
        let numChunks = chunks ?? Swift.max(1, n / minTaskSize)
        let chunkSize = Swift.max(1, n / numChunks)

        return await withTaskGroup(of: [(Int, Double)].self) { group in
            for c in 0..<numChunks {
                let start = c * chunkSize
                let end = c == numChunks - 1 ? n : (c + 1) * chunkSize
                group.addTask {
                    var chunkResult: [(Int, Double)] = []
                    for i in start..<end {
                        chunkResult.append((i, op(a[i], b[i])))
                    }
                    return chunkResult
                }
            }
            var result = [Double](repeating: 0, count: n)
            for await chunk in group {
                for (i, val) in chunk { result[i] = val }
            }
            return result
        }
    }

    // MARK: - Parallel GroupBy operations

    /// Process group partitions in parallel.
    /// Takes a dict of group keys → row indices, applies operation to each group concurrently.
    public static func parallelGroupBy(
        _ groups: [String: [Int]],
        operation: @escaping (String, [Int]) -> (String, Double)
    ) async -> [String: Double] {
        var result: [String: Double] = [:]
        await withTaskGroup(of: (String, Double).self) { group in
            for (key, indices) in groups {
                group.addTask {
                    operation(key, indices)
                }
            }
            for await (key, value) in group {
                result[key] = value
            }
        }
        return result
    }

    // MARK: - Parallel filter / mask application

    /// Apply a mask to multiple columns in parallel.
    public static func parallelFilter(
        _ columns: [String: ([Double], [Bool])],
        mask: [Bool]
    ) async -> [String: ([Double], [Bool])] {
        var result: [String: ([Double], [Bool])] = [:]
        await withTaskGroup(of: (String, [Double], [Bool]).self) { group in
            for (name, (values, validity)) in columns {
                let m = mask
                group.addTask {
                    var newVals: [Double] = []
                    var newValidity: [Bool] = []
                    for i in 0..<values.count where m[i] {
                        newVals.append(values[i])
                        newValidity.append(validity[i])
                    }
                    return (name, newVals, newValidity)
                }
            }
            for await (name, vals, validity) in group {
                result[name] = (vals, validity)
            }
        }
        return result
    }

    // MARK: - Parallel sort (concurrent sort of independent column chunks, merge)

    /// Concurrently sort chunks of an array, then merge.
    public static func parallelSort(_ values: [Double], ascending: Bool = true, chunks: Int? = nil) async -> [Double] {
        let n = values.count
        let numChunks = chunks ?? Swift.max(1, n / minTaskSize)
        let chunkSize = Swift.max(1, n / numChunks)

        let sortedChunks: [[Double]] = await withTaskGroup(of: (Int, [Double]).self) { group in
            for c in 0..<numChunks {
                let start = c * chunkSize
                let end = c == numChunks - 1 ? n : (c + 1) * chunkSize
                group.addTask {
                    var chunk = Array(values[start..<end])
                    ascending ? chunk.sort() : chunk.sort(by: >)
                    return (c, chunk)
                }
            }
            var chunks: [(Int, [Double])] = []
            for await chunk in group { chunks.append(chunk) }
            return chunks.sorted(by: { $0.0 < $1.0 }).map { $0.1 }
        }

        return mergeSortedArrays(sortedChunks, ascending: ascending)
    }

    private static func mergeSortedArrays(_ arrays: [[Double]], ascending: Bool) -> [Double] {
        guard !arrays.isEmpty else { return [] }
        var result = arrays[0]
        for i in 1..<arrays.count {
            result = mergeTwo(result, arrays[i], ascending: ascending)
        }
        return result
    }

    private static func mergeTwo(_ a: [Double], _ b: [Double], ascending: Bool) -> [Double] {
        var result: [Double] = []
        var i = 0, j = 0
        while i < a.count, j < b.count {
            if ascending ? a[i] <= b[j] : a[i] >= b[j] {
                result.append(a[i]); i += 1
            } else {
                result.append(b[j]); j += 1
            }
        }
        result.append(contentsOf: a[i...])
        result.append(contentsOf: b[j...])
        return result
    }
}
