//! the field of crows as drawn: the wall, the two dead trees, every bird on its own ground

const Sorted = @import("engine:Sorted.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const stored = @import("../../../art/base/stored.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const CrowField = @import("../../../system/form/zombie/CrowField.zig");

const Tables = zombie_pack.Tables;
const Pieces = Tables.Of(.gate);

// both walls, both trees
const things = 4;
pub const max_sprites = things + CrowField.birds_most;

// px from its foot (gate_moves.py, morph_gate.py alive_)
const left_wall = -85;
const right_wall = 86;
const trees = [2][2]f32{ .{ -50, 2 }, .{ 52, 3 } };
// px round it that any of it reaches
const wide = 114;
const above = 64;
const below = 80;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const x: f32 = @as(f32, CrowField.foot[0]) - cam[0];
    const y: f32 = @as(f32, CrowField.foot[1]) - cam[1];
    if (x < -wide or x > view[0] + wide or y < -below or y > view[1] + above) return;
    add_thing(sorted, .left, 0, .{ left_wall, 0 });
    add_thing(sorted, .right, 0, .{ right_wall, 0 });
    for (trees, 0..) |at, nth| add_thing(sorted, .trees, nth, at);

    const field = &game.crow_field;
    const him = fixed.to_float(game.player.feet_middle());
    const half = field.clock % CrowField.frame_ticks == 1;
    for (&field.birds, 0..) |*bird, nth| {
        const shown = field.shown(nth, him[0]);
        const pos = bird.drawn(half);
        const up = @round(pos[2] + shown.up);
        const at = [2]f32{ @round(pos[0]), @round(pos[1]) - up };
        // on his shoulder it is before him
        const near: f32 = if (bird.act == .rides) 1 else 0;
        const first = Pieces.strip(.birds, 1, .right).first;
        for (Tables.pieces(&Tables.frames[first + @backingInt(shown.pose)])) |piece| {
            const drawn = player_form_zombie.placed_piece(piece, at, bird.left);
            const high: u8 = @intFromFloat(@max(0, @min(up, 255)));
            sorted.add_keyed(stored.aloft(drawn, high), pos[1] + near);
        }
    }
}

fn add_thing(sorted: *Sorted, move: Pieces.Move, nth: usize, off: [2]f32) void {
    const strip = Pieces.strip(move, 1, .right);
    const at = [2]f32{ CrowField.foot[0] + off[0], CrowField.foot[1] + off[1] };
    for (Tables.pieces(&Tables.frames[strip.first + nth])) |piece| {
        sorted.add_keyed(player_form_zombie.placed_piece(piece, at, false), at[1]);
    }
}

test "the field keeps to its sprites, a man driven off or the zombie let through, none far off" {
    const t = @import("std").testing;
    const test_util = @import("../../../system/test_util.zig");
    const view = [2]f32{ 320, 180 };
    var room: Sorted.Buffers(max_sprites * 2, 8) = .{};
    for ([_]bool{ false, true }) |is_zombie| {
        var game = Game.init();
        game.mobs.n = 0;
        game.step(.empty);
        if (is_zombie) game.player.form = .zombie;
        test_util.feet_at(&game, fixed.from_px(.{ CrowField.foot[0], CrowField.foot[1] + 60 }));
        for (0..400) |_| {
            game.vitals.form_time = 60_000;
            game.step(test_util.press(.up));
            var sorted = room.sorted();
            const x: f32 = @floatFromInt(CrowField.foot[0] - 160);
            const y: f32 = @floatFromInt(CrowField.foot[1] - 90);
            add(&sorted, &game, .{ x, y }, view);
            try t.expectEqual(max_sprites, sorted.n);
            sorted = room.sorted();
            add(&sorted, &game, .{ x + 400, y }, view);
            try t.expectEqual(0, sorted.n);
        }
    }
}
