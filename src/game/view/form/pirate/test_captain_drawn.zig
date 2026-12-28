//! tests: the captain drawn out of states set by hand: all it has, where it is, within its sprites

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Ground = @import("Ground.zig");
const Sorted = @import("engine:Sorted.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../../Game.zig");
const view_form_pirate_captain = @import("captain.zig");
const GameView = @import("../../../View.zig");
const Lookout = @import("captain/Lookout.zig");
const bent_foe = @import("captain/bent_foe.zig");
const her_room = @import("captain/her_room.zig");
const in_his_hands = @import("captain/in_his_hands.zig");
const cull = @import("engine:cull.zig");
const view_mob = @import("../../mob.zig");
const lighting = @import("../../../world/lighting.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const entity_mob = @import("../../../entity/mob.zig");
const base_run = @import("../../../art/base/run.zig");
const Patch = @import("../../../art/form/pirate/captain/Patch.zig");
const Ship = @import("../../../art/form/pirate/captain/Ship.zig");
const Arms = @import("../../../system/weapon/Captain/Arms.zig");
const Falls = @import("../../../system/weapon/Captain/Falls.zig");
const PoleInHands = @import("../../../system/weapon/Captain/PoleInHands.zig");
const Strikes = @import("../../../system/weapon/Captain/Strikes.zig");
const test_util = @import("../../../system/test_util.zig");
const test_wheel = @import("../../../system/weapon/test_wheel.zig");

const t = std.testing;
const Buffers = Sorted.Buffers(view_form_pirate_captain.max_sprites * 3, Ground.max_shades);
pub const now = 1000;
const dirs = [_]Dir{ .right, .down, .left, .up };

/// he stands with the captain's hat on, nothing of it awake yet but the pole in his hands
pub fn captain_of(level: u2, dir: Dir) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .scarf;
    game.player.hats.levels.set(.scarf, level);
    game.skilltree.set_blade_level(.captain, level);
    game.player.gain = level - 1;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    game.tick = now + 1;
    game.runs.captain = .{ .awake = true };
    return game;
}

pub fn feet(game: *const Game) [2]f32 {
    return fixed.px_float(game.player.feet_middle());
}

pub fn beside(game: *const Game, off: [2]f32) [2]f32 {
    const at = feet(game);
    return .{ at[0] + off[0], at[1] + off[1] };
}

/// `ahead` of him by the way he looks, `right` of that way
pub fn before(game: *const Game, ahead: f32, right: f32) [2]f32 {
    const way = game.player.dir.ahead();
    return beside(game, .{ way[0] * ahead - way[1] * right, way[1] * ahead + way[0] * right });
}

/// foe i `off` his feet, standing
pub fn stands(game: *Game, i: usize, kind: entity_mob.Kind, off: [2]f32) void {
    const at = beside(game, off);
    game.mobs.n = @intCast(@max(game.mobs.n, i + 1));
    test_util.become(game, i, kind);
    game.mobs.hp[i] = 10_000;
    game.mobs.shield[i] = .{ .cracks = 3 };
    test_util.still(game, i);
    game.mobs.face[i] = .{ -fixed.one, 0 };
    game.mobs.pos[i] = .{ 0, 0 };
    const own = fixed.px(game.mobs.feet(i));
    const whole: @Vector(2, i32) = .{ @intFromFloat(at[0]), @intFromFloat(at[1]) };
    game.mobs.pos[i] = fixed.from_px(whole - own);
}

/// she lies where his way of looking puts her, `frames` after she was called
pub fn called(game: *Game, frames: u32) void {
    const captain = &game.runs.captain;
    const level = @max(1, game.player.hats.levels.get(.scarf));
    const long: f64 = @floatFromInt(Ship.lengths[level - 1]);
    const at = Lookout.ground(feet(game));
    const left = game.player.dir == .left;
    const side: f64 = if (left) -1 else 1;
    const upright = game.player.dir == .down or game.player.dir == .up;
    const ahead = if (upright) -long / 2 else Ship.stern_ahead[level - 1];
    const over: f64 = if (game.player.dir == .up) 30 else 0;
    captain.ship = .init(level, .{ at[0] + side * ahead, at[1] - Ship.waterline - over }, left);
    captain.there = true;
    captain.ship.come();
    for (0..frames) |_| captain.ship.step();
}

/// the fire in the grass, burning since long ago
pub fn burns(game: *Game, at: [2]f32, stage: usize) void {
    const captain = &game.runs.captain;
    captain.patch = .init(Lookout.wide(at), @max(1, game.player.hats.levels.get(.scarf)));
    captain.lit = true;
    const patch = &captain.patch;
    patch.wants = Patch.radii[stage - 1];
    for (0..30) |_| patch.step(Lookout.wide(at), Lookout.wide(at));
}

/// her salvo `stage`, its first gun `ago` ticks gone: as system/weapon/Captain.zig says
pub fn salvo(game: *Game, at: [2]f32, stage: u2, ago: u32, hot: bool) void {
    const captain = &game.runs.captain;
    const level = @max(1, game.player.hats.levels.get(.scarf));
    const ship = &captain.ship;
    const count = 1 + 2 * @as(usize, stage);
    const first = ship.run_out(count, 0);
    const half = captain.patch.radius * 0.78;
    const fires_at = game.tick - 1 - ago;
    captain.salvo = .{
        .stage = stage,
        .at = at,
        .radius = @floatCast(captain.patch.radius),
        .half = @floatCast(half),
        .hot = hot,
        .fires_at = fires_at,
        .lands_at = fires_at + 40,
    };
    const spot = Lookout.ground(at);
    for (0..count) |k| {
        const share = @as(f64, @floatFromInt(k)) / @as(f64, @floatFromInt(count - 1)) - 0.5;
        const middle = @abs(@as(i32, @intCast(k)) - @as(i32, @intCast(count / 2)));
        const waits: u32 = @intCast(if (stage < 3) 4 * k else 4 * @as(usize, 3 - middle) / 2);
        const tick = fires_at + waits;
        const to = [2]f64{
            spot[0] + share * 2 * half,
            spot[1] + ([3]f64{ 0, 5, -4 })[k % 3],
        };
        if (tick >= game.tick) continue;
        captain.guns.fire(tick, .{
            .level = level,
            .from = ship.mouth(first + k),
            .line = ship.line(),
            .to = to,
            .ploughs = 3 + 2 * @as(u32, stage),
            .hot = hot,
        });
        const size = 0.8 + 0.2 * @as(f64, @floatFromInt(stage));
        if (game.tick - 1 - tick < 24) ship.fire(first + k, size);
        if (tick + 12 < game.tick) captain.marks.leave(tick + 12, 0, .{
            .kind = .flare,
            .at = .{ @floatCast(to[0]), @floatCast(to[1] - Lookout.soles_px) },
            .up = 5,
            .power = if (hot) .ball else .ship,
            .size = ([3]f32{ 0.5, 0.6, 0.7 })[level - 1],
            .wide = 1.3,
        });
    }
}

/// what the third salvo leaves as its last ball is in, `ago` ticks gone
pub fn lands(game: *Game, at: [2]f32, ago: u32) void {
    const marks = &game.runs.captain.marks;
    const then = game.tick - 1 - ago;
    marks.leave(then, 0, .{ .kind = .shock, .at = at, .size = 46, .power = .ship });
    marks.leave(then, 0, .{ .kind = .crown, .at = at, .size = 1.5, .hot = true });
    marks.leave(then, 0, .{ .kind = .scorch, .at = at, .size = 17 });
    marks.leave(then, 0, .{
        .kind = .flare,
        .at = at,
        .up = 3,
        .size = 1.7,
        .wide = 1.25,
        .high = 48,
        .life = 5,
    });
    const slabs = [_][2]f32{ .{ -24, 0 }, .{ -14, 6 }, .{ 15, 6 }, .{ 25, 0 }, .{ 6, 8 } };
    for (slabs) |off| marks.leave(then, 0, .{
        .kind = .slab,
        .at = .{ at[0] + off[0], at[1] + off[1] },
        .look = .{ if (off[0] > 0) 1 else -1, 0 },
        .size = 9,
    });
    for ([_]f32{ -0.5, 0.5 }) |side| marks.leave(then, 0, .{
        .kind = .coals,
        .at = .{ at[0] + side * 21, at[1] - 4 * side },
        .life = 24,
        .high = 7.5,
    });
}

/// slot k: an arm out of the ground since `frames`, in what it does
pub fn arm(
    game: *Game,
    k: usize,
    deed: Arms.Deed,
    at: [2]f32,
    look: [2]f64,
    frames: u32,
) *Arms.Arm {
    const own = &game.runs.captain.arms.list[k];
    const level = @max(1, game.player.hats.levels.get(.scarf));
    own.* = .{
        .live = true,
        .deed = deed,
        .level = level,
        .tick = game.tick - 1 - 2 * frames,
        .kraken = .init(Lookout.wide(at), look, level, 1, @intCast(k)),
    };
    const kraken = &own.kraken;
    for (0..frames) |frame| {
        const left = frames - frame;
        switch (deed) {
            .slams => if (left == 11) kraken.take(.rear, 0.16) else if (left == 4)
                kraken.take(.down, 0.42),
            .lifts, .holds_up => if (left == 18) kraken.take(.grab, 0.3) else if (left == 12)
                kraken.take(.high, 0.15),
            .ties => if (left == 14) kraken.take(.legs, 0.3),
            .sinks => if (left == 8) kraken.sink(),
        }
        kraken.step();
    }
    return own;
}

/// as arm(), foe `mob` in it as the rules hold it
pub fn holds(game: *Game, k: usize, deed: Arms.Deed, at: [2]f32, mob: u8) void {
    const own = arm(game, k, deed, at, .{ 1, 0 }, 40);
    own.mob = mob;
    own.closed = game.tick - 1 - 24;
    const hangs = own.kraken.middle();
    own.hangs = .{ @floatCast(hangs.at[0]), @floatCast(hangs.at[1] - 0.4) };
    own.lift = @floatCast(@max(0, hangs.up - 7));
    own.feet = own.hangs;
}

const Drawn = struct {
    items: @FieldType(Sorted, "items"),
    // his own feet
    at: [2]f32,
    // runs of the ground in shade
    shades: usize,

    fn of(buffers: *Buffers, game: *const Game) Drawn {
        return seen_at(buffers, game, .{});
    }

    fn seen_at(buffers: *Buffers, game: *const Game, look: GameView) Drawn {
        const at = feet(game);
        var sorted = buffers.sorted();
        const cam = [2]f32{ at[0] - 213, at[1] - 120 };
        view_form_pirate_captain.add(&sorted, game, look, cam);
        return .{ .items = buffers.items[0..sorted.n], .at = at, .shades = sorted.n_ground };
    }

    // sprites within `px` of a place `off` his feet
    fn near(drawn: Drawn, off: [2]f32, px: f32) usize {
        var n: usize = 0;
        for (drawn.items) |item| {
            const x = item.s.x - drawn.at[0] - off[0];
            const y = item.s.y + base_run.row - drawn.at[1] - off[1];
            n += @intFromBool(@abs(x) < px and @abs(y) < px);
        }
        return n;
    }

    // the line of the field nearest to us, farthest from us it is drawn at within `px` of a place
    fn lines(drawn: Drawn, off: [2]f32, px: f32) [2]f32 {
        var out = [2]f32{ -std.math.inf(f32), std.math.inf(f32) };
        for (drawn.items) |item| {
            const x = item.s.x - drawn.at[0] - off[0];
            const y = item.s.y + base_run.row - drawn.at[1] - off[1];
            if (@abs(x) >= px or @abs(y) >= px) continue;
            out = .{ @max(out[0], item.key - drawn.at[1]), @min(out[1], item.key - drawn.at[1]) };
        }
        return out;
    }

    fn colored(drawn: Drawn, colors: []const palette.Color) usize {
        var n: usize = 0;
        for (drawn.items) |item| for (colors) |color| {
            n += @intFromBool(@as(layout.Size, @bitCast(item.s.size)).tint == @backingInt(color));
        };
        return n;
    }

    fn hash(drawn: Drawn) u64 {
        var sum: u64 = 0;
        for (drawn.items) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            const own = [4]i32{
                @intFromFloat(item.s.x - drawn.at[0]),
                @intFromFloat(item.s.y - drawn.at[1]),
                @intFromFloat(@round(item.key - drawn.at[1])),
                size.tint,
            };
            sum = sum *% 0x100000001b3 +% std.hash.Wyhash.hash(0, std.mem.asBytes(&own));
        }
        return sum;
    }
};

test "captain drawn: asleep it draws nothing; awake the pole is his alone, gone as he blinks" {
    var buffers: Buffers = .{};
    for (dirs) |dir| for (1..4) |level| {
        var game = captain_of(@intCast(level), dir);
        try t.expect(Drawn.of(&buffers, &game).near(.{ 0, -16 }, 44) > 30);
        game.vitals.hurt_cool = 4;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
        game.vitals.hurt_cool = 0;
        for ([_]@TypeOf(game.player.hats.set){ .navy, .tricorn, .bicorn, .feather }) |hat| {
            game.player.hats.set = hat;
            for ([_]@TypeOf(game.player.mode){ .idle, .run, .attack }) |mode| {
                game.player.mode = mode;
                try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
            }
        }
        game.player.mode = .idle;
        game.player.hats.set = .scarf;
        game.runs.captain.awake = false;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    };
}

test "captain drawn: every mark is seen where it was left, then gone" {
    var buffers: Buffers = .{};
    for (std.enums.values(Strikes.Kind)) |kind| for (1..4) |level| {
        var game = captain_of(@intCast(level), .right);
        game.player.hats.set = .navy;
        const marks = &game.runs.captain.marks;
        marks.leave(now, 0, .{
            .kind = kind,
            .at = beside(&game, .{ 60, 10 }),
            .up = if (kind == .spit or kind == .flake) 12 else 2,
            .level = @intCast(level),
            .size = switch (kind) {
                .scorch, .shock => 14,
                .cut => 4,
                .slab => 8,
                .spit, .flake, .flare, .coals, .scratch, .crown, .splash => 1,
                .thud, .water, .crater, .hole => 1,
            },
            .count = if (kind == .crater) 5 else 0,
            .life = if (kind == .coals or kind == .slab) 22 else 0,
            .high = if (kind == .coals) 9 else 0,
        });
        const lies_only = switch (kind) {
            .scorch, .scratch, .shock, .cut => true,
            .spit, .flake, .flare, .coals, .crown, .splash => false,
            .slab, .thud, .water, .crater, .hole => false,
        };
        var most: usize = 0;
        var stood = false;
        for (0..80) |frame| {
            game.tick = now + 1 + 2 * @as(u32, @intCast(frame));
            const drawn = Drawn.of(&buffers, &game);
            if (marks.list[0].age(game.tick - 1) == null)
                try t.expectEqual(0, drawn.items.len);
            most = @max(most, drawn.near(.{ 60, 4 }, 44));
            stood = stood or drawn.lines(.{ 60, 4 }, 44)[0] > 0;
            try t.expectEqual(drawn.items.len, drawn.near(.{ 60, 4 }, 110));
        }
        errdefer std.debug.print("{t} {d}: {d}\n", .{ kind, level, most });
        try t.expectEqual(!lies_only, stood);
        try t.expect(most > if (kind == .flake or kind == .water) @as(usize, 0) else 4);
    };
}

test "captain drawn: the pole is seen in his hands in every move, behind him where it is marked" {
    var buffers: Buffers = .{};
    const moves = [_]pirate_pack.Move{
        .idle,       .walk,      .run,   .hurt,  .stab, .swing, .butt, .glass, .call, .tap,
        .glass_hold, .glass_let, .steer, .order, .let,  .tired,
    };
    for (1..4) |level| for (dirs) |dir| {
        const game = captain_of(@intCast(level), dir);
        const at = feet(&game);
        var tubes: usize = 0;
        for (moves) |move| for (0..24) |frame| {
            const one = player_form_pirate.posed_to(&game.player, move, @intCast(frame * 2), dir);
            var sorted = buffers.sorted();
            var seen: Lookout = undefined;
            seen.read(&sorted, &game, .{}, .{ at[0] - 213, at[1] - 120 });
            seen.held = PoleInHands.of(&game.player, one, now);
            const held = &seen.held.?;
            const man: f32 = @floatCast(seen.man());
            in_his_hands.draw(&seen, .before);
            const before_him = sorted.n;
            for (sorted.items[0..before_him]) |item| try t.expect(item.key > man);
            in_his_hands.draw(&seen, .behind);
            for (sorted.items[before_him..sorted.n]) |item| try t.expect(item.key < man);
            const whole = if (held.behind) sorted.n - before_him else before_him;
            errdefer std.debug.print("{t} {t} {d}: {d}\n", .{ move, dir, frame, whole });
            try t.expect(whole > 12);
            tubes += @intFromBool(held.spyglass != null);
        };
        try t.expect(tubes > 20);
    };
}

test "captain drawn: up on a ledge he has the pole with him, its arm still ends on the ground" {
    var buffers: Buffers = .{};
    var game = captain_of(3, .right);
    const low = Drawn.of(&buffers, &game);
    const from = low.items[0].s.y;
    const count = low.items.len;
    game.player.arms.lift = fixed.from_px(.{ 0, 9 })[1];
    const high = Drawn.of(&buffers, &game);
    try t.expectEqual(from - 9, high.items[0].s.y);
    try t.expect(@abs(@as(i32, @intCast(count)) - @as(i32, @intCast(high.items.len))) < 9);
}

test "captain drawn: between two ticks what he holds goes with him, ship, arms and shots do not" {
    var buffers: [2]Buffers = .{ .{}, .{} };
    var game = captain_of(3, .right);
    game.player.prev_pos = game.player.pos - fixed.from_px(.{ 4, 0 });
    for ([_]enum { pole, ship, arm, ball }{ .pole, .ship, .arm, .ball }, 0..) |what, i| {
        game.runs.captain = .{ .awake = true };
        game.player.hats.set = if (what == .pole) .scarf else .navy;
        switch (what) {
            .pole => {},
            .ship => called(&game, 40),
            .arm => _ = arm(&game, 0, .slams, before(&game, 40, 4), .{ 1, 0 }, 30),
            .ball => {
                const ball = game.runs.captain.falls.room().?;
                ball.* = .{ .live = true, .tick = now - 12, .at = before(&game, 40, 0) };
            },
        }
        const still = Drawn.seen_at(&buffers[0], &game, .{ .draw_t = 1 });
        const goes = Drawn.seen_at(&buffers[1], &game, .{ .draw_t = 0 });
        try t.expectEqual(still.items.len, goes.items.len);
        for (still.items, goes.items) |a, b| try t.expectEqual(
            a.s.x - @as(f32, if (i == 0) 4 else 0),
            b.s.x,
        );
    }
}

test "captain drawn: an arm in each deed, level and way is there, sunk it is gone" {
    var buffers: Buffers = .{};
    for (std.enums.values(Arms.Deed)) |deed| for (1..4) |level| for ([_][2]f64{
        .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 },
    }) |look| {
        var game = captain_of(@intCast(level), .right);
        game.player.hats.set = .navy;
        const own = arm(&game, 0, deed, beside(&game, .{ 60, 10 }), look, 30);
        const drawn = Drawn.of(&buffers, &game);
        try t.expect(drawn.near(.{ 60, 10 }, 24) > 20);
        try t.expect(drawn.lines(.{ 60, 10 }, 24)[1] < -200);
        own.kraken.sink();
        for (0..60) |_| own.kraken.step();
        try t.expect(own.kraken.over());
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    };
}

test "captain drawn: an arm beats one down before him, holds one up behind him, ties one's shins" {
    var buffers: Buffers = .{};
    for ([_]Arms.Deed{ .lifts, .holds_up, .ties }) |deed| {
        var game = captain_of(3, .right);
        game.player.hats.set = .navy;
        const kind: entity_mob.Kind = if (deed == .ties) test_util.big else .crab;
        stands(&game, 0, kind, .{ 60, 10 });
        holds(&game, 0, deed, beside(&game, .{ if (deed == .ties) 40 else 46, 12 }), 0);
        const own = &game.runs.captain.arms.list[0];
        if (deed == .ties) own.feet = beside(&game, .{ 60, 10 }) else {
            const at = feet(&game);
            stands(&game, 0, kind, .{ own.hangs[0] - at[0], own.hangs[1] - at[1] });
        }
        const foe = cull.feet(view_mob.sprite(&game, 0)) - feet(&game)[1];
        const lines = Drawn.of(&buffers, &game).lines(.{ 56, 0 }, 40);
        errdefer std.debug.print("{t}: foe {d}, {any}\n", .{ deed, foe, lines });
        try t.expectEqual(deed != .holds_up, lines[0] > foe);
        // bands and nothing else are gone once he is free and the arm is down
        if (deed != .ties) continue;
        const tied = Drawn.of(&buffers, &game).near(.{ 60, 6 }, 14);
        own.closed = null;
        try t.expect(Drawn.of(&buffers, &game).near(.{ 60, 6 }, 14) < tied);
    }
}

test "captain drawn: a ball's shade is there before it is seen, it falls over all, then is gone" {
    var buffers: Buffers = .{};
    for (std.enums.values(Falls.Kind)) |kind| for (1..7) |way| {
        const level = (way + 1) / 2;
        const left = way % 2 == 0;
        var game = captain_of(@intCast(level), .right);
        game.player.hats.set = .navy;
        const ball = game.runs.captain.falls.room().?;
        ball.* = .{
            .live = true,
            .kind = kind,
            .level = @intCast(level),
            .tick = now + 10,
            .at = beside(&game, .{ 0, 10 }),
            .left = left,
        };
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
        game.tick = now + 11;
        const warns = Drawn.of(&buffers, &game);
        try t.expect(warns.shades > 2);
        try t.expectEqual(0, warns.near(.{ 0, -20 }, 20));
        game.tick = ball.lands_at() - 5;
        // he stands under it: before him all the same
        const falls = Drawn.of(&buffers, &game);
        try t.expect(falls.near(.{ if (left) 6 else -6, -20 }, 24) > 8);
        try t.expect(falls.lines(.{ 0, -16 }, 20)[0] > 1000);
        game.tick = ball.lands_at() + 3;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    };
}

test "captain drawn: her shots burn at her side, fly over all, plough on at their own line" {
    var buffers: Buffers = .{};
    for (1..4) |level| for (1..level + 1) |stage| for ([_]bool{ false, true }) |hot| {
        var game = captain_of(@intCast(level), .right);
        game.player.hats.set = .navy;
        called(&game, 40);
        const at = before(&game, 70, 0);
        burns(&game, at, stage);
        salvo(&game, at, @intCast(stage), 6, hot);
        const captain = &game.runs.captain;
        captain.there = false;
        captain.lit = false;
        captain.salvo = null;
        const flies = Drawn.of(&buffers, &game);
        try t.expect(flies.lines(.{ 70, -40 }, 60)[0] > 1000);
        try t.expect(flies.lines(.{ 70, -40 }, 60)[1] < -1000);
        // the last of them is down
        game.tick += 2 * 14;
        const ploughs = Drawn.of(&buffers, &game);
        try t.expect(ploughs.items.len > 30);
        const lines = ploughs.lines(.{ 70, 20 }, 60);
        try t.expect(lines[0] > 5 and lines[0] < 100 and lines[1] < -1000);
        game.tick += 2 * 60;
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    };
}

test "captain drawn: she is there on all her ways, level and facing, behind all, then gone" {
    var buffers: Buffers = .{};
    for (1..4) |level| for (dirs) |dir| for ([_]bool{ false, true }) |taps| {
        var game = captain_of(@intCast(level), dir);
        game.player.hats.set = .navy;
        called(&game, 0);
        const ship = &game.runs.captain.ship;
        if (taps) {
            ship.* = .init(ship.level, ship.at, ship.left);
            ship.nose();
        }
        const middle = [2]f32{
            @floatCast(ship.at[0] - feet(&game)[0]),
            @floatCast(ship.at[1] - feet(&game)[1]),
        };
        for (0..120) |frame| {
            if (!taps and frame == 60) ship.leave();
            ship.step();
            if (ship.gone()) break;
            if (frame < 4 or frame % 3 != 0 or ship.look.tear > 0.8) continue;
            const drawn = Drawn.of(&buffers, &game);
            errdefer std.debug.print("{d} {t} {d}: {d}\n", .{ level, dir, frame, drawn.items.len });
            try t.expect(drawn.items.len > 80 and drawn.near(middle, 150) > 80);
            for (drawn.items) |item| try t.expect(item.key - drawn.at[1] < -1000);
        }
        try t.expect(ship.gone());
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    };
}

test "captain drawn: the cloud kept from another ship leaves no px in hers" {
    var buffers: Buffers = .{};
    var alone: [2]u64 = undefined;
    for (0..2) |round| {
        // as after a dump is loaded in another game, then one ship right after the other
        her_room.load();
        for ([_]u2{ 3, 2 }, 0..) |level, i| {
            if (round == 0) her_room.load();
            var game = captain_of(level, if (i == 0) .right else .left);
            called(&game, 12);
            _ = Drawn.of(&buffers, &game);
            game.runs.captain.ship.step();
            const own = Drawn.of(&buffers, &game).hash();
            if (round == 0) alone[i] = own else try t.expectEqual(alone[i], own);
        }
    }
}

test "captain drawn: his hull and ports are in the smallest view, up the field her keel hangs in" {
    const ship_hull = @import("../../../art/form/pirate/captain/ship/ship_hull.zig");
    for (1..4) |level| for ([_]Dir{ .right, .up }) |dir| {
        var game = captain_of(@intCast(level), dir);
        called(&game, 40);
        const top = feet(&game)[1] - 90;
        const ship = &game.runs.captain.ship;
        for (0..ship_hull.ports[level - 1]) |i| try t.expect(ship.mouth(i)[1] > top);
        // its deck lies 23 px over the water
        try t.expectEqual(dir == .right, ship.line() - 23 - 16 > top);
    };
}

test "captain drawn: by night fire, coals and lanterns burn, wood, cloth, cloud and turf darken" {
    var buffers: Buffers = .{};
    var game = captain_of(3, .right);
    const at = before(&game, 70, 0);
    called(&game, 40);
    burns(&game, at, 3);
    salvo(&game, at, 3, 30, false);
    lands(&game, at, 6);
    _ = arm(&game, 0, .slams, before(&game, 100, 10), .{ 1, 0 }, 30);
    var burn: [16]usize = @splat(0);
    var dark: [16]usize = @splat(0);
    for (Drawn.of(&buffers, &game).items) |item| {
        const size: layout.Size = @bitCast(item.s.size);
        (if (size.unlit) &burn else &dark)[@as(u4, @truncate(size.tint))] += 1;
    }
    for ([_]palette.Color{ .green, .lime, .navy, .blue, .rust }) |color| {
        errdefer std.debug.print("{t}\n", .{color});
        try t.expect(dark[@backingInt(color)] > 5);
    }
    for ([_]palette.Color{ .green, .lime }) |color|
        try t.expectEqual(0, burn[@backingInt(color)]);
    for ([_]palette.Color{ .red, .orange, .sand }) |color|
        try t.expect(burn[@backingInt(color)] > 30);

    var out: [layout.max_lights]layout.Light = undefined;
    const night = lighting.sun(23);
    const lit = view_form_pirate_captain.lights(&game, night, &out);
    try t.expect(lit > 4);
    // the salvo, over the patch
    var brightest = out[0];
    for (out[0..lit]) |light| if (light.radius > brightest.radius) {
        brightest = light;
    };
    try t.expect(@abs(brightest.x - at[0]) < 30 and brightest.radius > 35);
    try t.expectEqual(0, view_form_pirate_captain.lights(&game, lighting.sun(12), &out));
    try t.expectEqual(1, view_form_pirate_captain.lights(&game, night, out[0..1]));
    // the patch alone, a light in its middle; let go of it is dark
    game.player.hats.set = .navy;
    game.runs.captain.marks = .{};
    game.runs.captain.guns = .{};
    try t.expectEqual(1, view_form_pirate_captain.lights(&game, night, &out));
    try t.expectApproxEqAbs(at[0], out[0].x, 1);
    game.runs.captain.patch.lit = false;
    try t.expectEqual(0, view_form_pirate_captain.lights(&game, night, &out));
    game.player.hats.set = .scarf;
    // alone the pole is a faint light at his feet
    game.runs.captain = .{ .awake = true };
    try t.expectEqual(1, view_form_pirate_captain.lights(&game, night, &out));
    try t.expect(out[0].radius < 20 and @abs(out[0].x - feet(&game)[0]) < 30);
}

test "captain drawn: on sand torn turf and every shade are no green" {
    var buffers: Buffers = .{};
    var game = captain_of(3, .right);
    const sandy = for (&game_overworld.grids.surface, 0..) |surface, i| {
        if (surface != .sand) continue;
        const corner = game_overworld.tile_corner(i);
        const whole = for (0..7 * 5) |k| {
            const at = [2]f32{
                corner[0] + (@as(f32, @floatFromInt(k % 7)) - 3) * layout.tile_px,
                corner[1] + (@as(f32, @floatFromInt(k / 7)) - 2) * layout.tile_px,
            };
            if (at[0] < 0 or at[1] < 0) break false;
            const tile = game_overworld.tile_index(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
            if (game_overworld.grids.surface[tile] != .sand) break false;
        } else true;
        if (whole) break corner;
    } else return error.NoSuchGround;
    game.player.hats.set = .navy;
    game.player.pos = fixed.from_px(.{ @intFromFloat(sandy[0] - 60), @intFromFloat(sandy[1]) });
    const captain = &game.runs.captain;
    const at = [2]f32{ sandy[0] + 8, sandy[1] + 4 };
    for ([_]enum { patch, spot, ball, arm, scorch, scratch, cut }{
        .patch, .spot, .ball, .arm, .scorch, .scratch, .cut,
    }) |what| {
        captain.* = .{ .awake = true };
        switch (what) {
            .patch => burns(&game, at, 1),
            .spot => captain.spot = .{ .at = at, .since = now - 20 },
            .ball => captain.falls.list[0] = .{ .live = true, .tick = now - 4, .at = at },
            .arm => _ = arm(&game, 0, .slams, at, .{ 1, 0 }, 5),
            .scorch => captain.marks.leave(now, 0, .{ .kind = .scorch, .at = at, .size = 9 }),
            .scratch => captain.marks.leave(now, 0, .{ .kind = .scratch, .at = at }),
            .cut => captain.marks.leave(now, 0, .{ .kind = .cut, .at = at, .size = 5 }),
        }
        const drawn: Drawn = .of(&buffers, &game);
        errdefer std.debug.print("P {t}\n", .{what});
        try t.expect(drawn.items.len > 3);
        try t.expectEqual(0, drawn.colored(&.{ .green, .lime }));
        if (what == .arm) try t.expect(drawn.shades > 3);
    }
}

/// the middle of a field of water, one tile of it more on every side than any of his marks reaches
pub fn middle_of(water: *const world_grid.Tiles.Solid) ![2]f32 {
    return for (0..game_overworld.grids.surface.len) |i| {
        if (!water.isSet(i)) continue;
        const corner = game_overworld.tile_corner(i);
        const whole = for (0..9 * 7) |k| {
            const at = [2]f32{
                corner[0] + (@as(f32, @floatFromInt(k % 9)) - 4) * layout.tile_px,
                corner[1] + (@as(f32, @floatFromInt(k / 9)) - 3) * layout.tile_px,
            };
            if (at[0] < 0 or at[1] < 0) break false;
            const tile = game_overworld.tile_index(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) });
            if (!water.isSet(tile)) break false;
        } else true;
        if (whole) break .{ corner[0] + 8, corner[1] + 4 };
    } else error.NoSuchWater;
}

test "captain drawn: on water no torn ground, no furrow, no earth; shade and fire stay" {
    const grids = game_overworld.grids;
    for ([_]*const world_grid.Tiles.Solid{ &grids.shallow, &grids.water }) |water|
        try nothing_of_earth(try middle_of(water));
}

fn nothing_of_earth(at: [2]f32) !void {
    var buffers: Buffers = .{};
    var game = captain_of(3, .right);
    game.player.hats.set = .navy;
    game.player.pos = fixed.from_px(.{ @intFromFloat(at[0] - 60), @intFromFloat(at[1]) });
    const captain = &game.runs.captain;
    for ([_]Strikes.Kind{ .scorch, .scratch, .cut, .shock }) |kind| {
        captain.* = .{ .awake = true };
        captain.marks.leave(now, 0, .{ .kind = kind, .at = at, .size = 9 });
        errdefer std.debug.print("P {t}\n", .{kind});
        try t.expectEqual(0, Drawn.of(&buffers, &game).items.len);
    }
    captain.* = .{ .awake = true };
    burns(&game, at, 1);
    try t.expect(Drawn.of(&buffers, &game).colored(&.{ .red, .orange }) > 3);
    captain.* = .{ .awake = true };
    captain.falls.list[0] = .{ .live = true, .tick = now - 4, .at = at };
    try t.expect(Drawn.of(&buffers, &game).items.len > 3);
    captain.* = .{ .awake = true };
    called(&game, 40);
    const ship = Drawn.of(&buffers, &game);
    try t.expectEqual(0, ship.colored(&.{ .green, .lime }));
    try t.expect(ship.shades > 3);
    captain.* = .{ .awake = true };
    captain.guns.fire(now - 2 * 20, .{
        .from = .{ at[0], at[1] - 60 },
        .to = .{ at[0], at[1] },
        .line = at[1] - 40,
        .level = 3,
        .ploughs = 7,
    });
    try t.expectEqual(0, Drawn.of(&buffers, &game).colored(&.{ .wine, .rust, .green, .lime }));
}

test "captain drawn: pressed a foe is flat, rises, stands; held up it is off the ground and leans" {
    var buffers: Buffers = .{};
    var game = captain_of(3, .right);
    stands(&game, 0, .crab, .{ 60, 0 });
    const plain = view_mob.sprite(&game, 0);
    const key = cull.feet(plain);
    game.runs.captain.pressed.press(0, now);
    var last: usize = 0;
    var lowest: usize = 0;
    for (0..11) |frame| {
        game.tick = now + 1 + 2 * @as(u32, @intCast(frame));
        var sorted = buffers.sorted();
        try t.expect(view_form_pirate_captain.bent(&sorted, &game, 0, plain, key));
        var top = key;
        for (sorted.items[0..sorted.n]) |item| top = @min(top, item.s.y + base_run.row);
        const high: usize = @intFromFloat(key - top);
        try t.expect(high >= last and sorted.n < bent_foe.most_sprites);
        if (frame == 0) lowest = high;
        last = high;
    }
    try t.expect(lowest > 4 and last > lowest + lowest / 3);
    game.tick += 2;
    var sorted = buffers.sorted();
    try t.expect(!view_form_pirate_captain.bent(&sorted, &game, 0, plain, key));

    holds(&game, 1, .holds_up, beside(&game, .{ 46, 3 }), 0);
    var lifted = plain;
    view_form_pirate_captain.lift(&game, 0, &lifted);
    try t.expectEqual(plain.y - @round(game.runs.captain.arms.list[1].lift), lifted.y);
    var leans = [2]f32{ std.math.inf(f32), -std.math.inf(f32) };
    for (0..20) |frame| {
        game.tick = now + 41 + 2 * @as(u32, @intCast(frame));
        sorted = buffers.sorted();
        if (!view_form_pirate_captain.bent(&sorted, &game, 0, lifted, key)) continue;
        var top = sorted.items[sorted.n - 1].s;
        for (sorted.items[0..sorted.n]) |item| if (item.s.y < top.y) {
            top = item.s;
        };
        leans = .{ @min(leans[0], top.x), @max(leans[1], top.x) };
        try t.expect(sorted.n < bent_foe.most_sprites);
    }
    // a quarter px a px of height to each side
    try t.expect(leans[1] - leans[0] > 4 and leans[1] - leans[0] < 14);
}

/// her third salvo by gold and blue light among ten foes, two of them in arms
pub fn last_salvo(game: *Game, ago: u32) void {
    const wide = game.player.dir == .right or game.player.dir == .left;
    const up_or_down: f32 = if (game.player.dir == .down) 48 else 42;
    const ahead = if (wide) 100 else up_or_down;
    const at = before(game, ahead, 0);
    called(game, 80);
    burns(game, at, 3);
    for (0..10) |i| {
        const k: f32 = @floatFromInt(i);
        const spot = before(game, ahead + 9 * (k - 5), @mod(k * 17, 60) - 30);
        const own = feet(game);
        const kind: entity_mob.Kind = if (i == 1) .banger else .crab;
        stands(game, i, kind, .{ spot[0] - own[0], spot[1] - own[1] });
    }
    holds(game, 0, .holds_up, .{ at[0] - 20, at[1] + 2 }, 0);
    holds(game, 1, .ties, .{ at[0] + 10, at[1] + 6 }, 1);
    salvo(game, at, 2, ago + 50, true);
    salvo(game, at, 3, ago, true);
    if (ago >= 28) lands(game, at, ago - 28);
}

test "captain drawn: the third salvo, two arms, ten foes: all of it within its sprites" {
    var buffers: Buffers = .{};
    var most: usize = 0;
    var most_up: usize = 0;
    for (dirs) |dir| {
        var ago: u32 = 0;
        while (ago < 60) : (ago += 4) {
            var game = captain_of(3, dir);
            last_salvo(&game, ago);
            const drawn = Drawn.of(&buffers, &game);
            var bent: usize = 0;
            for (0..game.mobs.n) |i| bent += @intFromBool(bent_foe.bends(&game, i));
            var up: usize = 0;
            for (drawn.items) |item| up += @intFromBool(item.key - drawn.at[1] > -1000);
            most = @max(most, drawn.items.len + bent * bent_foe.most_sprites);
            most_up = @max(most_up, up + bent * bent_foe.most_sprites);
        }
    }
    errdefer std.debug.print("most {d}, {d} of it up\n", .{ most, most_up });
    try t.expect(most > 3000 and most < view_form_pirate_captain.max_sprites);
    // what stands is left out over this
    const room = view_form_pirate_captain.max_sprites - view_form_pirate_captain.under_most;
    try t.expect(most_up < room);
}

test "captain drawn: whole pictures stay as they were judged beside the strips" {
    var buffers: Buffers = .{};
    var sums: [4]u64 = undefined;
    for (dirs, &sums) |dir, *sum| {
        var game = captain_of(3, dir);
        last_salvo(&game, 32);
        sum.* = Drawn.of(&buffers, &game).hash();
    }
    errdefer std.debug.print("P {any}\n", .{sums});
    try t.expectEqualSlices(u64, &.{
        15436336364089846591, 8960728729934025798, 17895534622049520777, 2500298900735990382,
    }, &sums);
}
