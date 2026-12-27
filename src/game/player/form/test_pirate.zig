//! tests: the pirate's body out of the store, his hats and the bow that changes them

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../Player.zig");
const Form = @import("../Form.zig");
const world_grid = @import("../../world/grid.zig");
const skim = @import("../../art/form/pirate/skim.zig");
const player_look = @import("../look.zig");
const pirate_pack = @import("../../art/form/pirate/pack.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const player_form_pirate = @import("pirate.zig");

const testing = std.testing;
const solid: *const world_grid.Tiles.Solid = &.empty;

fn hatted(hat: fight_form_pirate.Hat, level: u2) Player {
    var player: Player = .init(fixed.from_px(.{ 400, 400 }));
    player.form = .pirate;
    player.hats = .{ .set = hat, .levels = .initFill(level) };
    return player;
}

test "in every mode, hat, level and facing his feet stand where the figure's do, mirrored left" {
    for (std.enums.values(fight_form_pirate.Hat)) |hat| for (1..pirate_pack.levels + 1) |level| {
        var player = hatted(hat, @intCast(level));
        for (std.enums.values(Player.Mode)) |mode| for (0..60) |n| {
            const tick: u32 = @intCast(n);
            player.mode = mode;
            player.mode_ticks = switch (mode) {
                .roll => @min(tick, player.rolling.ticks - 1),
                .swap => @min(tick, fight_form_pirate.swap_ticks - 1),
                .idle, .walk, .run, .attack, .morph => tick,
            };
            for (std.enums.values(SheetStrip.Dir)) |dir| {
                player.dir = dir;
                const figure = player_look.sprite(&player);
                const body = player_look.drawn(&player, figure);
                try testing.expect(layout.body_of(body) != null);
                const size: layout.Size = @bitCast(body.size);
                const up: f32 = @floatFromInt(size.feet_up);
                try testing.expectEqual(cull.bottom(figure), cull.bottom(body) - up);
                const middle = body.x + @as(f32, @floatFromInt(@as(u32, size.w) * 8));
                const across: f32 = @floatFromInt(size.feet_x);
                try testing.expectEqual(figure.x + 8, middle + across);
                const cell: layout.Cell = @bitCast(body.cell);
                try testing.expectEqual(dir == .left, cell.flip);
            }
        };
    };
}

test "his steps come down on two frames of his walk and run, under every hat" {
    for (std.enums.values(fight_form_pirate.Hat)) |hat| for ([_]Player.Mode{ .walk, .run }) |mode| {
        var player = hatted(hat, 1);
        player.mode = mode;
        var seen: std.StaticBitSet(16) = .empty;
        for (0..40) |tick| {
            player.mode_ticks = @intCast(tick);
            seen.set(player_look.frame(&player));
        }
        for (player_form_pirate.steps) |step| try testing.expect(seen.isSet(step));
    };
}

test "standing for hours his breath still loops frame by frame, the dash runs all its frames" {
    var player = hatted(.feather, 1);
    const long = std.math.maxInt(u32) / 96 * 96;
    for (0..95) |tick| {
        player.mode_ticks = @intCast(tick);
        const early = player_look.frame(&player);
        player.mode_ticks = @intCast(long - 96 + tick);
        try testing.expectEqual(early, player_look.frame(&player));
    }
    player.mode = .roll;
    var seen: std.StaticBitSet(skim.way_frames) = .empty;
    for (0..player.rolling.ticks) |tick| {
        player.mode_ticks = @intCast(tick);
        seen.set(player_look.frame(&player));
    }
    try testing.expectEqual(skim.way_frames, seen.count());
}

test "the bow: the next hat counts from under the water on, the old one before it" {
    var player = hatted(.tricorn, 2);
    player.update(.{ .cycle_right = true }, solid);
    try testing.expectEqual(.swap, player.mode);
    for (1..fight_form_pirate.turned_at) |_| player.update(.{ .x = 1 }, solid);
    try testing.expectEqual(.flag, player.fighter());
    player.update(.{}, solid);
    try testing.expect(player.events.swapped and player.fighter() == .gun);
    for (fight_form_pirate.turned_at..fight_form_pirate.swap_ticks - 1) |_| {
        player.update(.{}, solid);
        try testing.expect(!player.events.swapped);
    }
    try testing.expectEqual(fixed.from_px(.{ 400, 400 }), player.pos);
    player.update(.{}, solid);
    try testing.expectEqual(.idle, player.mode);
}

test "cut by the dash early he keeps the old hat, late he has the new one; the water closes" {
    for ([_]u32{ 5, fight_form_pirate.turned_at + 3 }, [_]fight_form_pirate.Hat{
        .navy, .feather,
    }) |cut_at, want| {
        var player = hatted(.navy, 1);
        player.update(.{ .cycle_right = true }, solid);
        for (0..cut_at) |_| player.update(.{}, solid);
        player.update(.{ .press = .roll, .x = 1 }, solid);
        try testing.expectEqual(.roll, player.mode);
        try testing.expectEqual(want, player.hats.set);
        try testing.expect(player.pool.frame() != null);
        for (0..8) |_| player.update(.{}, solid);
        try testing.expectEqual(null, player.pool.frame());
    }
}

test "a press in the bow waits for its end; the swap key again changes on; one hat never bows" {
    var player = hatted(.scarf, 1);
    player.update(.{ .cycle_right = true }, solid);
    player.update(.{ .press = .light }, solid);
    for (1..fight_form_pirate.swap_ticks) |_| player.update(.{}, solid);
    try testing.expect(player.mode == .attack and player.fighter() == .flag);

    player = hatted(.scarf, 1);
    player.update(.{ .cycle_right = true }, solid);
    player.update(.{ .cycle_right = true }, solid);
    for (1..2 * fight_form_pirate.swap_ticks + 2) |_| player.update(.{}, solid);
    try testing.expectEqual(.bicorn, player.hats.set);
    try testing.expectEqual(.idle, player.mode);

    player = hatted(.tricorn, 0);
    player.update(.{ .cycle_right = true }, solid);
    try testing.expectEqual(.idle, player.mode);
}

test "the row: no cell of the sheet is his, his stride's frames are the pack's" {
    try testing.expectEqual(.pirate, Form.forms.get(.pirate).sets);
    for (std.enums.values(pirate_pack.Facing)) |facing| {
        try testing.expectEqual(8, pirate_pack.table.strip(.tricorn, 1, .walk, facing).count);
    }
}
