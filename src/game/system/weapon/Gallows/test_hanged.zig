//! the hanged one and the nooses against the kit's: agent/workfiles/art/zombie/game/hanged_ticks.py

const std = @import("std");
const Corpse = @import("Corpse.zig");
const Noose = @import("Noose.zig");

const t = std.testing;
const lines = @embedFile("test_hanged.txt");
const near = 0.01;

const Reader = struct {
    parts: std.mem.SplitIterator(u8, .sequence),

    fn part(self: *Reader) std.mem.TokenIterator(u8, .scalar) {
        return std.mem.tokenizeScalar(u8, self.parts.next().?, ' ');
    }

    fn place(self: *Reader) !?@Vector(3, f64) {
        var own = self.part();
        if (std.mem.eql(u8, own.peek().?, "-")) return null;
        return try next_place(&own);
    }

    fn places(self: *Reader, out: []@Vector(3, f64)) !void {
        var own = self.part();
        for (out) |*to| to.* = try next_place(&own);
        try t.expectEqual(null, own.next());
    }
};

fn next_number(from: *std.mem.TokenIterator(u8, .scalar)) !f64 {
    return std.fmt.parseFloat(f64, from.next().?);
}

fn next_place(from: *std.mem.TokenIterator(u8, .scalar)) !@Vector(3, f64) {
    return .{ try next_number(from), try next_number(from), try next_number(from) };
}

fn half(a: @Vector(3, f64), b: @Vector(3, f64)) @Vector(3, f64) {
    return (a + b) * Corpse.all(0.5);
}

fn is_as(want: []const @Vector(3, f64), got: []const @Vector(3, f64)) !void {
    for (want, got, 0..) |a, b, i| {
        if (Corpse.length_of(a - b) < near) continue;
        std.debug.print("M place {d}: wants {any}, is {any}\n", .{ i, a, b });
        return error.Differs;
    }
}

fn dead_one(from: *Reader) !void {
    var corpse: Corpse = .{};
    var level = from.part();
    corpse.level = @intFromFloat(try next_number(&level));
    var told = from.part();
    const frame: u32 = @intFromFloat(try next_number(&told));
    corpse.reel = try next_number(&told);
    corpse.wild = try next_number(&told);
    const hook = (try from.place()).?;
    const pin = try from.place();
    corpse.hands = .{ try from.place(), try from.place() };
    const own = corpse.parts();
    try from.places(corpse.at[0..own.count]);
    try from.places(corpse.before[0..own.count]);
    const from_hook = corpse.at[0];
    const from_neck = corpse.neck();
    corpse.pin = if (pin) |to| half(from_neck, to) else null;
    corpse.step(half(from_hook, hook), frame);
    corpse.pin = pin;
    corpse.step(hook, frame);
    var want: [40]@Vector(3, f64) = undefined;
    try from.places(want[0..own.count]);
    try is_as(want[0..own.count], corpse.at[0..own.count]);
    try from.places(want[0..own.count]);
    try is_as(want[0..own.count], corpse.before[0..own.count]);
}

fn noose_of(from: *Reader) !void {
    _ = from.part();
    var told = from.part();
    const frame: u32 = @intFromFloat(try next_number(&told));
    var noose: Noose = .{ .long = try next_number(&told), .spot = try next_number(&told) };
    noose.kick = try next_number(&told);
    const swinging = try next_number(&told) > 0;
    _ = try next_number(&told);
    const up = try next_number(&told);
    const hook = (try from.place()).?;
    noose.aim = try from.place();
    const arm = try from.place();
    if (up > 0) noose.holds = .{ .small = up };
    if (arm) |at| noose.holds = .{ .big = at };
    try from.places(&noose.at);
    try from.places(&noose.before);
    const from_hook = noose.at[0];
    for ([_]@Vector(3, f64){ half(from_hook, hook), hook }, [_]bool{ false, true }) |to, ends| {
        noose.step(.{ .hook = to, .frame = frame, .ends = ends, .swinging = swinging });
    }
    var want: [Noose.links + 1]@Vector(3, f64) = undefined;
    try from.places(&want);
    try is_as(&want, &noose.at);
    try from.places(&want);
    try is_as(&want, &noose.before);
}

test "gallows: the dead one and the nooses go as the kit's do, in every way they are told" {
    var each = std.mem.tokenizeScalar(u8, lines, '\n');
    var seen: [2]usize = .{ 0, 0 };
    var red: usize = 0;
    while (each.next()) |line| {
        var from: Reader = .{ .parts = std.mem.splitSequence(u8, line, " : ") };
        const is_dead = std.mem.eql(u8, from.parts.next().?, "dead");
        seen[@intFromBool(is_dead)] += 1;
        (if (is_dead) dead_one(&from) else noose_of(&from)) catch |err| {
            red += 1;
            std.debug.print("M {t}: {s}\n", .{ err, line[0..60] });
        };
    }
    try t.expect(seen[0] > 20 and seen[1] > 20);
    try t.expectEqual(0, red);
}
