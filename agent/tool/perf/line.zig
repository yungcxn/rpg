//! the game's perf line and the baseline lines: key=value pairs, five stats or one number each

const std = @import("std");
const shell = @import("../shell.zig");

/// a part's ms over a run's frames
const Stats = struct { min: f64, p50: f64, mean: f64, p99: f64, max: f64 };
const stat_names = std.meta.fieldNames(Stats);
const stat_count = stat_names.len;

/// a part's five stats, or a count or ms alone (frames=300, audio_gap_max=0.4100)
const Value = union(enum) { one: f64, five: Stats };

pub const Metric = struct { name: []const u8, value: Value };

/// every `key=value` pair, the value one number or five slash separated; a key the tool does not
/// know yet parses as well
pub fn parse_pairs(gpa: std.mem.Allocator, text: []const u8) ![]Metric {
    var out: std.ArrayList(Metric) = .empty;
    var pairs = std.mem.tokenizeScalar(u8, text, ' ');
    while (pairs.next()) |pair| {
        const equals_at = std.mem.indexOfScalar(u8, pair, '=') orelse return error.NotAPair;
        const value = try parse_value(pair[equals_at + 1 ..]);
        try out.append(gpa, .{ .name = pair[0..equals_at], .value = value });
    }
    return out.items;
}

fn parse_value(text: []const u8) !Value {
    var numbers: [stat_count]f64 = undefined;
    var count: usize = 0;
    var parts = std.mem.splitScalar(u8, text, '/');
    while (parts.next()) |part| : (count += 1) {
        if (count == stat_count) return error.BadValue;
        numbers[count] = try std.fmt.parseFloat(f64, part);
    }
    return switch (count) {
        1 => .{ .one = numbers[0] },
        stat_count => .{ .five = stats_of(numbers) },
        else => error.BadValue,
    };
}

fn stats_of(numbers: [stat_count]f64) Stats {
    var stats: Stats = undefined;
    inline for (stat_names, 0..) |name, i| @field(stats, name) =
        numbers[i];
    return stats;
}

fn numbers_of(stats: Stats) [stat_count]f64 {
    var numbers: [stat_count]f64 = undefined;
    inline for (stat_names, 0..) |name, i| numbers[i] =
        @field(stats, name);
    return numbers;
}

/// the metrics of the last `perf ` line of a ctl run's output (a scene's earlier perf windows warm
/// up); null when it has none
pub fn last(gpa: std.mem.Allocator, output: []const u8) !?[]Metric {
    var found: ?[]const u8 = null;
    var lines = std.mem.splitScalar(u8, output, '\n');
    while (lines.next()) |line| if (std.mem.startsWith(u8, line, "perf ")) {
        found = line;
    };
    return try parse_pairs(gpa, (found orelse return null)["perf ".len..]);
}

pub fn find(metrics: []const Metric, name: []const u8) ?Value {
    for (metrics) |metric| if (std.mem.eql(u8, metric.name, name)) return metric.value;
    return null;
}

/// a part's stats; null when the key is missing or one number
pub fn five(metrics: []const Metric, name: []const u8) ?Stats {
    const value = find(metrics, name) orelse return null;
    return switch (value) {
        .five => |stats| stats,
        .one => null,
    };
}

/// the largest number a key holds: a count, or a part's max
pub fn worst(value: Value) f64 {
    return switch (value) {
        .one => |number| number,
        .five => |stats| stats.max,
    };
}

/// ` key=v ...` as the game prints it, ms to 4 decimals, a whole count without them
pub fn format(writer: *std.Io.Writer, metrics: []const Metric) !void {
    for (metrics) |metric| {
        try writer.print(" {s}=", .{metric.name});
        switch (metric.value) {
            .one => |number| try write_number(writer, number),
            .five => |stats| for (numbers_of(stats), 0..) |number, i| {
                if (i > 0) try writer.writeByte('/');
                try writer.print("{d:.4}", .{number});
            },
        }
    }
}

fn write_number(writer: *std.Io.Writer, number: f64) !void {
    if (number == @trunc(number)) return writer.print("{d:.0}", .{number});
    try writer.print("{d:.4}", .{number});
}

/// each key's median over rounds, per stat for a part (the same keys in the same order)
pub fn median(gpa: std.mem.Allocator, rounds: []const []const Metric) ![]Metric {
    const out = try gpa.dupe(Metric, rounds[0]);
    const column = try gpa.alloc(f64, rounds.len);
    for (out, 0..) |*metric, i| {
        for (rounds) |round| {
            if (round.len != out.len) return error.RoundsDiffer;
            if (!std.mem.eql(u8, round[i].name, metric.name)) return error.RoundsDiffer;
            if (std.meta.activeTag(round[i].value) != metric.value) return error.RoundsDiffer;
        }
        switch (metric.value) {
            .one => |*number| {
                for (rounds, column) |round, *cell| cell.* = round[i].value.one;
                number.* = shell.median(f64, column);
            },
            .five => |*stats| {
                var numbers: [stat_count]f64 = undefined;
                for (&numbers, 0..) |*number, stat| {
                    for (rounds, column) |round, *cell|
                        cell.* = numbers_of(round[i].value.five)[stat];
                    number.* = shell.median(f64, column);
                }
                stats.* = stats_of(numbers);
            },
        }
    }
    return out;
}

const contract_line = "perf frames=300 dropped=0 player=0.0031/0.0040/0.0042/0.0081/0.0120 " ++
    "canary=0.0050/0.0051/0.0052/0.0060/0.0070 cpu=0.1200/0.1400/0.1420/0.2100/0.3300 " ++
    "audio_xruns=0 audio_gap_max=0.4100 minflt=0 unlapped=0.0012";

test "the per frame perf line parses: parts as five stats, counts and ms alone, any key" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const got = (try last(gpa, contract_line)).?;
    try std.testing.expectEqual(9, got.len);
    try std.testing.expectEqual(@as(f64, 300), find(got, "frames").?.one);
    const player = five(got, "player").?;
    try std.testing.expectEqual(@as(f64, 0.0031), player.min);
    try std.testing.expectEqual(@as(f64, 0.0040), player.p50);
    try std.testing.expectEqual(@as(f64, 0.0042), player.mean);
    try std.testing.expectEqual(@as(f64, 0.0081), player.p99);
    try std.testing.expectEqual(@as(f64, 0.0120), player.max);
    try std.testing.expectEqual(@as(f64, 0.33), worst(find(got, "cpu").?));
    try std.testing.expectEqual(@as(f64, 0.41), worst(find(got, "audio_gap_max").?));
    try std.testing.expect(five(got, "minflt") == null);
    try std.testing.expect(find(got, "gpu_light") == null);

    const later = try parse_pairs(gpa, "frames=3 audio_new_key=7");
    try std.testing.expectEqual(@as(f64, 7), find(later, "audio_new_key").?.one);
}

test "the old avg/max line, a bad number or a lone word is an error; no perf line is null" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    try std.testing.expectError(error.BadValue, parse_pairs(gpa, "player=0.009/0.012"));
    try std.testing.expectError(error.BadValue, parse_pairs(gpa, "player=1/2/3/4/5/6"));
    try std.testing.expectError(error.InvalidCharacter, parse_pairs(gpa, "player=x"));
    try std.testing.expectError(error.NotAPair, parse_pairs(gpa, "frames=3 lonely"));
    try std.testing.expect(try last(gpa, "> step 30\ntick=3 hour=12\nlive: failed=0") == null);
}

test "a ctl run's last perf line wins" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const output = "> perf 60\nperf frames=60 cpu=1/1/1/1/1\n> step 32\ntick=40\n> perf 300\n" ++
        "perf frames=300 cpu=2/2/2/2/2\n> quit\nbye\nlive: failed=0 exit_ok=1";
    const got = (try last(arena.allocator(), output)).?;
    try std.testing.expectEqual(@as(f64, 300), find(got, "frames").?.one);
}

test "format writes what parse_pairs reads back, counts without decimals" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const metrics = (try last(gpa, contract_line)).?;
    var text: std.Io.Writer.Allocating = .init(gpa);
    try format(&text.writer, metrics);
    try std.testing.expectEqualStrings(contract_line["perf".len..], text.written());
    const again = try parse_pairs(gpa, text.written());
    try std.testing.expectEqual(five(metrics, "cpu").?, five(again, "cpu").?);
}

test "the median over rounds runs per stat; rounds with other keys differ" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const steady = try parse_pairs(gpa, "frames=300 cpu=0.1/0.4/0.4/0.6/0.9");
    const again = try parse_pairs(gpa, "frames=300 cpu=0.2/0.42/0.5/0.7/0.8");
    const outlier = try parse_pairs(gpa, "frames=290 cpu=9/9/9/9/9");
    const middle = try median(gpa, &.{ steady, outlier, again });
    const cpu = five(middle, "cpu").?;
    const want: Stats = .{ .min = 0.2, .p50 = 0.42, .mean = 0.5, .p99 = 0.7, .max = 0.9 };
    try std.testing.expectEqual(want, cpu);
    try std.testing.expectEqual(@as(f64, 300), find(middle, "frames").?.one);

    const renamed = try parse_pairs(gpa, "frames=300 gpu=0.1/0.4/0.4/0.6/0.9");
    try std.testing.expectError(error.RoundsDiffer, median(gpa, &.{ steady, renamed }));
    const one_number = try parse_pairs(gpa, "frames=300 cpu=0.4");
    try std.testing.expectError(error.RoundsDiffer, median(gpa, &.{ steady, one_number }));
}
