//! the slow heal: a dose of half hearts given one at a time on a clock

const std = @import("std");

const Mend = @This();

pub const halves = 6;
pub const every = 60;

// half hearts of the dose still to give
left: u8 = 0,
// ticks until the next one; 0 exactly when the dose is spent
clock: u8 = 0,

pub fn active(m: Mend) bool {
    return m.left > 0;
}

pub fn start(m: *Mend) void {
    m.* = .{ .left = halves, .clock = every };
}

// one tick: 1 when a half heart is given on it
pub fn tick(m: *Mend) u8 {
    if (m.left == 0) return 0;
    m.clock -= 1;
    if (m.clock > 0) return 0;
    m.left -= 1;
    m.clock = if (m.left > 0) every else 0;
    return 1;
}

// the ticks until the dose is spent
pub fn ticks_left(m: Mend) u32 {
    if (m.left == 0) return 0;
    return @as(u32, m.left - 1) * every + m.clock;
}

const Walk = struct {
    const Seen = std.AutoHashMapUnmanaged(Mend, void);

    // every state the game reaches (a start only while none runs, as Uses.use_held asks):
    // the clock is 0 exactly when spent, the dose and the clock in range, a tick gives at
    // most one and only on the last tick of the clock; a state's gifts and time to the end
    // match what is left: ticks_left ticks give exactly `left` half hearts, the last on the
    // final tick, nothing after
    fn check(m: Mend) !void {
        const t = std.testing;
        try t.expect(m.left <= halves and m.clock <= every);
        try t.expectEqual(m.left == 0, m.clock == 0);
        var rest = m;
        var given: u32 = 0;
        var last: u32 = 0;
        const end = m.ticks_left();
        for (1..end + every + 2) |k| {
            const was = rest;
            const g = rest.tick();
            try t.expect(g <= 1);
            try t.expectEqual(was.left > 0 and was.clock == 1, g == 1);
            given += g;
            if (g == 1) last = @intCast(k);
        }
        try t.expectEqual(@as(u32, m.left), given);
        try t.expectEqual(end, last);
        try t.expect(!rest.active());
    }

    fn run() !usize {
        const gpa = std.testing.allocator;
        var seen: Seen = .empty;
        defer seen.deinit(gpa);
        var todo: std.ArrayList(Mend) = .empty;
        defer todo.deinit(gpa);
        try seen.put(gpa, .{}, {});
        try todo.append(gpa, .{});
        while (todo.pop()) |m| {
            try check(m);
            var ticked = m;
            _ = ticked.tick();
            var next: [2]Mend = .{ ticked, ticked };
            var n: usize = 1;
            if (!m.active()) {
                next[1].start();
                n = 2;
            }
            for (next[0..n]) |to| {
                const got = try seen.getOrPut(gpa, to);
                if (!got.found_existing) try todo.append(gpa, to);
            }
        }
        return seen.count();
    }
};

test "mend walk: every reachable dose gives exactly what is left, one a clock, then stops" {
    try std.testing.expectEqual(@as(usize, halves * every + 1), try Walk.run());
}

test "a whole dose: a half heart every second, six in six seconds" {
    const t = std.testing;
    var m: Mend = .{};
    try t.expectEqual(@as(u8, 0), m.tick());
    m.start();
    var at: [halves]u32 = undefined;
    var n: usize = 0;
    for (1..halves * every + 120) |k| if (m.tick() == 1) {
        at[n] = @intCast(k);
        n += 1;
    };
    try t.expectEqual(@as(usize, halves), n);
    for (at, 1..) |k, i| try t.expectEqual(@as(u32, @intCast(i * every)), k);
}
