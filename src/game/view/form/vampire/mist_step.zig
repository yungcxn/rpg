//! the vampire's roll drawn as the mist step: he dissolves into a dark river, runs in it, reforms

const std = @import("std");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const Stage = @import("Stage.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const base_sheet = @import("../../../art/base/sheet.zig");
const lighting = @import("../../../world/lighting.zig");
const mist = @import("../../../art/form/vampire/mist.zig");

// the most sprites a frame: the half dissolved body beside the widest river
pub const max_sprites = 560;

const over: f32 = 0.4;
// px over the ground: the river's middle, the ribbon, the eyes
const river_up = 4;
const ribbon_up = 8;
const eyes_up = 6;
// a river's length by its cloud's, and how much flatter it lies
const long = 1.5;
const flat = 0.55;
const least_high = 2.5;
// the clouds long enough to run a ribbon and show the eyes
const runs_from = 9;

/// whether the body itself is drawn this tick (the step's first and last frames), not the mist
pub fn whole(player: *const Player) bool {
    return beat_of(player) == null;
}

// the step's frame while it is more than the plain body
fn beat_of(player: *const Player) ?usize {
    if (player.form != .vampire or player.mode != .roll) return null;
    const frame = player.mode_ticks * mist.frames / Player.roll_ticks;
    if (frame >= mist.frames or mist.beats[frame].body == 1) return null;
    return frame;
}

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    const frame = beat_of(player) orelse return;
    const beat = mist.beats[frame];
    const pen = layer.pen();
    const dusky = lighting.night_share(game.hour()) >= 0.5;
    if (beat.body > 0) thinned(pen, body, beat.body, dusky);
    const cloud = beat.cloud orelse return layer.put(sorted, feet_key);
    const colors = if (dusky) mist.dusk else mist.cold;
    const stage: Stage = .of(player);
    const upright = player.dir == .up or player.dir == .down;
    const middle = stage.at(beat.ahead, river_up);
    const length = cloud[0] * long;
    const height = @max(least_high, cloud[1] * flat);
    const w, const h = if (upright) .{ height * 1.6, length } else .{ length, height };
    mist.cloud(pen, middle[0], middle[1], w, h, cloud[2], frame + 1, colors);
    if (cloud[0] > runs_from) {
        const tail = stage.at(beat.ahead - cloud[0] * 2.4, ribbon_up);
        const head = stage.at(beat.ahead + cloud[0] * 1.8, ribbon_up);
        const phase = @as(f64, @floatFromInt(frame + 1)) * 1.3;
        mist.ribbon(pen, tail, head, phase, 0.5);
        if (player.dir != .up) {
            const at = stage.at(beat.ahead + cloud[0] * 0.7, eyes_up);
            // the pair is four px wide, drawn from its left eye
            const left: f64 = switch (player.dir) {
                .right => 0,
                .left => 4,
                .up, .down => 2,
            };
            mist.eyes(pen, at[0] - left, at[1]);
        }
    }
    layer.put(sorted, feet_key + over);
}

// the drawn body with only `share` of its px kept, in its night coat once it is night
fn thinned(pen: Layer.Pen, body: layout.Sprite, share: f64, dusky: bool) void {
    const cell: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    const w = @as(usize, size.w) * layout.tile_px;
    const left = @as(usize, cell.tx) * layout.tile_px;
    const top = @as(usize, cell.ty) * layout.tile_px;
    for (0..@as(usize, size.h) * layout.tile_px) |y| for (0..w) |x| {
        const drawn = base_sheet.pixel(left + x, top + y);
        const shown: u4 = if (dusky) @intCast(drawn) else base_sheet.day_coat[drawn];
        const color: palette.Color = @fromBackingInt(shown);
        if (color == .clear) continue;
        const column: f64 = @floatFromInt(if (cell.flip) w - 1 - x else x);
        const row: f64 = @floatFromInt(y);
        if (!pen.kept(column, row, share)) continue;
        pen.put(@floor(body.x) + column, @floor(body.y) + row, color);
    };
}

test "mist step: the body is whole at its ends, gone between, its sprites fit" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const player_look = @import("../../../player/look.zig");
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var layer: Layer = .{};
    for ([_][]const u8{ "right", "left", "up", "down" }) |way| {
        var game = Game.init_plain();
        // the widest coat
        game.skilltree.owned.insert(.coat_2);
        game.skilltree.owned.insert(.coat_3);
        game.player.form = .vampire;
        game.player.dir = std.meta.stringToEnum(@TypeOf(game.player.dir), way).?;
        game.step(test_util.press(.roll));
        var hidden: usize = 0;
        while (game.player.mode == .roll) {
            var sorted = buffers.sorted();
            const body = player_look.drawn(&game.player, player_look.sprite(&game.player));
            layer.begin(.{ body.x - 140, body.y - 80 });
            add(&sorted, &layer, &game, body, 0);
            try t.expect(sorted.n < max_sprites);
            try t.expectEqual(whole(&game.player), sorted.n == 0);
            hidden += @intFromBool(!whole(&game.player));
            game.step(.empty);
        }
        try t.expect(hidden > 10 and whole(&game.player));
    }
}
