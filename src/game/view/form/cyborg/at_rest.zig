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
const cyborg_rest = @import("../../../art/form/cyborg/rest.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");

pub const max_sprites = 260;

const window = 112;
const over_body = 0.02;

const Way = enum { ready, slung, folded };
const way: Way = .ready;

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
};

const end_on = [3]f64{ 1, 0.45, 0.8 };

const edge_on = [3]f64{ 1, 0.45, 0.45 };

fn place_of(arm: arm_band.Arm) Place {
    return switch (way) {
        .ready => switch (arm) {
            .saber => .{ .deg = .{ -140, -112, -68 } },
            .buster => .{ .deg = .{ 20, 84, -84 }, .grown = .{ 1, 0.1, 1 } },
            .punch => .{ .deg = .{ 28, 90, -90 }, .grown = .{ 1, 0.1, 1 } },
            .staff => .{ .deg = .{ -76, -104, -76 } },
            .fangs => .{ .deg = .{ 165, 115, 65 } },
            .iron => .{ .deg = .{ 20, 80, -80 }, .grown = end_on },
            .wheel => .{ .deg = .{ 20, 90, 90 }, .broad = edge_on },
            .umbrella => .{ .deg = .{ 24, -108, -72 } },
            .thrower => .{ .deg = .{ 60, 90, 90 } },
            .pipe => .{ .deg = .{ -145, -115, -65 } },
            .drill => .{ .deg = .{ 20, 80, -84 }, .grown = end_on },
            .fork => .{ .deg = .{ -50, -105, -75 } },
        },
        .slung => switch (arm) {
            .saber, .staff, .umbrella, .pipe, .fork => .{
                .from = .wrist,
                .deg = .{ -115, -45, -135 },
                .behind = .{ true, true, false },
            },
            .fangs => .{
                .from = .wrist,
                .deg = .{ -112, -48, -132 },
                .off = .{ .{ -3, -4 }, .{ 0, -4 }, .{ 0, 0 } },
                .behind = .{ true, true, false },
            },
            .buster, .punch, .iron, .drill, .thrower => .{ .deg = .{ -60, -95, -85 } },
            .wheel => .{
                .from = .wrist,
                .deg = .{ 180, 90, 90 },
                .behind = .{ true, true, false },
                .broad = .{ 0.45, 1, 1 },
                .off = .{ .{ 0, 0 }, .{ 7, -2 }, .{ 0, 0 } },
            },
        },
        .folded => switch (arm) {
            .fangs => .{ .deg = .{ 20, 90, -90 }, .grown = @splat(0.5) },
            .thrower => .{ .deg = .{ 45, 90, 90 }, .grown = @splat(0.5) },
            .wheel => .{ .deg = .{ 20, 90, 90 }, .broad = edge_on, .grown = @splat(0.2) },
            .saber,
            .buster,
            .punch,
            .staff,
            .iron,
            .umbrella,
            .pipe,
            .drill,
            => .{ .deg = .{ 20, 88, -88 }, .grown = .{ 0.35, 0.15, 0.35 } },
            .fork => .{ .deg = .{ 20, 88, -88 }, .grown = @splat(0.66) },
        },
    };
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
    const shown: layout.Cell = @bitCast(body.cell);
    const index = cell_of(shown.tx, shown.ty) orelse return;
    const size: layout.Size = @bitCast(body.size);
    const feet = [2]f64{
        @round(body.x) + @as(f64, @floatFromInt(size.w)) * layout.tile_px / 2,
        @round(body.y) + 46,
    };
    const facing: arm_band.Facing = switch (player.dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
    const place = place_of(arm);
    const way_of = @backingInt(facing);
    const angle = place.deg[way_of];
    const off = place.off[way_of];
    const ahead: f64 = if (player.dir == .left) -1 else 1;
    var scratch: Scratch = undefined;
    scratch.begin(.{ feet[0] - window / 2, feet[1] - 72 }, .{ window, 96 });
    const both: []const Hands.Which = both: {
        if (arm != .fangs) break :both &.{place.from};
        break :both if (place.from == .fist) &.{ .other, .fist } else &.{ .wrist, .wrist };
    };
    for (both, 0..) |which, k| {
        const hand = hands_rest.hands.at(which, player.dir, index);
        // the second fang crosses the first or stands off it
        const own = pick: {
            if (arm != .fangs or k > 0) break :pick angle;
            break :pick if (facing == .right) angle + 42 else -180 - angle;
        };
        cyborg_rest.draw(layer.lit_pen(), layer.pen(), &scratch, arm, .{
            .at = .{ feet[0] + hand[0] + ahead * off[0], feet[1] + hand[1] + off[1] },
            .deg = if (player.dir == .left) 180 - own else own,
            .level = player.gain,
            .t = game.tick / 2,
            .grown = place.grown[way_of],
            .broad = place.broad[way_of],
            .floor = feet[1] + 3,
        });
    }
    layer.put(sorted, if (place.behind[way_of]) feet_key - over_body else feet_key + over_body);
}

/// the body's own cell in the order of hands/rest.zig, null: an arm's strip
fn cell_of(tx: u8, ty: u8) ?usize {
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
