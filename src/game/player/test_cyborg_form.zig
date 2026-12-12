//! tests: the cyborg form and the morph key with the ring in the left hand

const std = @import("std");
const combat = @import("../fight/combat.zig");
const Player = @import("../Player.zig");
const art_cyborg = @import("../art/forms/cyborg.zig");
const engine = @import("engine");
const Form = @import("Form.zig");
const cyborg = @import("../fight/forms/cyborg.zig");
const look = @import("look.zig");
const overworld_grid = @import("../world/overworld/grid.zig");

const overworld = &@import("../world/overworld.zig").baked;
const empty: overworld_grid.Tiles.Solid = @splat(false);

fn run(p: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| p.update(input, &overworld.solid);
}

fn change_into(p: *Player, target: Form.FormId) void {
    p.form = if (target == .human) .wolf else .human;
    p.update(.{ .morph = true, .ring = target }, &overworld.solid);
    while (p.mode == .morph) p.update(.{}, &overworld.solid);
}

// FIXME: the first five tests are the morph key's and every form's, not the cyborg's, and
// Game/forms/test_cyborg.zig repeats the no ring case through the game: they go with the morph's
// tests. Two files share each of the names test_cyborg.zig and test_leopard.zig (here and
// Game/): one name per topic game wide
test "no ring in the left hand: the morph key changes nothing and says so" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true }, &overworld.solid);
    try std.testing.expect(p.events.no_ring and p.mode == .idle and p.form == .human);
    try std.testing.expect(!p.events.morphing);
}

test "a tap with a ring changes into its form, a tap changes back, ring or not" {
    for ([_]Form.FormId{ .wolf, .cyborg }) |id| {
        var p = Player.init(overworld.spawn);
        p.update(.{ .morph = true, .ring = id }, &overworld.solid);
        try std.testing.expectEqual(id, p.morph_to);
        try std.testing.expect(p.invulnerable());
        while (p.mode == .morph) p.update(.{}, &overworld.solid);
        try std.testing.expectEqual(id, p.form);
        p.update(.{ .morph = true }, &overworld.solid);
        try std.testing.expect(!p.events.no_ring);
        try std.testing.expectEqual(Form.FormId.human, p.morph_to);
        while (p.mode == .morph) p.update(.{}, &overworld.solid);
        try std.testing.expectEqual(Form.FormId.human, p.form);
    }
}

test "a ring changed mid change, or a push, never turns the change" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true, .ring = .wolf }, &overworld.solid);
    run(&p, .{ .ring = .cyborg, .x = 1, .morph = true }, 5);
    try std.testing.expectEqual(Form.FormId.wolf, p.morph_to);
    while (p.mode == .morph) p.update(.{ .ring = .cyborg }, &overworld.solid);
    try std.testing.expectEqual(Form.FormId.wolf, p.form);
}

test "the cyborg draws its own cells in every mode and keeps the morph strip of its change" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    for (std.enums.values(engine.Strip.Dir)) |d| {
        p.dir = d;
        p.mode = .idle;
        try std.testing.expectEqual(art_cyborg.look.idle.get(d), look.strip(&p));
        p.mode = .walk;
        try std.testing.expectEqual(art_cyborg.look.move.get(d), look.strip(&p));
        p.mode = .run;
        try std.testing.expectEqual(art_cyborg.look.run.get(d), look.strip(&p));
        p.mode = .roll;
        try std.testing.expectEqual(art_cyborg.look.roll.get(d), look.strip(&p));
    }
    p.mode = .morph;
    p.morph_to = .human;
    try std.testing.expectEqual(art_cyborg.morph, look.strip(&p));
    p.form = .human;
    p.morph_to = .cyborg;
    try std.testing.expectEqual(art_cyborg.morph, look.strip(&p));
}

test "every mode of every form shows a frame its strip has, the whole dash through" {
    for (std.enums.values(Form.FormId)) |id| {
        var p = Player.init(overworld.spawn);
        p.form = id;
        p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        var seen: [16]bool = @splat(false);
        const frames = look.strip(&p).frames;
        while (p.mode == .roll) : (p.update(.{ .x = 1 }, &overworld.solid)) {
            try std.testing.expect(look.frame(&p) < look.strip(&p).frames);
            seen[look.frame(&p)] = true;
        }
        var shown: usize = 0;
        for (seen) |s| shown += @intFromBool(s);
        try std.testing.expectEqual(@as(usize, frames), shown);
    }
}

test "afterimages: three behind the cyborg's dash a stride apart, none for the others or at rest" {
    var p = Player.init(overworld.spawn);
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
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
            const want = Form.forms.get(.cyborg).dash * strides;
            try std.testing.expectApproxEqAbs(want, gap, 0.001);
        }
        if (shown.len == 3) for (p.afterimages(&found, 0), 0..) |at, i| {
            const strides: f32 = @floatFromInt((i + 1) * Player.trail_gap);
            const gap = p.prev_pos[0] - at[0];
            try std.testing.expectApproxEqAbs(Form.forms.get(.cyborg).dash * strides, gap, 0.001);
        };
    }
    try std.testing.expectEqual(@as(usize, 3), most);
    try std.testing.expectEqual(@as(usize, 0), p.afterimages(&found, 1).len);
    for ([_]Form.FormId{ .human, .wolf }) |id| {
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
    const size: engine.layout.Size = @bitCast(look.drawn(&p, look.sprite(&p)).size);
    try std.testing.expectEqual(@as(u8, 2), size.w);
    try std.testing.expectEqual(@as(u8, 3), size.h);
    try std.testing.expectEqual(@as(f32, 0), look.overhang(&p));
}

test "the cyborg's attack keys: the saber chops, then thrusts; the dash works" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    try std.testing.expectEqual(combat.Weapon.beam_blue, p.fighter());
    p.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expect(p.mode == .attack and p.events.started == .light1);
    try std.testing.expectEqual(combat.Motion.chop, p.spec().motion);
    while (p.mode_ticks < p.spec().chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expectEqual(@as(?combat.Move, .light2), p.events.started);
    try std.testing.expectEqual(combat.Motion.thrust, p.spec().motion);
    while (p.mode == .attack) p.update(.{}, &overworld.solid);
    const x = p.pos[0];
    p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
    try std.testing.expect(p.mode == .roll and p.events.rolled);
    try std.testing.expectApproxEqAbs(x + Form.forms.get(.cyborg).dash, p.pos[0], 0.001);
}

test "the saber's level is its blade: blue, red, green" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    for (cyborg.beams, 1..) |w, level| {
        p.arms.levels.set(.saber, @intCast(level));
        try std.testing.expectEqual(w, p.fighter());
    }
}

test "the lance: the body eases ahead its distance over the blade's time, fast first" {
    for (cyborg.beams, 1..) |w, level| {
        var p = Player.init(.{ 30 * 16, 30 * 16 });
        p.form = .cyborg;
        p.dir = .right;
        p.arms.levels.set(.saber, @intCast(level));
        try std.testing.expectEqual(w, p.fighter());
        p.mode = .attack;
        p.move = .light2;
        p.mode_ticks = 0;
        const s = p.spec();
        const x0 = p.pos[0];
        var steps: [32]f32 = undefined;
        var n: usize = 0;
        while (p.mode == .attack and p.mode_ticks < s.windup + s.active) {
            const before = p.pos[0];
            p.update(.{}, &empty);
            if (p.mode_ticks > s.windup) {
                steps[n] = p.pos[0] - before;
                n += 1;
            }
        }
        try std.testing.expectApproxEqAbs(s.niche.lance, p.pos[0] - x0, 0.01);
        try std.testing.expect(steps[0] > 3 * steps[n - 1]);
        for (steps[1..n], steps[0 .. n - 1]) |b, a| try std.testing.expect(b <= a + 0.001);
    }
}

test "cannon and punch: the attack key held charges in any mode, the release goes off" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    p.arms.levels = cyborg.full;
    run(&p, .{ .swap = true }, 1);
    try std.testing.expectEqual(combat.Weapon.cannon, p.fighter());
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    try std.testing.expect(p.mode == .idle and p.events.started == null and p.arms.charge == 1);
    run(&p, .{ .attack_held = true, .x = 1, .run = true }, cyborg.charge_at[2]);
    try std.testing.expect(p.mode == .run and p.charge_level() == 3);
    p.update(.{ .x = 1, .run = true }, &overworld.solid);
    try std.testing.expectEqual(@as(?combat.Move, cyborg.release(3)), p.events.started);
    try std.testing.expectEqual(@as(u16, 0), p.arms.charge);
    while (p.mode == .attack) p.update(.{}, &overworld.solid);
    // a tap is level 1; the heavy key does nothing
    p.update(.{ .press = .heavy }, &overworld.solid);
    try std.testing.expect(p.mode == .idle and p.events.started == null);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    p.update(.{}, &overworld.solid);
    try std.testing.expectEqual(@as(?combat.Move, cyborg.release(1)), p.events.started);
}

test "a hold let go mid dash goes off as the dash ends" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    p.arms.held = .punch;
    p.arms.levels = cyborg.full;
    run(&p, .{ .attack_held = true }, cyborg.charge_at[1]);
    p.update(.{ .press = .roll, .x = 1, .attack_held = true }, &overworld.solid);
    try std.testing.expect(p.mode == .roll and p.charge_level() == 2);
    p.update(.{ .x = 1 }, &overworld.solid);
    try std.testing.expect(p.mode == .roll and p.buffered == .light);
    while (p.mode == .roll) p.update(.{}, &overworld.solid);
    try std.testing.expectEqual(@as(?combat.Move, cyborg.release(2)), p.events.started);
}

test "a hold never goes past the arm's level" {
    var p = Player.init(overworld.spawn);
    p.form = .cyborg;
    p.arms.held = .cannon;
    p.arms.levels.set(.cannon, 2);
    run(&p, .{ .attack_held = true }, 1000);
    try std.testing.expectEqual(@as(u3, 2), p.charge_level());
    p.update(.{}, &overworld.solid);
    try std.testing.expectEqual(@as(?combat.Move, cyborg.release(2)), p.events.started);
}

test "the swap key cycles the cyborg's owned arms, never the human's; the human still swaps" {
    var p = Player.init(overworld.spawn);
    change_into(&p, .cyborg);
    const kept = p.weapon;
    try std.testing.expect(p.armed() and p.arms.held == .saber);
    for ([_]cyborg.Arm{ .cannon, .punch, .saber }) |want| {
        run(&p, .{ .swap = true }, 1);
        try std.testing.expect(p.events.swapped and p.arms.held == want);
    }
    p.arms.levels.set(.punch, 0);
    run(&p, .{ .swap = true }, 1);
    run(&p, .{ .swap = true }, 1);
    try std.testing.expectEqual(cyborg.Arm.saber, p.arms.held);
    try std.testing.expectEqual(kept, p.weapon);

    change_into(&p, .human);
    run(&p, .{ .swap = true }, 1);
    try std.testing.expect(kept != p.weapon);
}
