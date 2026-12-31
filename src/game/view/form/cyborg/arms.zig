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
const at_rest = @import("at_rest.zig");
const view_form_cyborg_change = @import("change.zig");
const view_form_cyborg_exhaust = @import("exhaust.zig");
const input_control = @import("../../../input/control.zig");
const view_form_cyborg_rockets = @import("rockets.zig");
const on_back = @import("rockets/on_back.zig");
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
    var sum: usize = at_rest.max_sprites + view_form_cyborg_rockets.max_sprites +
        view_form_cyborg_change.max_sprites + view_form_cyborg_exhaust.max_sprites;
    for (arms) |arm| sum += files.get(arm).max_sprites;
    break :blk sum;
};

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    const player = &game.player;
    // begin sets what it reads: a default would copy its whole 100 KB
    var layer: Layer = undefined;
    view_form_cyborg_change.add(sorted, &layer, game, look.draw_t, cam);
    view_form_cyborg_exhaust.add(sorted, &layer, game, look.draw_t, cam);
    layer.begin(cam);
    if (player.form != .cyborg or player.mode == .morph) {
        return view_form_cyborg_rockets.add(sorted, &layer, game, null, 0);
    }
    const on_ground = player_look.framed(player, player_look.sprite_at(player, look.draw_t));
    var body = on_ground;
    body.y -= player.hop_lift();
    view_form_cyborg_rockets.add(sorted, &layer, game, body, cull.bottom(on_ground));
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
    view_form_cyborg_rockets.lift(game, i, sprite);
}

/// what the arms' fires light, into `out`; how many
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    var n: usize = 0;
    inline for (arms) |arm| {
        const file = files.get(arm);
        if (comptime @hasDecl(file, "lights")) n += file.lights(game, sun, out[n..]);
    }
    return n + view_form_cyborg_rockets.lights(game, sun, out[n..]);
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
    const drawn = @import("../../../art/form/cyborg/drawn.zig").bodies;
    const base_sheet = @import("../../../art/base/sheet.zig");
    inline for (arms) |arm| {
        const poses = @field(drawn, @tagName(arm)).poses;
        const band = arm_band.bands.get(arm);
        var filled: std.StaticBitSet(arm_band.columns * 3) = .empty;
        var end: usize = 0;
        for (poses, 0..) |pose, index| {
            const first = band.spot_of(poses, index);
            end = first + pose.frames.len;
            filled.setRangeValue(.{ .start = first, .end = end }, true);
        }
        const table = on_back.tables.get(arm);
        for ([_]@TypeOf(table.fist){ table.fist, table.wrist, table.other }) |rows| {
            for (rows) |row| try t.expectEqual(end, row.len);
        }
        // his neck, for the rockets on his back: px bodies <arm> writes it
        for (table.neck) |row| try t.expectEqual(end, row.len);
        try t.expectEqual(end, table.lean.len);
        for (std.enums.values(arm_band.Facing)) |facing| for (0..band.room()) |spot| {
            const at = band.at(facing, spot);
            const tx = band.tx + at[0] * arm_band.cell;
            const ty = band.ty + at[1] * arm_band.cell;
            const cell_drawn = base_sheet.block_drawn(tx, ty, arm_band.cell, arm_band.cell);
            try t.expectEqual(filled.isSet(spot), cell_drawn);
        };
    }
}

// the buster's steel is baked in his body, its brass goes on the sphere with a press in time
fn rings_on(game: *Game, heavy: input_control.Actions) void {
    const Beat = @import("../../../fight/form/cyborg/buster.zig").Beat;
    game.step(heavy);
    while (game.runs.buster.mine == null or game.player.mode_ticks < Beat.touches(0)) {
        game.step(.empty);
    }
    game.step(heavy);
    for (0..14) |_| game.step(.empty);
}

test "every playable arm: struck with, its steel is in the light of the hour as he is" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| {
        // a blade of light has no steel
        if (arm == .saber) continue;
        for ([_]u2{ 1, 3 }) |level| {
            var game = Game.init();
            game.skilltree.put_track(.chassis, level);
            game.mobs.n = 0;
            game.skilltree.put_arm_level(arm, 1);
            game.player.form = .cyborg;
            game.player.arms.held = arm;
            game.player.dir = .right;
            if (arm == .buster) rings_on(&game, test_util.press(.heavy)) else {
                for (0..4) |tick| game.step(if (tick == 0) test_util.press(.attack) else .empty);
            }
            try t.expectEqual(.attack, game.player.mode);
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 1));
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
            errdefer std.debug.print("{t} at level {d}: {d} of {d} lit\n", .{
                arm, level, lit, sorted.n,
            });
            try t.expect(lit > 20);
        }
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
            game.skilltree.put_arm_level(arm, 1);
            game.player.form = .cyborg;
            game.player.arms.held = arm;
            game.player.dir = dir;
            // a shot that left the buster is no longer his: under a load he holds one
            if (arm == .buster) {
                for (0..60) |_| game.step(test_util.press(.attack));
            } else {
                for (0..4) |tick| game.step(if (tick == 0) test_util.press(.attack) else .empty);
                try t.expectEqual(.attack, game.player.mode);
            }
            // soot he let go hangs on the world, no longer his
            game.exhaust.plume = .{};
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
