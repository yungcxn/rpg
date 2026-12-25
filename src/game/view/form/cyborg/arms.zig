//! the cyborg's arms as drawn: each file through one layer, their sprite budgets their own

const std = @import("std");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const Hands = @import("../../../art/form/cyborg/Hands.zig");
const at_rest = @import("at_rest.zig");
const player_look = @import("../../../player/look.zig");
const system_form_cyborg = @import("../../../system/form/cyborg.zig");

const files = std.EnumArray(arm_band.Arm, type).init(.{
    .saber = @import("saber.zig"),
    .buster = @import("buster.zig"),
    .punch = @import("punch.zig"),
    .staff = @import("staff.zig"),
    .fangs = @import("fangs.zig"),
    .iron = @import("iron.zig"),
    .wheel = @import("wheel.zig"),
    .umbrella = @import("umbrella.zig"),
    .thrower = @import("thrower.zig"),
    .pipe = @import("pipe.zig"),
    .drill = @import("drill.zig"),
    .fork = @import("fork.zig"),
});
const arms = std.enums.values(arm_band.Arm);

// a swap keeps the last arm's effects flying beside the next one's
pub const max_sprites = blk: {
    var sum: usize = at_rest.max_sprites;
    for (arms) |arm| sum += files.get(arm).max_sprites;
    break :blk sum;
};

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    const player = &game.player;
    if (player.form != .cyborg or player.mode == .morph) return;
    const on_ground = player_look.drawn(player, player_look.sprite_at(player, look.draw_t));
    var body = on_ground;
    body.y -= player.hop_lift();
    // begin sets what it reads: a default would copy its whole 100 KB
    var layer: Layer = undefined;
    inline for (arms) |arm| {
        const file = files.get(arm);
        if (file.max_sprites == 0) continue;
        layer.begin(cam);
        file.add(sorted, &layer, game, body, cull.bottom(on_ground));
    }
    layer.begin(cam);
    at_rest.add(sorted, &layer, game, body, cull.bottom(on_ground));
}

/// mob i's sprite raised while an arm holds or throws it; an arm that lifts none has no `lift`
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    inline for (arms) |arm| {
        const file = files.get(arm);
        if (comptime @hasDecl(file, "lift")) file.lift(game, i, sprite);
    }
}

/// what the arms' fires light, into `out`; how many
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    var n: usize = 0;
    inline for (arms) |arm| {
        const file = files.get(arm);
        if (comptime @hasDecl(file, "lights")) n += file.lights(game, sun, out[n..]);
    }
    return n;
}

test {
    inline for (arms) |arm| {
        _ = files.get(arm);
        _ = &files.get(arm).add;
    }
}

test "a foe an arm throws or holds up is drawn higher, its shadow stays where it stands" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const view_mob = @import("../../mob.zig");
    var game: Game = Game.init();
    _ = test_util.mob_target(&game, 40);
    game.tick = 100;
    const thrown: @TypeOf(game.runs.iron.tosses.list[0]) = .{
        .live = true,
        .mob = 0,
        .tick = 80,
        .up = 20,
        .ticks = 40,
    };
    for (std.enums.values(enum { iron, punch, thrower, pipe, wheel })) |arm| {
        var held = game;
        switch (arm) {
            .iron => {
                held.runs.iron.awake = true;
                held.runs.iron.tosses.list[0] = thrown;
            },
            .punch => held.runs.punch.tosses.list[0] = thrown,
            .wheel => {
                held.runs.wheel.awake = true;
                held.runs.wheel.tosses.list[0] = thrown;
            },
            .thrower => {
                held.runs.thrower.awake = true;
                held.runs.thrower.tosses.list[0] = thrown;
            },
            .pipe => {
                held.runs.pipe.awake = true;
                held.runs.pipe.ball = .{ .state = .rolls, .r = 14, .count = 1 };
                held.runs.pipe.ball.taken[0] = 0;
            },
        }
        const stands = view_mob.sprite(&held, 0);
        var sprite = stands;
        lift(&held, 0, &sprite);
        errdefer std.debug.print("{t} {d} {d}\n", .{ arm, stands.y, sprite.y });
        try t.expect(sprite.y <= stands.y - 5);
        try t.expectEqual(cull.feet(stands), cull.feet(sprite));
    }
}

test "every arm: a hand and a drawn cell for each of its bodies, as its list stands now" {
    const t = std.testing;
    const drawn = @import("../../../art/form/cyborg/drawn.zig").arms;
    const base_sheet = @import("../../../art/base/sheet.zig");
    const hands = std.EnumArray(arm_band.Arm, *const Hands).init(.{
        .saber = &@import("../../../art/form/cyborg/hands/saber.zig").hands,
        .buster = &@import("../../../art/form/cyborg/hands/buster.zig").hands,
        .punch = &@import("../../../art/form/cyborg/hands/punch.zig").hands,
        .staff = &@import("../../../art/form/cyborg/hands/staff.zig").hands,
        .fangs = &@import("../../../art/form/cyborg/hands/fangs.zig").hands,
        .iron = &@import("../../../art/form/cyborg/hands/iron.zig").hands,
        .wheel = &@import("../../../art/form/cyborg/hands/wheel.zig").hands,
        .umbrella = &@import("../../../art/form/cyborg/hands/umbrella.zig").hands,
        .thrower = &@import("../../../art/form/cyborg/hands/thrower.zig").hands,
        .pipe = &@import("../../../art/form/cyborg/hands/pipe.zig").hands,
        .drill = &@import("../../../art/form/cyborg/hands/drill.zig").hands,
        .fork = &@import("../../../art/form/cyborg/hands/fork.zig").hands,
    });
    inline for (arms) |arm| {
        const poses = @field(drawn, @tagName(arm)).poses;
        const band = arm_band.bands.get(arm);
        var filled: std.StaticBitSet(arm_band.columns * 3) = .empty;
        var end: usize = 0;
        for (poses, 0..) |pose, index| {
            const first = arm_band.spot_of(poses, index);
            end = first + pose.frames.len;
            filled.setRangeValue(.{ .start = first, .end = end }, true);
        }
        const table = hands.get(arm);
        for ([_]@TypeOf(table.fist){ table.fist, table.wrist, table.other }) |rows| {
            for (rows) |row| try t.expectEqual(end, row.len);
        }
        for (std.enums.values(arm_band.Facing)) |facing| for (0..band.room()) |spot| {
            const at = band.at(facing, spot);
            const tx = band.tx + at[0] * arm_band.cell;
            const ty = band.ty + at[1] * arm_band.cell;
            const cell_drawn = base_sheet.block_drawn(tx, ty, arm_band.cell, arm_band.cell);
            try t.expectEqual(filled.isSet(spot), cell_drawn);
        };
    }
}

test "every playable arm: struck with, its steel is in the light of the hour as he is" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| {
        var game = Game.init();
        game.mobs.n = 0;
        game.skilltree.arms.set(arm, 1);
        game.player.form = .cyborg;
        game.player.arms.held = arm;
        game.player.dir = .right;
        for (0..4) |tick| game.step(if (tick == 0) test_util.press(.attack) else .empty);
        try t.expectEqual(.attack, game.player.mode);
        const body = player_look.drawn(&game.player, player_look.sprite_at(&game.player, 1));
        var layer: Layer = undefined;
        var sorted = buffers.sorted();
        inline for (arms) |own| if (own == arm) {
            layer.begin(.{ body.x - 100, body.y - 60 });
            files.get(own).add(&sorted, &layer, &game, body, cull.bottom(body));
        };
        var lit: usize = 0;
        for (sorted.items[0..sorted.n]) |item| {
            const size: layout.Size = @bitCast(item.s.size);
            lit += @intFromBool(!size.unlit);
        }
        errdefer std.debug.print("{t}: {d} of {d} lit\n", .{ arm, lit, sorted.n });
        try t.expect(lit > 20);
    }
}

test "every playable arm: struck again he blinks, and what he holds goes with him" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const blink = @import("../../blink.zig");
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| {
        for (std.enums.values(SheetStrip.Dir)) |dir| for ([_]bool{ false, true }) |off| {
            var game = Game.init();
            game.mobs.n = 0;
            game.skilltree.arms.set(arm, 1);
            game.player.form = .cyborg;
            game.player.arms.held = arm;
            game.player.dir = dir;
            for (0..4) |tick| game.step(if (tick == 0) test_util.press(.attack) else .empty);
            try t.expectEqual(.attack, game.player.mode);
            game.vitals.hurt_cool = if (off) 4 else 0;
            try t.expectEqual(off, blink.off(&game));
            var sorted = buffers.sorted();
            const at = fixed.px_float(game.player.pos);
            add(&sorted, &game, .{ .draw_t = 1 }, .{ at[0] - 100, at[1] - 60 });
            // a furrow in the grass, keyed under all who stand on it, is not his to blink
            const grass = at[1] - 60;
            var his: usize = 0;
            for (sorted.items[0..sorted.n]) |item| his += @intFromBool(item.key > grass + 1);
            errdefer std.debug.print("{t} {t}: {d} sprites\n", .{ arm, dir, his });
            try t.expectEqual(off, his == 0);
        };
    }
}
