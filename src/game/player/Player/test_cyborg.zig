//! tests: the cyborg form and the morph key with the ring in the left hand

const std = @import("std");
const art = @import("../../art/art.zig");
const combat = @import("../../fight/combat.zig");
const Player = @import("../Player.zig");
const FormId = Player.FormId;
const Input = Player.Input;
const forms = Player.forms;

const overworld = &@import("../../land/world.zig").overworld;

fn run(p: *Player, input: Input, n: usize) void {
    for (0..n) |_| p.update(input, &overworld.solid);
}

fn change_into(p: *Player, target: FormId) void {
    p.form = if (target == .human) .wolf else .human;
    p.update(.{ .morph = true, .ring = target }, &overworld.solid);
    while (p.mode == .morph) p.update(.{}, &overworld.solid);
}

test "no ring in the left hand: the morph key changes nothing and says so" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true }, &overworld.solid);
    try std.testing.expect(p.events.no_ring and p.mode == .idle and p.form == .human);
    try std.testing.expect(!p.events.morphing);
}

test "a tap with a ring changes into its form, a tap changes back, ring or not" {
    for ([_]FormId{ .wolf, .cyborg }) |id| {
        var p = Player.init(overworld.spawn);
        p.update(.{ .morph = true, .ring = id }, &overworld.solid);
        try std.testing.expectEqual(id, p.morph_to);
        try std.testing.expect(p.invulnerable());
        while (p.mode == .morph) p.update(.{}, &overworld.solid);
        try std.testing.expectEqual(id, p.form);
        p.update(.{ .morph = true }, &overworld.solid);
        try std.testing.expect(!p.events.no_ring);
        try std.testing.expectEqual(FormId.human, p.morph_to);
        while (p.mode == .morph) p.update(.{}, &overworld.solid);
        try std.testing.expectEqual(FormId.human, p.form);
    }
}

test "a ring changed mid change, or a push, never turns the change" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true, .ring = .wolf }, &overworld.solid);
    run(&p, .{ .ring = .cyborg, .x = 1, .morph = true }, 5);
    try std.testing.expectEqual(FormId.wolf, p.morph_to);
    while (p.mode == .morph) p.update(.{ .ring = .cyborg }, &overworld.solid);
    try std.testing.expectEqual(FormId.wolf, p.form);
}

test "the cyborg draws its own cells in every mode and keeps the morph strip of its change" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    for (std.enums.values(art.Dir)) |d| {
        p.dir = d;
        p.mode = .idle;
        try std.testing.expectEqual(art.cyborg.look.idle.get(d), p.strip());
        p.mode = .walk;
        try std.testing.expectEqual(art.cyborg.look.move.get(d), p.strip());
        p.mode = .run;
        try std.testing.expectEqual(art.cyborg.look.run.get(d), p.strip());
        p.mode = .roll;
        try std.testing.expectEqual(art.cyborg.look.roll.get(d), p.strip());
    }
    p.mode = .morph;
    p.morph_to = .human;
    try std.testing.expectEqual(art.cyborg.morph, p.strip());
    p.form = .human;
    p.morph_to = .cyborg;
    try std.testing.expectEqual(art.cyborg.morph, p.strip());
}

test "every mode of every form shows a frame its strip has, the whole dash through" {
    for (std.enums.values(FormId)) |id| {
        var p = Player.init(overworld.spawn);
        p.form = id;
        p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        var seen: [16]bool = @splat(false);
        const frames = p.strip().frames;
        while (p.mode == .roll) : (p.update(.{ .x = 1 }, &overworld.solid)) {
            try std.testing.expect(p.frame() < p.strip().frames);
            seen[p.frame()] = true;
        }
        var shown: usize = 0;
        for (seen) |s| shown += @intFromBool(s);
        try std.testing.expectEqual(@as(usize, frames), shown);
    }
}

test "the cyborg has no weapon yet: attack keys do nothing, the dash works" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    for ([_]combat.Press{ .light, .heavy, .spell, .parry }) |press| {
        p.update(.{ .press = press }, &overworld.solid);
        try std.testing.expect(p.mode == .idle and p.events.started == null);
        try std.testing.expectEqual(combat.Press.none, p.buffered);
    }
    const x = p.pos[0];
    p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expect(p.mode == .roll and p.events.rolled);
    try std.testing.expectApproxEqAbs(x + forms.get(.cyborg).dash, p.pos[0], 0.001);
}

test "afterimages: three behind the cyborg's dash a stride apart, none for the others or at rest" {
    var p = Player.init(overworld.spawn);
    var found: [Player.trail_ticks / Player.trail_gap][2]f32 = undefined;
    p.form = .cyborg;
    try std.testing.expectEqual(@as(usize, 0), p.afterimages(&found, 1).len);
    p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expectEqual(@as(usize, 0), p.afterimages(&found, 1).len);
    var most: usize = 0;
    while (p.mode == .roll) : (p.update(.{ .x = 1 }, &overworld.solid)) {
        const shown = p.afterimages(&found, 1);
        most = @max(most, shown.len);
        for (shown, 0..) |at, i| {
            const gap = p.pos[0] - at[0];
            const strides: f32 = @floatFromInt((i + 1) * Player.trail_gap);
            const want = forms.get(.cyborg).dash * strides;
            try std.testing.expectApproxEqAbs(want, gap, 0.001);
        }
        if (shown.len == 3) for (p.afterimages(&found, 0), 0..) |at, i| {
            const strides: f32 = @floatFromInt((i + 1) * Player.trail_gap);
            const gap = p.prev_pos[0] - at[0];
            try std.testing.expectApproxEqAbs(forms.get(.cyborg).dash * strides, gap, 0.001);
        };
    }
    try std.testing.expectEqual(@as(usize, 3), most);
    try std.testing.expectEqual(@as(usize, 0), p.afterimages(&found, 1).len);
    for ([_]FormId{ .human, .wolf }) |id| {
        var q = Player.init(overworld.spawn);
        q.form = id;
        q.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        run(&q, .{ .x = 1 }, 8);
        try std.testing.expectEqual(@as(usize, 0), q.afterimages(&found, 1).len);
    }
}

test "the cyborg stands as one tile wide and is drawn on its own 2 by 3 tile cell" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    const size: art.Size = @bitCast(p.drawn(p.sprite()).size);
    try std.testing.expectEqual(@as(u8, 2), size.w);
    try std.testing.expectEqual(@as(u8, 3), size.h);
    try std.testing.expectEqual(@as(f32, 0), p.overhang());
}

test "the unarmed cyborg neither swaps nor shows the human's weapon; the human still swaps" {
    var p = Player.init(overworld.spawn);
    change_into(&p, .cyborg);
    const kept = p.weapon;
    run(&p, .{ .swap = true }, 1);
    try std.testing.expectEqual(kept, p.weapon);
    try std.testing.expect(!p.events.swapped);
    try std.testing.expect(!p.shape().armed);

    change_into(&p, .human);
    run(&p, .{ .swap = true }, 1);
    try std.testing.expect(kept != p.weapon);
}
