//! the arm in his hand while he stands, walks, dashes or is hurt: his own body, no arm's strip

const std = @import("std");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const art_form_cyborg = @import("../../../art/form/cyborg.zig");
const cyborg_band = @import("../../../art/form/cyborg_band.zig");
const Hands = @import("../../../art/form/cyborg/Hands.zig");
const hands_rest = @import("../../../art/form/cyborg/hands/rest.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const cyborg_rest = @import("../../../art/form/cyborg/rest.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const palette = @import("palette");
const blink = @import("../../blink.zig");

pub const max_sprites = 260;

pub const hands = &hands_rest.hands;

const window = 112;
const flash = art_form_cyborg.look.hurt_flash;
/// a hard blow turns him white but for his edge, and what he holds with him
pub const white = blk: {
    var map: [16]palette.Color = @splat(.snow);
    for ([_]palette.Color{ .clear, .ink }) |kept| map[@backingInt(kept)] = kept;
    break :blk map;
};
const over_body = 0.02;

const Place = struct {
    from: Hands.Which = .fist,
    // right, down, up; he faces left as right turned over
    deg: [arm_band.facings]f64,
    behind: [arm_band.facings]bool = .{ false, false, true },
    broad: [arm_band.facings]f64 = .{ 1, 1, 1 },
    // px from the hand, ahead and down
    off: [arm_band.facings][2]f64 = @splat(.{ 0, 0 }),
    // one facing the viewer or away is shorter
    grown: [arm_band.facings]f64 = .{ 1, 1, 1 },
    // px it hangs below the hand at most: a crouch lifts it, the ground never cuts it
    reach: [arm_band.facings]f64,
};

// the last row of the world it may cover, from his feet
const ground = 3;

fn place_of(arm: arm_band.Arm) Place {
    return switch (arm) {
        .saber => .{ .deg = .{ -140, -112, -68 }, .reach = .{ 2, 2, 2 } },
        .buster => .{
            .deg = .{ 20, 84, -84 },
            .grown = .{ 1, 0.1, 1 },
            .reach = .{ 7, 6, 4 },
        },
        .umbrella => .{ .deg = .{ 14, -108, -72 }, .reach = .{ 7, 4, 4 } },
        .thrower => .{ .deg = .{ 50, 90, 90 }, .reach = .{ 8, 8, 8 } },
        .drill => .{ .deg = .{ 20, 80, -84 }, .grown = .{ 1, 0.2, 0.8 }, .reach = .{ 7, 8, 5 } },
        .fork => .{ .deg = .{ -50, -105, -75 }, .reach = .{ 1, 1, 1 } },
        .staff => .{
            .from = .wrist,
            .deg = .{ -140, -45, -135 },
            .behind = .{ true, true, false },
            .reach = .{ 13, 13, 13 },
        },
        .pipe => .{
            .from = .wrist,
            .deg = .{ -115, -45, -135 },
            .behind = .{ true, true, false },
            .reach = .{ 5, 5, 5 },
        },
        .fangs => .{
            .from = .wrist,
            .deg = .{ -112, -48, -132 },
            .off = .{ .{ -3, -4 }, .{ 0, -4 }, .{ 0, 0 } },
            .behind = .{ true, true, false },
            .reach = .{ 4, 3, 3 },
        },
        .punch => .{ .deg = .{ -60, -95, -85 }, .reach = .{ 7, 6, 6 } },
        .iron => .{ .deg = .{ -60, -95, -85 }, .reach = .{ 7, 6, 6 } },
        .wheel => .{
            .from = .wrist,
            .deg = .{ 180, 90, 90 },
            .behind = .{ true, true, false },
            .broad = .{ 0.45, 1, 1 },
            .off = .{ .{ 0, 0 }, .{ 7, -2 }, .{ 0, 0 } },
            .reach = .{ 8, 12, 12 },
        },
    };
}

/// how the saber leans on his shoulder, faced left as right turned over
pub fn saber_deg(dir: SheetStrip.Dir) f64 {
    return place_of(.saber).deg[@backingInt(facing_of(dir))];
}

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    const arm = player.in_hand() orelse return;
    if (blink.off(game)) return;
    if (arm == .wheel and game.runs.wheel.out()) return;
    // a blow stopped shows his own body for a tick, the cloth stays open in its hand
    if (arm == .umbrella and player.mode == .attack) return;
    const shown: layout.Cell = @bitCast(body.cell);
    const index = cell_of(shown.tx, shown.ty) orelse return;
    const feet = feet_of(body);
    const place = place_of(arm);
    var scratch: Scratch = undefined;
    scratch.begin(.{ feet[0] - window / 2, feet[1] - 72 }, .{ window, 96 });
    var lit = layer.lit_pen();
    lit.remap = if (flashes(body)) &white else null;
    const burning = if (flashes(body)) lit else layer.pen();
    for (0..if (arm == .fangs) 2 else 1) |k| {
        cyborg_rest.draw(lit, burning, &scratch, arm, held_at(place, .{
            .feet = feet,
            .dir = player.dir,
            .index = index,
            .second = k > 0,
            .level = player.gain,
            .t = game.tick / 2,
            .core = game.runs.iron.loaded(),
            .dead = game.runs.iron.dead(),
        }));
    }
    const behind = place.behind[@backingInt(facing_of(player.dir))];
    layer.put(sorted, if (behind) feet_key - over_body else feet_key + over_body);
}

/// the body shown is the white one
pub fn flashes(body: layout.Sprite) bool {
    const shown: layout.Cell = @bitCast(body.cell);
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        const strip = flash.get(dir);
        if (shown.tx == strip.tx and shown.ty == strip.ty) return true;
    }
    return false;
}

/// his hand where he stands, walks, dashes or is hurt, null: an arm's strip
pub fn hand(body: layout.Sprite, dir: SheetStrip.Dir) ?[2]f64 {
    const shown: layout.Cell = @bitCast(body.cell);
    const index = cell_of(shown.tx, shown.ty) orelse return null;
    const own = hands_rest.hands.at(.fist, dir, index);
    const feet = feet_of(body);
    return .{ feet[0] + own[0], feet[1] + own[1] };
}

/// where a load `off` px before the buster's mouth stands as he carries it, null: an arm's strip
pub fn before_mouth(body: layout.Sprite, dir: SheetStrip.Dir, off: f64) ?[2]f64 {
    const shown: layout.Cell = @bitCast(body.cell);
    const held = held_at(place_of(.buster), .{
        .feet = feet_of(body),
        .dir = dir,
        .index = cell_of(shown.tx, shown.ty) orelse return null,
        .level = 0,
        .t = 0,
    });
    return cyborg_ink.polar(cyborg_rest.mouth_of(held), held.deg, off);
}

/// his feet in the world under his own body
pub fn feet_of(body: layout.Sprite) [2]f64 {
    const size: layout.Size = @bitCast(body.size);
    return .{
        @round(body.x) + @as(f64, @floatFromInt(size.w)) * layout.tile_px / 2,
        @round(body.y) + 46,
    };
}

const Stand = struct {
    feet: [2]f64,
    dir: SheetStrip.Dir,
    // the body's cell in hands/rest.zig
    index: usize,
    // the other fang
    second: bool = false,
    level: usize,
    t: usize,
    core: ?u2 = 0,
    dead: bool = false,
};

fn held_at(place: Place, stand: Stand) cyborg_rest.Held {
    const facing = facing_of(stand.dir);
    const way = @backingInt(facing);
    const own_hand = hands_rest.hands.at(place.from, stand.dir, stand.index);
    const off = place.off[way];
    const ahead: f64 = if (stand.dir == .left) -1 else 1;
    const angle = place.deg[way];
    // the second fang crosses the first or stands off it
    const own = pick: {
        if (!stand.second) break :pick angle;
        break :pick if (facing == .right) angle + 42 else -180 - angle;
    };
    return .{
        .at = .{
            stand.feet[0] + own_hand[0] + ahead * off[0],
            stand.feet[1] + @min(own_hand[1] + off[1], ground - place.reach[way]),
        },
        .deg = if (stand.dir == .left) 180 - own else own,
        .level = stand.level,
        .t = stand.t,
        .core = stand.core,
        .dead = stand.dead,
        .grown = place.grown[way],
        .broad = place.broad[way],
        .floor = stand.feet[1] + ground,
    };
}

fn facing_of(dir: SheetStrip.Dir) arm_band.Facing {
    return switch (dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
}

/// the body's own cell in the order of hands/rest.zig, null: an arm's strip
pub fn cell_of(tx: u8, ty: u8) ?usize {
    if (ty != cyborg_band.band_row or tx >= 3 * cyborg_band.facing_tiles) return null;
    const along = tx % cyborg_band.facing_tiles;
    if (along < cyborg_band.dash_tx) return along / 2;
    const hurt_tx = cyborg_band.dash_tx + cyborg_band.dash_w * art_form_cyborg.dash_frames;
    if (along < hurt_tx) return 8 + (along - cyborg_band.dash_tx) / cyborg_band.dash_w;
    return 12 + (along - hurt_tx) / 2;
}

test "at rest: every cell of his own body has a hand in every facing, no arm's cell has" {
    const t = std.testing;
    const look = art_form_cyborg.look;
    var seen: std.StaticBitSet(hands_rest.cells) = .empty;
    const parts = [_]SheetStrip.Strips{
        look.idle, look.move, look.roll, look.hurt, look.hurt_flash,
    };
    for (parts) |part| {
        for ([_]SheetStrip.Dir{ .down, .up, .right, .left }) |dir| {
            const strip = part.get(dir);
            for (0..strip.frames) |frame| {
                const tx: u8 = @intCast(strip.tx + frame * strip.w);
                seen.set(cell_of(tx, strip.ty).?);
            }
        }
    }
    try t.expectEqual(hands_rest.cells, seen.count());
    for (hands_rest.hands.fist, hands_rest.hands.wrist, hands_rest.hands.other) |a, b, c| {
        for ([_]usize{ a.len, b.len, c.len }) |len| try t.expectEqual(hands_rest.cells, len);
    }
    const band = arm_band.bands.get(.staff);
    try t.expectEqual(null, cell_of(band.tx, band.ty));
}

test "at rest: a load in a dash stands before the mouth he carries, none before an arm's strip" {
    const t = std.testing;
    const cell = @import("engine:sheet/cell.zig");
    for ([_]SheetStrip.Dir{ .down, .up, .right, .left }) |dir| {
        const strip = art_form_cyborg.look.roll.get(dir);
        const body = cell.sprite(100, 60, cell.at(strip.tx, strip.ty), strip.w, strip.h);
        const at = before_mouth(body, dir, 8).?;
        const from = hand(body, dir).?;
        const ahead = dir.ahead();
        const far = (at[0] - from[0]) * ahead[0] + (at[1] - from[1]) * ahead[1];
        try t.expect(far > 8 and far < 18);
    }
    const band = arm_band.bands.get(.buster);
    const armed = cell.sprite(0, 0, cell.at(band.tx, band.ty), 3, 3);
    try t.expectEqual(null, before_mouth(armed, .up, 8));
}

test "at rest: every arm at every level in every facing shows, inside its sprite budget" {
    const t = std.testing;
    const cell = @import("engine:sheet/cell.zig");
    const fight_form_cyborg = @import("../../../fight/form/cyborg.zig");
    const system_form_cyborg = @import("../../../system/form/cyborg.zig");
    var game = Game.init();
    @import("../../../system/test_util.zig").arena(&game, &.{}, &.{});
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    var layer: Layer = undefined;
    for (std.enums.values(arm_band.Arm)) |arm| for (1..4) |level| {
        game.skilltree.set_blade_level(fight_form_cyborg.weapon(arm), @intCast(level));
        game.player.arms = .{ .held = arm, .levels = system_form_cyborg.levels(&game.skilltree) };
        game.player.gain = @intCast(level - 1);
        for ([_]SheetStrip.Dir{ .down, .up, .right, .left }) |dir| {
            game.player.dir = dir;
            const strip = art_form_cyborg.look.idle.get(dir);
            const body = cell.sprite(100, 60, cell.at(strip.tx, strip.ty), strip.w, strip.h);
            var buffers: Sorted.Buffers(2 * max_sprites, 0) = .{};
            var sorted = buffers.sorted();
            layer.begin(.{ 0, 0 });
            add(&sorted, &layer, &game, body, 100);
            try t.expect(sorted.n > 0 and sorted.n <= max_sprites);
        }
    };
}

test "at rest: white from a blow his arm is as white as he is, only its edge stays ink" {
    const t = std.testing;
    const cell = @import("engine:sheet/cell.zig");
    var game = Game.init();
    @import("../../../system/test_util.zig").arena(&game, &.{}, &.{});
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.runs.iron.core.heat = 3;
    var layer: Layer = undefined;
    for (std.enums.values(arm_band.Arm)) |arm| for (std.enums.values(SheetStrip.Dir)) |dir| {
        game.player.arms.held = arm;
        game.player.dir = dir;
        for ([_]SheetStrip.Strips{ art_form_cyborg.look.hurt, flash }) |strips| {
            const strip = strips.get(dir);
            const body = cell.sprite(100, 60, cell.at(strip.tx, strip.ty), strip.w, strip.h);
            var buffers: Sorted.Buffers(2 * max_sprites, 0) = .{};
            var sorted = buffers.sorted();
            layer.begin(.{ 0, 0 });
            add(&sorted, &layer, &game, body, 100);
            try t.expect(sorted.n > 0);
            var all_white = true;
            for (sorted.items[0..sorted.n]) |item| {
                const size: layout.Size = @bitCast(item.s.size);
                const tone: palette.Color = @fromBackingInt(@intCast(size.tint));
                all_white = all_white and !size.unlit and (tone == .snow or tone == .ink);
            }
            errdefer std.debug.print("{t} {t}\n", .{ arm, dir });
            try t.expectEqual(strip.tx == flash.get(dir).tx, all_white);
        }
    };
}

test "at rest: the ground cuts no arm in any cell, and none hangs higher than it must" {
    const t = std.testing;
    const Tally = struct {
        low: f64 = -window,
        pub fn put(tally: *@This(), _: f64, y: f64, _: palette.Color) void {
            tally.low = @max(tally.low, @round(y));
        }
        pub fn kept(_: *@This(), _: f64, _: f64, _: f64) bool {
            return true;
        }
    };
    var scratch: Scratch = undefined;
    for (std.enums.values(arm_band.Arm)) |arm| for (std.enums.values(SheetStrip.Dir)) |dir| {
        const place = place_of(arm);
        const reach = place.reach[@backingInt(facing_of(dir))];
        var most: f64 = -window;
        for (0..3) |level| for (0..8) |beat| for (0..hands_rest.cells) |index| {
            for (0..if (arm == .fangs) 2 else 1) |k| {
                scratch.begin(.{ -window / 2, -72 }, .{ window, 96 + window / 2 });
                var tally: Tally = .{};
                var held = held_at(place, .{
                    .feet = .{ 0, 0 },
                    .dir = dir,
                    .index = index,
                    .second = k > 0,
                    .level = level,
                    .t = beat * 12,
                });
                held.floor = window;
                cyborg_rest.draw(&tally, &tally, &scratch, arm, held);
                try t.expect(tally.low <= ground);
                most = @max(most, tally.low - held.at[1]);
            }
        };
        if (most + 1 < reach or most > reach) {
            std.debug.print("{t} {t}: reach {d}, drawn {d}\n", .{ arm, dir, reach, most });
            return error.TestUnexpectedResult;
        }
    };
}
