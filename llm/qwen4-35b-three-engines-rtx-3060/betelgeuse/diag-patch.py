"""Diagnostic patch for tools/qsa-host/qsa-host-store.cu: name the failing line, and separate stale CUDA errors from launch errors."""
import re, sys
p = sys.argv[1]; s = open(p).read()
old = """void cu(cudaError_t e) {
    if (e != cudaSuccess) {
        throw std::runtime_error(std::string("QSA host CUDA: ") + cudaGetErrorString(e));"""
assert s.count(old) == 1
s = s.replace(old, """void stale(int line) {
    const cudaError_t e = cudaGetLastError();
    if (e != cudaSuccess) fprintf(stderr, "QSA stale CUDA error before launch at line %d: %s\\n", line, cudaGetErrorString(e));
}

void cu(cudaError_t e, int line = __builtin_LINE()) {
    if (e != cudaSuccess) {
        throw std::runtime_error(std::string("QSA host CUDA line ") + std::to_string(line) + ": " + cudaGetErrorString(e));""")
out, n, prev = [], 0, ";"
for l in s.split("\n"):
    if re.match(r"\s*\w+<<<", l) and (prev.rstrip().endswith((";", "{", "}")) or prev.lstrip().startswith("#")):
        out.append("stale(__LINE__);"); n += 1
    out.append(l)
    if l.strip(): prev = l
s = "#include <cstdio>\n" + "\n".join(out); open(p, "w").write(s); print("launch sites instrumented:", n)
