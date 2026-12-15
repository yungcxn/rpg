//! a person's body near the player: the step back, the startle and the turn the form calls for

const std = @import("std");
const fight_forms = @import("../fight/forms.zig");

const Onlooker = @This();

/// who the player talks to: the princess, the vending machine
pub const Person = enum { princess, vending };

// what a body does while the player stands near in the form
pub const Stance = struct {
    back_px: u8 = 0,
    turns: bool = false,
    flinch: bool = false,
};

pub const near_px = 40;
pub const flinch_ticks = 16;
const hop_ticks = 4;

back: u8 = 0,
flinch: u8 = 0,
seen: fight_forms.Id = .human,
near: bool = false,

// a startle only on the player's arrival in the form or a change into it while near; the step
// back goes a px a tick toward the stance's, and home again once the player leaves
pub fn step(self: *Onlooker, stance: Stance, form: fight_forms.Id, near: bool) void {
    const startled = near and stance.flinch and (!self.near or form != self.seen);
    self.seen = form;
    self.near = near;
    self.flinch = if (startled) flinch_ticks else self.flinch -| 1;
    const want: u8 = if (near) stance.back_px else 0;
    if (self.back < want) self.back += 1 else if (self.back > want) self.back -= 1;
}

// `seen_stance`: the stance of the form last seen
pub fn turned(self: Onlooker, seen_stance: Stance) bool {
    return self.near and seen_stance.turns;
}

// the startle: a hop of 2 px, then a sideways shake of 1 px, two ticks each way
pub fn startle_px(self: Onlooker) @Vector(2, f32) {
    if (self.flinch > flinch_ticks - hop_ticks) return .{ 0, -2 };
    return .{ if (self.flinch > 0 and (self.flinch / 2) % 2 == 1) 1 else 0, 0 };
}

const Input = struct { form: fight_forms.Id, near: bool };

fn inputs() [2 * std.enums.values(fight_forms.Id).len]Input {
    var out: [2 * std.enums.values(fight_forms.Id).len]Input = undefined;
    var count: usize = 0;
    for (std.enums.values(fight_forms.Id)) |form| for ([_]bool{ false, true }) |near| {
        out[count] = .{ .form = form, .near = near };
        count += 1;
    };
    return out;
}

// every state the princess can reach and every input from each, checked per transition
test "onlooker: the whole reachable walk keeps the step, startle and turn rules" {
    const ui_dialogue_reactions = @import("../ui/dialogue/reactions.zig");
    const who: Person = .princess;
    const most = ui_dialogue_reactions.most_back(who);
    var seen = std.AutoHashMap(Onlooker, void).init(std.testing.allocator);
    defer seen.deinit();
    var todo: std.ArrayList(Onlooker) = .empty;
    defer todo.deinit(std.testing.allocator);
    try seen.put(.{}, {});
    try todo.append(std.testing.allocator, .{});
    var transitions: usize = 0;
    while (todo.pop()) |from| {
        for (inputs()) |input| {
            var to = from;
            const stance = ui_dialogue_reactions.stance(who, input.form);
            to.step(stance, input.form, input.near);
            transitions += 1;
            const want: u8 = if (input.near) stance.back_px else 0;
            try std.testing.expect(to.back <= most);
            try std.testing.expect(@abs(@as(i16, to.back) - from.back) <= 1);
            const off_before = @abs(@as(i16, from.back) - want);
            const off_after = @abs(@as(i16, to.back) - want);
            try std.testing.expect(off_after < off_before or off_after == 0);
            const arrived = !from.near or from.seen != input.form;
            const startles = input.near and stance.flinch and arrived;
            if (to.flinch > from.flinch) try std.testing.expect(startles);
            if (startles) try std.testing.expectEqual(flinch_ticks, to.flinch);
            if (!startles) try std.testing.expectEqual(from.flinch -| 1, to.flinch);
            const seen_stance = ui_dialogue_reactions.stance(who, to.seen);
            try std.testing.expectEqual(input.near and stance.turns, to.turned(seen_stance));
            if (!seen.contains(to)) {
                try seen.put(to, {});
                try todo.append(std.testing.allocator, to);
            }
        }
    }
    try std.testing.expect(seen.count() > 50);
    try std.testing.expect(transitions == seen.count() * inputs().len);
    var keys = seen.keyIterator();
    const human_stance = ui_dialogue_reactions.stance(who, .human);
    while (keys.next()) |start| {
        var settled = start.*;
        for (0..@max(most, flinch_ticks)) |_| settled.step(human_stance, .human, false);
        try std.testing.expectEqual(Onlooker{ .back = 0, .flinch = 0, .seen = .human }, settled);
    }
}
