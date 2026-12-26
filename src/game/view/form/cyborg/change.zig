//! the cyborg's change as drawn: the arm falls onto him, on him it cools; back it flies home

const std = @import("std");
const palette = @import("palette");
const cull = @import("engine:cull.zig");
const daylight = @import("engine:daylight.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const cyborg_change_called = @import("../../../art/form/cyborg/change/called.zig");
const WornPx = @import("../../../art/form/cyborg/WornPx.zig");
const stored = @import("../../../art/base/stored.zig");
const player_look = @import("../../../player/look.zig");
const player_form_cyborg = @import("../../../player/form/cyborg.zig");
const player_form_cyborg_change = @import("../../../player/form/cyborg/change.zig");
const CyborgChange = @import("../../../system/form/cyborg/Change.zig");
const system_form_cyborg = @import("../../../system/form/cyborg.zig");
const Layer = @import("../../fight/Layer.zig");
const key_bias = @import("../../key_bias.zig");

const Run = CyborgChange.Run;

/// both ways at once: he may change back while the ground still smokes
pub const max_sprites = 540;

/// cracks and the shadow of what falls lie under all who stand near
const under_all = 60;
// the soles of a cell stand so far over its lower edge
const sole: i16 = arm_band.cell * layout.tile_px - cyborg_change_called.feet_in_cell[1];

pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, draw_t: f32, cam: [2]f32) void {
    const change = &game.cyborg_change;
    const into = change.into.frame() < cyborg_change_called.into_gone;
    const back = change.back.frame() < cyborg_change_called.back_gone;
    if (!into and !back) return;
    const on: On = .{ .sorted = sorted, .layer = layer, .cam = cam };
    const level = player_form_cyborg.body_level(&game.player);
    if (into) add_into(on, &change.into, level);
    if (into) add_boot(on, &game.player, &change.into, draw_t);
    if (back) add_back(on, &change.back, level);
    layer.begin(cam);
}

const On = struct {
    sorted: *Sorted,
    layer: *Layer,
    cam: [2]f32,

    fn pen(on: On, run: *const Run) Layer.Pen {
        on.layer.begin(on.cam);
        var out = on.layer.pen();
        // his cell's middle lies between two px
        if (run.dir == .left) out.mirror = feet_of(run)[0] - 0.5;
        return out;
    }

    fn put(on: On, key: f32) void {
        on.layer.put(on.sorted, key);
    }
};

fn feet_of(run: *const Run) [2]f64 {
    return .{ @floatFromInt(run.stood.at[0]), @floatFromInt(run.stood.at[1] - sole) };
}

fn stage_of(run: *const Run) cyborg_change_called.Stage {
    return .{
        .feet = feet_of(run),
        .facing = player_form_cyborg_change.facing(run.dir),
        .earth = run.stood.earth,
        .grass = run.stood.grass,
        .water = run.stood.water,
    };
}

fn add_into(on: On, run: *const Run, level: u8) void {
    const t = run.frame();
    const stage = stage_of(run);
    var read: Cells.Read = undefined;
    read.spot = null;
    const cells: Cells = .{ .facing = stage.facing, .level = level, .read = &read };
    const row: f32 = @floatFromInt(run.stood.at[1]);

    cyborg_change_called.into_ground(on.pen(run), stage, t);
    on.put(row - under_all);

    var pen = on.pen(run);
    cyborg_change_called.into_arm(pen, cells, stage, t);
    if (cyborg_change_called.into_arm_behind(stage.facing, t)) {
        on.put(row + key_bias.sword_behind);
        pen = on.pen(run);
    }
    cyborg_change_called.into_over(pen, cells, stage, t);
    if (cyborg_change_called.lens(stage.facing, t)) |lens| {
        cyborg_change_called.boot(pen, .{ stage.feet[0] + lens[0], stage.feet[1] + lens[1] }, t);
    }
    on.put(row + key_bias.sword_front);
}

// the flare's last frames burn in the lens of his own body, wherever he goes
fn add_boot(on: On, player: *const Player, run: *const Run, draw_t: f32) void {
    const t = run.frame();
    if (t < cyborg_change_called.into_frames or player.form != .cyborg) return;
    switch (player.mode) {
        .idle, .walk, .run => {},
        .roll, .attack, .morph, .swap => return,
    }
    const lens: [2]f64 = switch (player.dir) {
        .right => .{ 5, -14 },
        .left => .{ -6, -14 },
        .down => .{ 2, -13 },
        .up => return,
    };
    const body = player_look.framed(player, player_look.sprite_at(player, draw_t));
    const stands = stored.stand(body);
    on.layer.begin(on.cam);
    const at = [2]f64{ stands[0] + lens[0], stands[1] - sole + lens[1] };
    cyborg_change_called.boot(on.layer.pen(), at, t);
    on.put(cull.bottom(body) + key_bias.sword_front);
}

fn add_back(on: On, run: *const Run, level: u8) void {
    const t = run.frame();
    const stage = stage_of(run);
    var read: Cells.Read = undefined;
    read.spot = null;
    const cells: Cells = .{ .facing = stage.facing, .level = level, .read = &read };
    const row: f32 = @floatFromInt(run.stood.at[1]);

    const behind = cyborg_change_called.back_arm_behind(stage.facing, t);
    if (behind) {
        cyborg_change_called.back_arm(on.pen(run), cells, stage, t);
        on.put(row + key_bias.sword_behind);
    }
    const pen = on.pen(run);
    cyborg_change_called.back_seam(pen, cells, stage, t);
    if (!behind) cyborg_change_called.back_arm(pen, cells, stage, t);
    cyborg_change_called.back_over(pen, stage, t);
    on.put(row + key_bias.sword_front);
}

// the arm's own cells at the level he wears, px by px
const Cells = struct {
    facing: arm_band.Facing,
    level: u8,
    read: *Read,

    // the spot whose px are out: a figure asks for all of one after the other. no defaults: `.{}`
    // would fill all 3 KB of px each frame
    const Read = struct { spot: ?usize, px: WornPx };

    pub fn at(cells: Cells, spot: usize, column: usize, row: usize) palette.Color {
        if (cells.read.spot != spot) {
            const tx, const ty = arm_band.change.tile_of(cells.facing, spot);
            const side = arm_band.cell;
            const body = cell.sprite(0, 0, cell.at(tx, ty), side, side);
            cells.read.px.read(cells.level, body);
            cells.read.spot = spot;
        }
        return cells.read.px.at(column, row);
    }
};

// the air burns behind the arm, the blow, the hot steel as it cools; back its jet
const fire_color = 0xffa040;
const fire_radius = 58;
const fire_up = 10;

/// by night the change is seen by its own fire
pub fn light(player: *const Player, sun: [3]f32, sprite: layout.Sprite) ?layout.Light {
    if (!system_form_cyborg.own_change(player)) return null;
    const t = player_form_cyborg_change.frame(player);
    const facing = player_form_cyborg_change.facing(player.dir);
    const back = player_form_cyborg_change.is_back(player);
    const burns = if (back)
        cyborg_change_called.back_fire(facing, t)
    else
        cyborg_change_called.into_fire(facing, t);
    const fire = burns orelse return null;
    const stands = stored.stand(sprite);
    const across: f32 = @floatCast(if (player.dir == .left) -fire.x else fire.x);
    return .{
        .x = stands[0] + across,
        .y = stands[1] - sole,
        .radius = @floatCast(fire_radius * fire.share),
        .color = daylight.by_night(fire_color, sun),
        .height = @floatCast(fire_up + fire.up),
    };
}

fn run_at(age: usize, dir: @FieldType(Run, "dir")) Run {
    return .{
        .age = @intCast(age),
        .dir = dir,
        .stood = .{ .at = .{ 400, 300 }, .grass = true, .earth = true },
    };
}

test "cyborg change: every frame drawn within its room, left is right turned over" {
    const t = std.testing;
    const Dir = @FieldType(Run, "dir");
    var most = [2]usize{ 0, 0 };
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites * 2, 0) = .{};
    const frame_ticks = player_form_cyborg_change.frame_ticks;
    for ([_]u8{ 1, 2, 3 }) |level| for (0..cyborg_change_called.back_gone) |frame| {
        var wide: std.EnumArray(Dir, [2]usize) = undefined;
        for (std.enums.values(Dir)) |dir| for ([_]bool{ false, true }) |back| {
            var sorted = buffers.sorted();
            const on: On = .{ .sorted = &sorted, .layer = &layer, .cam = .{ 250, 180 } };
            const run = run_at(frame * frame_ticks, dir);
            if (back) add_back(on, &run, level) else add_into(on, &run, level);
            const way = @intFromBool(back);
            wide.getPtr(dir)[way] = sorted.n;
            most[way] = @max(most[way], sorted.n);
            const lifts = cyborg_change_called.Into.lifts;
            const drawn = if (back) frame < 40 else frame > 0 and frame < lifts;
            errdefer std.debug.print("{t} back {} frame {d} level {d}\n", .{
                dir, back, frame, level,
            });
            if (drawn) try t.expect(sorted.n > 0);
        };
        // a run is cut anew at 16 px: turned over it may lie in one more piece
        for (wide.get(.left), wide.get(.right)) |left, right| {
            try t.expect(@max(left, right) - @min(left, right) <= 12);
        }
    };
    errdefer std.debug.print("in {d}, back {d} of {d}\n", .{ most[0], most[1], max_sprites });
    try t.expect(most[0] + most[1] <= max_sprites);
    try t.expect((most[0] + most[1]) * 5 > max_sprites * 3);
}

test "cyborg change: by night its fire lights the ground, by day it adds none" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    for ([_]bool{ false, true }) |back| {
        var game = Game.init_plain();
        game.mobs.n = 0;
        game.player.form = if (back) .cyborg else .human;
        if (!back) _ = game.inventory.add(.plated_ring, 1);
        game.step(.empty);
        game.step(test_util.press(.morph));
        var lit: usize = 0;
        while (game.player.mode == .morph) : (game.step(.empty)) {
            const sprite = player_look.sprite(&game.player);
            const night = light(&game.player, .{ 0.05, 0.05, 0.1 }, sprite) orelse continue;
            lit += @intFromBool(night.color != 0 and night.radius > 8);
            try t.expectEqual(0, light(&game.player, .{ 1, 1, 1 }, sprite).?.color);
        }
        try t.expect(lit > 10);
    }
}
