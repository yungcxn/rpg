//! tests: the werewolf's body out of the store, his heights, his gaits

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../Player.zig");
const world_grid = @import("../../world/grid.zig");
const player_look = @import("../look.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const fight_form_wolf_claws = @import("../../fight/form/wolf/claws.zig");
const fight_form_wolf_tree = @import("../../fight/form/wolf/tree.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const player_form_wolf = @import("wolf.zig");

const testing = std.testing;
const solid: *const world_grid.Tiles.Solid = &.empty;

fn wolf(level: u2) Player {
    var player: Player = .init(fixed.from_px(.{ 400, 400 }));
    player.form = .wolf;
    player.scariness = level;
    player.gain = level - 1;
    return player;
}

test "in every mode, level, height and facing he is drawn out of the store, mirrored left" {
    for (1..wolf_pack.levels + 1) |level| for (0..3) |height| {
        var player = wolf(@intCast(level));
        player.beast.how.count = @intCast(height);
        for (std.enums.values(Player.Mode)) |mode| for (0..60) |tick| {
            player.mode = mode;
            player.mode_ticks = if (mode == .roll) @intCast(@min(tick, 21)) else @intCast(tick);
            for (std.enums.values(SheetStrip.Dir)) |dir| {
                player.dir = dir;
                const figure = player_look.sprite(&player);
                const body = player_look.drawn(&player, figure);
                try testing.expect(layout.body_of(body) != null);
                const cell: layout.Cell = @bitCast(body.cell);
                try testing.expectEqual(player_form_wolf.mirrored(&player), cell.flip);
            }
        };
    };
}

test "standing on the ground his feet are where the figure's are" {
    for (1..wolf_pack.levels + 1) |level| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var player = wolf(@intCast(level));
        player.dir = dir;
        const figure = player_look.sprite(&player);
        const body = player_look.drawn(&player, figure);
        const size: layout.Size = @bitCast(body.size);
        const up: f32 = @floatFromInt(size.feet_up);
        try testing.expectEqual(cull.bottom(figure), cull.bottom(body) - up);
    };
}

test "a landed blow lifts him a step, a miss does not, a dash and a gallop put him down" {
    var player = wolf(1);
    for ([_]u2{ 1, 2, 2 }) |want| {
        player.update(.{ .press = .light }, solid);
        try testing.expectEqual(.attack, player.mode);
        while (player.mode == .attack) player.update(.{ .landed = true }, solid);
        try testing.expectEqual(want, player.beast.how.count);
    }
    player.update(.{ .x = 1 }, solid);
    try testing.expectEqual(2, player.beast.how.count);
    player.update(.{ .press = .light }, solid);
    try testing.expectEqual(.light3, player.move);
    while (player.mode == .attack) player.update(.{}, solid);
    try testing.expectEqual(2, player.beast.how.count);
    player.update(.{ .x = 1, .run = true }, solid);
    try testing.expectEqual(0, player.beast.how.count);
    player.beast.how.count = 2;
    player.update(.{ .press = .roll, .x = 1 }, solid);
    try testing.expectEqual(0, player.beast.how.count);
}

test "light held sinks and rakes, heavy held rears, swats on and falls from up there" {
    var player = wolf(2);
    player.update(.{ .press = .light, .attack_held = true }, solid);
    for (0..40) |_| player.update(.{ .attack_held = true }, solid);
    try testing.expectEqual(fight_form_wolf_claws.sinks, player.move);
    player.update(.{}, solid);
    try testing.expectEqual(fight_form_wolf_claws.rakes, player.move);
    while (player.mode == .attack) player.update(.{ .landed = true }, solid);
    try testing.expectEqual(2, player.beast.how.count);

    player = wolf(2);
    player.update(.{ .press = .heavy, .heavy_held = true }, solid);
    for (0..60) |_| player.update(.{ .heavy_held = true }, solid);
    try testing.expectEqual(fight_form_wolf_claws.rears, player.move);
    try testing.expectEqual(2, player.beast.how.count);
    player.update(.{}, solid);
    try testing.expectEqual(fight_form_wolf_claws.high_fall, player.move);
    while (player.mode == .attack) player.update(.{}, solid);
    try testing.expectEqual(0, player.beast.how.count);
}

test "his gallop brakes and slides on, a few steps do not; land and halt last alike everywhere" {
    var player = wolf(1);
    for (0..30) |_| player.update(.{ .x = 1, .run = true }, solid);
    const from = player.pos[0];
    player.update(.{}, solid);
    const braking = player_form_wolf.shown(&player).strip;
    try testing.expectEqual(32, wolf_pack.ticks_of(braking));
    for (0..40) |_| player.update(.{}, solid);
    try testing.expectEqual(11, @divTrunc(player.pos[0] - from + fixed.one / 2, fixed.one));

    for (1..wolf_pack.levels + 1) |level| for (std.enums.values(wolf_pack.Facing)) |facing| {
        const Claws = wolf_pack.Of(.claws);
        try testing.expectEqual(16, Claws.ticks(.land, @intCast(level), facing));
        try testing.expectEqual(32, Claws.ticks(.halt, @intCast(level), facing));
    };
}

test "he is drawn as high as his strips have him: the gallop bounces, up his tree he stays there" {
    var player = wolf(3);
    var highest: f32 = 0;
    for (0..40) |_| {
        player.update(.{ .x = 1, .run = true }, solid);
        highest = @max(highest, player.hop_lift());
    }
    try testing.expectEqual(3, highest);

    player.beast.held.set = .tree;
    player.beast.how = .{ .tree = .stands };
    player.mode = .attack;
    player.move = fight_form_wolf_tree.climbs;
    const Tree = wolf_pack.Of(.tree);
    player.mode_ticks = Tree.ticks(.climb, 3, .right) + 4;
    try testing.expectEqual(29, player.hop_lift());

    // his shadow stays at the foot of it
    var figure = player_look.sprite_at(&player, 0);
    const ground = cull.bottom(figure);
    figure.y -= player.hop_lift();
    const drawn = player_form_wolf.sprite(&player, figure);
    const size: layout.Size = @bitCast(drawn.size);
    const up: f32 = @floatFromInt(size.feet_up);
    try testing.expectEqual(ground, cull.bottom(drawn) - up);
}

/// a sheet's moves that are drawn on every body
fn on_bodies(comptime sheet: wolf_pack.Sheet) []const wolf_pack.Of(sheet).Move {
    const Move = wolf_pack.Of(sheet).Move;
    comptime var out: []const Move = &.{};
    @setEvalBranchQuota(20_000);
    inline for (comptime std.enums.values(Move)) |move| {
        if (comptime sheet.moves_on_bodies(@tagName(move))) out = out ++ .{move};
    }
    return out;
}

const levels = [wolf_pack.levels]u2{ 1, 2, 3 };
/// px the marks lie off on another body; 3 at the hands only in a few moves of the howl,
/// 1 at the nape only as the howl comes off: his back rolls in its own body's time
const wider: std.enums.EnumArray(wolf_pack.Mark, u8) = .init(.{
    .right_hand = 3,
    .left_hand = 3,
    .mouth = 1,
    .nape = 1,
    .tail = 0,
});

test "his six pairs: each move is drawn, as long as the weapon's own, its marks near" {
    const facings = std.enums.values(wolf_pack.Facing);
    inline for (comptime std.enums.values(wolf_pack.Sheet)) |sheet| {
        const Strips = wolf_pack.Of(sheet);
        const moves = comptime on_bodies(sheet);
        for (moves) |move| for (levels) |level| for (facings) |facing| {
            const own = Strips.strip(move, level, facing);
            for (levels[level - 1 ..]) |body| {
                const worn = Strips.worn(move, level, body, facing) orelse {
                    try testing.expect(body == level or own.count == 0);
                    continue;
                };
                try testing.expect(body != level);
                const strips = .{
                    wolf_pack.frames[own.first..][0..own.count],
                    wolf_pack.looks[worn.first..][0..worn.count],
                };
                var ends = [2]u32{ 0, 0 };
                for (strips[0]) |*frame| ends[0] += frame.ticks;
                for (strips[1]) |*look| ends[1] += look.ticks;
                try testing.expectEqual(ends[0], ends[1]);
                for (0..ends[0]) |tick| {
                    const frame = &strips[0][wolf_pack.frame_at(own, @intCast(tick))];
                    const look = wolf_pack.look_at(worn, @intCast(tick));
                    for (std.enums.values(wolf_pack.Mark)) |mark| {
                        for (frame.mark(mark), look.mark(mark)) |x, y| {
                            try testing.expect(@abs(@as(i32, x) - y) <= wider.get(mark));
                        }
                    }
                }
            }
        };
    }
}

/// the picture `look` has on `layer`, null: none
fn on_layer(look: wolf_pack.Look, layer: u8) ?u32 {
    return for (look.all()) |piece| {
        if (piece.layer == layer) break piece.body;
    } else null;
}

fn apart(bodies: []const u32) bool {
    for (bodies, 1..) |body, next| {
        if (std.mem.indexOfScalar(u32, bodies[next..], body) != null) return false;
    }
    return true;
}

test "in every move the body shown is that of his body's level, whatever his weapon's" {
    const facings = std.enums.values(wolf_pack.Facing);
    inline for (comptime std.enums.values(wolf_pack.Sheet)) |sheet| {
        const Strips = wolf_pack.Of(sheet);
        const own_layer = comptime wolf_pack.layer_named(sheet, wolf_pack.own_layer) orelse
            continue;
        const moves = comptime on_bodies(sheet);
        for (moves) |move| for (levels) |level| for (facings) |facing| {
            const own = Strips.strip(move, level, facing);
            if (own.count == 0) continue;
            var bodies: [wolf_pack.levels]u32 = undefined;
            const on = levels[level - 1 ..];
            for (on, bodies[0..on.len]) |body, *first| {
                const look = if (Strips.worn(move, level, body, facing)) |worn|
                    wolf_pack.look_at(worn, 0).*
                else
                    wolf_pack.frames[own.first].look();
                first.* = on_layer(look, own_layer) orelse continue;
            }
            if (!apart(bodies[0..on.len])) {
                const what = .{ sheet, level, move, facing };
                std.debug.print("{t}_{d} {t} {t}: one body twice\n", what);
                return error.TestUnexpectedResult;
            }
        };
    }
}

test "his body's level is seen, his weapon's is what the rules read, in every mode and move" {
    for (std.enums.values(fight_form_wolf.Set)) |set| for (levels) |level| {
        for (std.enums.values(Player.Mode)) |mode| for (0..40) |tick| {
            var bodies: [wolf_pack.levels]u32 = undefined;
            var seen: usize = 0;
            var first: ?struct { *const wolf_pack.Frame, i32 } = null;
            // his way into the wolf and what he is without a weapon are the body's alone
            if (mode == .morph or (set == .ring and mode != .attack and mode != .swap)) continue;
            for (levels[level - 1 ..]) |body| {
                var player = wolf(level);
                player.scariness = body;
                player.beast.held = .{ .set = set, .levels = .initFill(level) };
                player.beast.change = .{ .from = set, .to = .claws };
                player.mode = mode;
                player.mode_ticks = if (mode == .roll) @intCast(@min(tick, 21)) else @intCast(tick);
                const now = player_form_wolf.shown(&player);
                const frame = now.frame();
                const far = player_form_wolf.ahead(&player);
                const wanted_frame, const wanted_far = first orelse .{ frame, far };
                try testing.expect(frame == wanted_frame and far == wanted_far);
                first = .{ frame, far };
                const own = switch (now.sheet) {
                    inline else => |sheet| if (comptime wolf_pack.layer_named(
                        sheet,
                        wolf_pack.own_layer,
                    )) |layer| on_layer(now.look(), layer) else null,
                };
                bodies[seen] = own orelse continue;
                seen += 1;
            }
            if (!apart(bodies[0..seen])) {
                std.debug.print("{t} {d} {t} {d}: one body twice\n", .{ set, level, mode, tick });
                return error.TestUnexpectedResult;
            }
        };
    };
}

test "bare he goes as far and as long on every body, only standing he breathes otherwise" {
    const Bare = wolf_pack.Of(.base);
    for (std.enums.values(wolf_pack.Facing)) |facing| {
        for ([_]Bare.Move{ .walk, .run, .dash, .land, .halt, .hurt }) |move| {
            const first = Bare.strip(move, 1, facing);
            for (levels) |body| {
                const strip = Bare.strip(move, body, facing);
                try testing.expectEqual(wolf_pack.ticks_of(first), wolf_pack.ticks_of(strip));
                var gone = [2]i32{ 0, 0 };
                for (wolf_pack.frames[first.first..][0..first.count]) |*one| gone[0] += one.go;
                for (wolf_pack.frames[strip.first..][0..strip.count]) |*one| gone[1] += one.go;
                try testing.expect(@abs(gone[0] - gone[1]) <= 2);
            }
        }
    }
}

test "from the second level on his eyes shine in the dark" {
    var player = Player.init(.{ 0, 0 });
    player.form = .wolf;
    for (1..wolf_pack.levels + 1) |level| {
        player.scariness = @intCast(level);
        const drawn = player_form_wolf.sprite(&player, .{ .x = 0, .y = 0, .cell = 0, .size = 0 });
        try testing.expectEqual(level > 1, @as(layout.Cell, @bitCast(drawn.cell)).glow);
    }
}
