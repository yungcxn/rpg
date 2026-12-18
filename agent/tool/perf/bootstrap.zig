//! a ratio's bootstrap interval over rounds (Kalibera 2020: resample the level that varies most)

const std = @import("std");

const resamples = 2000;
// the 2.5 % and 97.5 % points of the sorted resamples
const low_at = resamples / 40;
const high_at = resamples - resamples / 40 - 1;

/// the ratio's geometric mean and its 95 % interval
pub const Interval = struct { low: f64, mid: f64, high: f64 };

/// the geometric mean of per round ratios (B/A and A/B mirror each other) and its percentile
/// bootstrap interval: rounds drawn with replacement `resamples` times
pub fn ratio(gpa: std.mem.Allocator, random: std.Random, ratios: []const f64) !Interval {
    const logs = try gpa.alloc(f64, ratios.len);
    defer gpa.free(logs);
    for (logs, ratios) |*log, one| log.* = @log(one);
    var means: [resamples]f64 = undefined;
    for (&means) |*mean| {
        var sum: f64 = 0;
        for (0..logs.len) |_| sum += logs[random.uintLessThan(usize, logs.len)];
        mean.* = sum / @as(f64, @floatFromInt(logs.len));
    }
    std.mem.sort(f64, &means, {}, std.sort.asc(f64));
    return .{
        .low = @exp(means[low_at]),
        .mid = @exp(mean_of(logs)),
        .high = @exp(means[high_at]),
    };
}

fn mean_of(values: []const f64) f64 {
    var sum: f64 = 0;
    for (values) |value| sum += value;
    return sum / @as(f64, @floatFromInt(values.len));
}

const t = std.testing;

test "equal ratios give an interval of no width" {
    var prng: std.Random.DefaultPrng = .init(1);
    const got = try ratio(t.allocator, prng.random(), &.{ 1.25, 1.25, 1.25 });
    try t.expectApproxEqRel(1.25, got.low, 1e-12);
    try t.expectApproxEqRel(1.25, got.mid, 1e-12);
    try t.expectApproxEqRel(1.25, got.high, 1e-12);
}

test "a 9 % shift through 3 % noise leaves 1 out; pure noise keeps it in; one seed one answer" {
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const noise = [_]f64{ 0.97, 1.02, 1.0, 0.99, 1.03, 0.98, 1.01, 1.0, 0.97, 1.03, 1.02, 0.99 };
    var shifted: [noise.len]f64 = undefined;
    for (&shifted, noise) |*one, wobble| one.* = 1.09 * wobble;

    var prng: std.Random.DefaultPrng = .init(7);
    const slower = try ratio(gpa, prng.random(), &shifted);
    try t.expect(slower.low > 1.05 and slower.high < 1.13);
    try t.expect(slower.low < slower.mid and slower.mid < slower.high);
    const same = try ratio(gpa, prng.random(), &noise);
    try t.expect(same.low < 1 and same.high > 1);

    var again: std.Random.DefaultPrng = .init(7);
    try t.expectEqual(slower, try ratio(gpa, again.random(), &shifted));
}

test "A/B mirrors B/A: the inverse ratios give the inverse mean" {
    var prng: std.Random.DefaultPrng = .init(3);
    const ratios = [_]f64{ 1.1, 1.2, 0.9, 1.05 };
    var inverse: [ratios.len]f64 = undefined;
    for (&inverse, ratios) |*one, forward_one| one.* = 1 / forward_one;
    const forward = try ratio(t.allocator, prng.random(), &ratios);
    const back = try ratio(t.allocator, prng.random(), &inverse);
    try t.expectApproxEqRel(1 / forward.mid, back.mid, 1e-12);
}
