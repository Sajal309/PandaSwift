#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TIMESTAMP=$(date -u +"%Y-%m-%d %H:%M:%S UTC")
RESULT=0

echo "=== PandaSwift Correctness Verification ==="
echo "Timestamp: ${TIMESTAMP}"
echo "Root: ${ROOT}"
echo ""

# 1. Build
echo "--- Build ---"
if swift build 2>&1 | tee /tmp/pandaswift_build.log; then
    echo "PASS: build succeeded"
else
    echo "FAIL: build failed"
    RESULT=1
fi

# Check for Metal shader compiler errors in stderr
if grep -q "error:.*Metal\|error:.*metal\|error:.*shader\|atomic_add_explicit" /tmp/pandaswift_build.log 2>/dev/null; then
    echo "FAIL: Metal shader compiler errors detected"
    RESULT=1
else
    echo "PASS: No Metal shader compiler errors"
fi
echo ""

# 2. Full tests
echo "--- Full Tests ---"
if swift test 2>&1 | tee /tmp/pandaswift_test.log; then
    echo "PASS: all tests passed"
else
    echo "FAIL: test failures"
    RESULT=1
fi
echo ""

# 3. Parity tests
echo "--- Parity Tests ---"
if swift test --filter PandaSwiftParityTests 2>&1 | tee /tmp/pandaswift_parity.log; then
    echo "PASS: parity tests passed"
else
    echo "FAIL: parity test failures"
    RESULT=1
fi
echo ""

# 4. Fixture count
FIXTURE_COUNT=$(find "${ROOT}/Tests/PandaSwiftParityTests/expected" -name "*.json" | wc -l | tr -d ' ')
echo "--- Fixture Count ---"
echo "Parity fixture JSON files: ${FIXTURE_COUNT}"
echo "Baseline: 53"
if [ "${FIXTURE_COUNT}" -ge 53 ]; then
    echo "PASS: fixture count >= baseline"
else
    echo "FAIL: fixture count ${FIXTURE_COUNT} < baseline 53"
    RESULT=1
fi
echo ""

# 5. No Metal stderr during tests
if grep -q "error:.*Metal\|error:.*metal\|error:.*shader\|atomic_add_explicit" /tmp/pandaswift_test.log 2>/dev/null; then
    echo "FAIL: Metal shader errors in test output"
    RESULT=1
else
    echo "PASS: No Metal shader errors in test output"
fi
echo ""

# Summary
echo "=== Verification Complete ==="
if [ $RESULT -eq 0 ]; then
    echo "ALL CHECKS PASSED"
else
    echo "SOME CHECKS FAILED"
fi
exit $RESULT
