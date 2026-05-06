import Foundation
import Metal

public final class MetalBackend {
    public static let shared = MetalBackend()

    let device: MTLDevice?
    let commandQueue: MTLCommandQueue?
    private var pipelineCache: [String: MTLComputePipelineState] = [:]

    public var isAvailable: Bool { device != nil }

    private init() {
        device = MTLCreateSystemDefaultDevice()
        commandQueue = device?.makeCommandQueue()
    }

    static let shaderSource = """
    #include <metal_stdlib>
    using namespace metal;

    kernel void elementAdd(device const float *a, device const float *b, device float *result, uint idx [[thread_position_in_grid]]) {
        result[idx] = a[idx] + b[idx];
    }

    kernel void elementSubtract(device const float *a, device const float *b, device float *result, uint idx [[thread_position_in_grid]]) {
        result[idx] = a[idx] - b[idx];
    }

    kernel void elementMultiply(device const float *a, device const float *b, device float *result, uint idx [[thread_position_in_grid]]) {
        result[idx] = a[idx] * b[idx];
    }

    kernel void elementDivide(device const float *a, device const float *b, device float *result, uint idx [[thread_position_in_grid]]) {
        result[idx] = a[idx] / b[idx];
    }

    kernel void scalarAdd(device const float *a, constant float &scalar, device float *result, uint idx [[thread_position_in_grid]]) {
        result[idx] = a[idx] + scalar;
    }

    kernel void scalarMultiply(device const float *a, constant float &scalar, device float *result, uint idx [[thread_position_in_grid]]) {
        result[idx] = a[idx] * scalar;
    }

    kernel void greaterThan(device const float *a, constant float &threshold, device int *result, uint idx [[thread_position_in_grid]]) {
        result[idx] = a[idx] > threshold ? 1 : 0;
    }

    """

    private func getPipeline(named name: String) -> MTLComputePipelineState? {
        if let cached = pipelineCache[name] { return cached }
        guard let device = device else { return nil }
        do {
            let library = try device.makeLibrary(source: MetalBackend.shaderSource, options: nil)
            if let function = library.makeFunction(name: name) {
                let pipeline = try device.makeComputePipelineState(function: function)
                pipelineCache[name] = pipeline
                return pipeline
            }
        } catch {
            print("[MetalBackend] Shader compilation failed for \(name): \(error)")
        }
        return nil
    }

    // MARK: - Dispatch helpers

    private func runElementWise(name: String, a: [Float], b: [Float]) -> [Float]? {
        guard let device = device, let queue = commandQueue else { return nil }
        guard let pipeline = getPipeline(named: name) else { return nil }
        let n = a.count
        guard let bufA = device.makeBuffer(bytes: a, length: n * 4, options: []),
              let bufB = device.makeBuffer(bytes: b, length: n * 4, options: []),
              let bufR = device.makeBuffer(length: n * 4, options: []) else { return nil }

        guard let cmdBuf = queue.makeCommandBuffer(),
              let encoder = cmdBuf.makeComputeCommandEncoder() else { return nil }
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(bufA, offset: 0, index: 0)
        encoder.setBuffer(bufB, offset: 0, index: 1)
        encoder.setBuffer(bufR, offset: 0, index: 2)

        let maxThreads = pipeline.maxTotalThreadsPerThreadgroup
        let threads = min(maxThreads, n)
        encoder.dispatchThreads(MTLSizeMake(n, 1, 1), threadsPerThreadgroup: MTLSizeMake(threads, 1, 1))
        encoder.endEncoding()
        cmdBuf.commit()
        cmdBuf.waitUntilCompleted()

        let result = [Float](unsafeUninitializedCapacity: n) { ptr, count in
            memcpy(ptr.baseAddress!, bufR.contents(), n * 4)
            count = n
        }
        return result
    }

    private func runScalarOp(name: String, a: [Float], scalar: Float) -> [Float]? {
        guard let device = device, let queue = commandQueue else { return nil }
        guard let pipeline = getPipeline(named: name) else { return nil }
        let n = a.count
        var s = scalar
        guard let bufA = device.makeBuffer(bytes: a, length: n * 4, options: []),
              let bufR = device.makeBuffer(length: n * 4, options: []) else { return nil }

        guard let cmdBuf = queue.makeCommandBuffer(),
              let encoder = cmdBuf.makeComputeCommandEncoder() else { return nil }
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(bufA, offset: 0, index: 0)
        encoder.setBytes(&s, length: 4, index: 1)
        encoder.setBuffer(bufR, offset: 0, index: 2)

        let maxThreads = pipeline.maxTotalThreadsPerThreadgroup
        let threads = min(maxThreads, n)
        encoder.dispatchThreads(MTLSizeMake(n, 1, 1), threadsPerThreadgroup: MTLSizeMake(threads, 1, 1))
        encoder.endEncoding()
        cmdBuf.commit()
        cmdBuf.waitUntilCompleted()

        let result = [Float](unsafeUninitializedCapacity: n) { ptr, count in
            memcpy(ptr.baseAddress!, bufR.contents(), n * 4)
            count = n
        }
        return result
    }

    // MARK: - Public API

    public func elementAdd(_ a: [Float], _ b: [Float]) -> [Float]? {
        runElementWise(name: "elementAdd", a: a, b: b)
    }

    public func elementSubtract(_ a: [Float], _ b: [Float]) -> [Float]? {
        runElementWise(name: "elementSubtract", a: a, b: b)
    }

    public func elementMultiply(_ a: [Float], _ b: [Float]) -> [Float]? {
        runElementWise(name: "elementMultiply", a: a, b: b)
    }

    public func elementDivide(_ a: [Float], _ b: [Float]) -> [Float]? {
        runElementWise(name: "elementDivide", a: a, b: b)
    }

    public func scalarAdd(_ a: [Float], scalar: Float) -> [Float]? {
        runScalarOp(name: "scalarAdd", a: a, scalar: scalar)
    }

    public func scalarMultiply(_ a: [Float], scalar: Float) -> [Float]? {
        runScalarOp(name: "scalarMultiply", a: a, scalar: scalar)
    }

    public func greaterThan(_ a: [Float], threshold: Float) -> [Bool]? {
        guard let device = device, let queue = commandQueue else { return nil }
        guard let pipeline = getPipeline(named: "greaterThan") else { return nil }
        let n = a.count
        var t = threshold
        guard let bufA = device.makeBuffer(bytes: a, length: n * 4, options: []),
              let bufR = device.makeBuffer(length: n * 4, options: []) else { return nil }

        guard let cmdBuf = queue.makeCommandBuffer(),
              let encoder = cmdBuf.makeComputeCommandEncoder() else { return nil }
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(bufA, offset: 0, index: 0)
        encoder.setBytes(&t, length: 4, index: 1)
        encoder.setBuffer(bufR, offset: 0, index: 2)

        let maxThreads = pipeline.maxTotalThreadsPerThreadgroup
        let threads = min(maxThreads, n)
        encoder.dispatchThreads(MTLSizeMake(n, 1, 1), threadsPerThreadgroup: MTLSizeMake(threads, 1, 1))
        encoder.endEncoding()
        cmdBuf.commit()
        cmdBuf.waitUntilCompleted()

        let ints = [Int32](unsafeUninitializedCapacity: n) { ptr, count in
            memcpy(ptr.baseAddress!, bufR.contents(), n * 4)
            count = n
        }
        return ints.map { $0 != 0 }
    }

    // MARK: - Performance-aware dispatch

    /// Only use Metal for arrays large enough to justify GPU transfer overhead (~1M elements).
    /// Below that threshold, fallback to Accelerate or scalar.
    public static func shouldUseMetal(for count: Int) -> Bool {
        count >= 1_000_000 && MetalBackend.shared.isAvailable
    }
}
