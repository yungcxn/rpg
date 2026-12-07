//! exhaustive walks run in the optimized test build only (build.zig: the sim tests in release safe)

// a walk over every reachable state takes minutes in debug (the bag's right row: 9! orders,
// 665 s, 2026-12-07) and seconds optimized; the debug test build skips it. Its test name
// starts with "exhaustive: ": the optimized build compiles those alone (llvm crashes on some
// other sim test, 2026-12-07), so a test calling this without the prefix runs nowhere
pub fn optimized_only() !void {
    if (@import("builtin").mode == .debug) return error.SkipZigTest;
}
