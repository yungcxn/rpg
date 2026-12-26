//! hook context: the session's context size from its transcript, told once per limit passed

const std = @import("std");

const state_dir = "agent/scratch/context";
// the last answer sits near the end: behind it only the tool results of its calls
const tail_bytes = 1 << 20;

const Limit = struct { tokens: u64, say: []const u8 };
// agent/rules.txt context names the same two numbers
const limits = [_]Limit{
    .{ .tokens = 400_000, .say = "finish the subjob, write the handoff, suggest /clear" },
    .{ .tokens = 600_000, .say = "stop at the next step, write the handoff, suggest /clear" },
};

const Usage = struct {
    input_tokens: u64 = 0,
    cache_read_input_tokens: u64 = 0,
    cache_creation_input_tokens: u64 = 0,
};
const Line = struct {
    type: []const u8 = "",
    isSidechain: bool = false,
    message: struct { usage: Usage = .{} } = .{},
};

/// the line to tell when the session just passed a limit, else null; what was told stays in
/// agent/scratch per session, a compacted session is told again
pub fn passed(
    io: std.Io,
    gpa: std.mem.Allocator,
    root: std.Io.Dir,
    transcript: []const u8,
    session: []const u8,
) !?[]const u8 {
    const tokens = size_in(gpa, try tail_of(io, gpa, transcript)) orelse return null;
    const path = try std.fs.path.join(gpa, &.{ state_dir, std.fs.path.basename(session) });
    const told: usize = if (root.readFileAlloc(io, path, gpa, .limited(16))) |text|
        std.fmt.parseInt(usize, text, 10) catch 0
    else |_|
        0;
    const now = limits_below(tokens);
    if (now == told) return null;

    try root.createDirPath(io, state_dir);
    const state = try std.fmt.allocPrint(gpa, "{d}", .{now});
    try root.writeFile(io, .{ .sub_path = path, .data = state });
    if (now < told) return null;
    const say = limits[now - 1].say;
    return try std.fmt.allocPrint(gpa, "context {d}k: {s}\n", .{ tokens / 1000, say });
}

fn limits_below(tokens: u64) usize {
    var count: usize = 0;
    for (limits) |limit| count += @intFromBool(tokens >= limit.tokens);
    return count;
}

/// a transcript's last part, enough to hold its last answer
pub fn tail_of(io: std.Io, gpa: std.mem.Allocator, path: []const u8) ![]const u8 {
    const file = try std.Io.Dir.cwd().openFile(io, path, .{});
    defer file.close(io);
    const length = try file.length(io);
    const buffer = try gpa.alloc(u8, @min(length, tail_bytes));
    const read = try file.readPositionalAll(io, buffer, length - buffer.len);
    return buffer[0..read];
}

/// the tokens the last answer was made from: read fresh, from the cache and into it
fn size_in(gpa: std.mem.Allocator, tail: []const u8) ?u64 {
    var lines = std.mem.splitBackwardsScalar(u8, tail, '\n');
    while (lines.next()) |text| {
        // a cheap look first: a tool result's line can be long; the tail's first line is cut
        if (std.mem.indexOf(u8, text, "\"cache_read_input_tokens\":") == null) continue;
        const line = std.json.parseFromSliceLeaky(Line, gpa, text, .{
            .ignore_unknown_fields = true,
        }) catch continue;
        if (line.isSidechain or !std.mem.eql(u8, line.type, "assistant")) continue;
        const usage = line.message.usage;
        const tokens = usage.input_tokens + usage.cache_read_input_tokens +
            usage.cache_creation_input_tokens;
        // an answer the harness wrote itself (an api error) counts nothing
        if (tokens > 0) return tokens;
    }
    return null;
}

fn answer(comptime read: []const u8) []const u8 {
    return "{\"type\":\"assistant\",\"isSidechain\":false,\"message\":{\"id\":\"m\",\"usage\":" ++
        "{\"input_tokens\":2,\"cache_creation_input_tokens\":1000," ++
        "\"cache_read_input_tokens\":" ++ read ++ ",\"output_tokens\":7}}}\n";
}

test "size_in: the last answer of the session itself, not a tool result or a cut line" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const agents = "{\"type\":\"user\",\"toolUseResult\":{\"usage\":" ++
        "{\"cache_read_input_tokens\":9}}}\n";
    const none = "{\"type\":\"assistant\",\"message\":{\"usage\":" ++
        "{\"input_tokens\":0,\"cache_read_input_tokens\":0}}}\n";
    const text = comptime answer("100000") ++ answer("261000") ++ agents ++ none ++
        "{\"type\":\"mode\"}\n";
    try std.testing.expectEqual(262_002, size_in(gpa, text));
    try std.testing.expectEqual(null, size_in(gpa, answer("5")[9..]));
    try std.testing.expectEqual(null, size_in(gpa, ""));
}

test "passed: told once a limit, again after a compact" {
    const io = std.testing.io;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const path = try tmp.dir.realPathFileAlloc(io, ".", gpa);
    const transcript = try std.fs.path.join(gpa, &.{ path, "t.jsonl" });

    const Step = struct { text: []const u8, told: ?[]const u8 };
    const first = "context 412k: " ++ limits[0].say ++ "\n";
    const steps = [_]Step{
        .{ .text = answer("261000"), .told = null },
        .{ .text = answer("411000"), .told = first },
        .{ .text = answer("420000"), .told = null },
        .{ .text = answer("611000"), .told = "context 612k: " ++ limits[1].say ++ "\n" },
        .{ .text = answer("40000"), .told = null },
        .{ .text = answer("411000"), .told = first },
    };
    for (steps) |step| {
        try tmp.dir.writeFile(io, .{ .sub_path = "t.jsonl", .data = step.text });
        const told = try passed(io, gpa, tmp.dir, transcript, "s");
        if (step.told) |want| try std.testing.expectEqualStrings(want, told.?) else {
            try std.testing.expectEqual(null, told);
        }
    }
}
