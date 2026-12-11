//! a person's body near the player: the step back, the startle and the turn the form calls for

const std = @import("std");
const Vec2 = @import("engine").vec.Vec2;
const reactions = @import("../ui/dialogue/reactions.zig");
const FormId = @import("../player/Player/Form.zig").FormId;

const Onlooker = @This();
const Person = reactions.Person;

pub const near_px = 40;
pub const flinch_ticks = 16;
const hop_ticks = 4;

back: u8 = 0,
flinch: u8 = 0,
seen: FormId = .human,
near: bool = false,

// a startle only on the player's arrival in the form or a change into it while near; the step
// back goes a px a tick toward the stance's, and home again once the player leaves
pub fn step(o: *Onlooker, who: Person, form: FormId, near: bool) void {
    const s = reactions.stance(who, form);
    const startled = near and s.flinch and (!o.near or form != o.seen);
    o.seen = form;
    o.near = near;
    o.flinch = if (startled) flinch_ticks else o.flinch -| 1;
    const want: u8 = if (near) s.back_px else 0;
    if (o.back < want) o.back += 1 else if (o.back > want) o.back -= 1;
}

pub fn turned(o: Onlooker, who: Person) bool {
    return o.near and reactions.stance(who, o.seen).turns;
}

// the startle: a hop of 2 px, then a sideways shake of 1 px, two ticks each way
pub fn startle_px(o: Onlooker) Vec2 {
    if (o.flinch > flinch_ticks - hop_ticks) return .{ 0, -2 };
    return .{ if (o.flinch > 0 and (o.flinch / 2) % 2 == 1) 1 else 0, 0 };
}

const Input = struct { form: FormId, near: bool };

fn inputs() [2 * std.enums.values(FormId).len]Input {
    var out: [2 * std.enums.values(FormId).len]Input = undefined;
    var n: usize = 0;
    for (std.enums.values(FormId)) |form| for ([_]bool{ false, true }) |near| {
        out[n] = .{ .form = form, .near = near };
        n += 1;
    };
    return out;
}

// every state the princess can reach and every input from each, checked per transition
test "onlooker: the whole reachable walk keeps the step, startle and turn rules" {
    const who: Person = .princess;
    const most = reactions.most_back(who);
    var seen = std.AutoHashMap(Onlooker, void).init(std.testing.allocator);
    defer seen.deinit();
    var todo: std.ArrayList(Onlooker) = .empty;
    defer todo.deinit(std.testing.allocator);
    try seen.put(.{}, {});
    try todo.append(std.testing.allocator, .{});
    var transitions: usize = 0;
    while (todo.pop()) |from| {
        for (inputs()) |in| {
            var to = from;
            to.step(who, in.form, in.near);
            transitions += 1;
            const s = reactions.stance(who, in.form);
            const want: u8 = if (in.near) s.back_px else 0;
            try std.testing.expect(to.back <= most);
            try std.testing.expect(@abs(@as(i16, to.back) - from.back) <= 1);
            const off_before = @abs(@as(i16, from.back) - want);
            const off_after = @abs(@as(i16, to.back) - want);
            try std.testing.expect(off_after < off_before or off_after == 0);
            const arrived = !from.near or from.seen != in.form;
            if (to.flinch > from.flinch) try std.testing.expect(in.near and s.flinch and arrived);
            const startles = in.near and s.flinch and arrived;
            if (startles) try std.testing.expectEqual(flinch_ticks, to.flinch);
            if (!startles) try std.testing.expectEqual(from.flinch -| 1, to.flinch);
            try std.testing.expectEqual(in.near and s.turns, to.turned(who));
            if (!seen.contains(to)) {
                try seen.put(to, {});
                try todo.append(std.testing.allocator, to);
            }
        }
    }
    try std.testing.expect(seen.count() > 50);
    try std.testing.expect(transitions == seen.count() * inputs().len);
    var it = seen.keyIterator();
    while (it.next()) |start| {
        var o = start.*;
        for (0..@max(most, flinch_ticks)) |_| o.step(who, .human, false);
        try std.testing.expectEqual(Onlooker{ .back = 0, .flinch = 0, .seen = .human }, o);
    }
}
