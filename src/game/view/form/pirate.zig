//! the pirate beside his body: the water, the loose hat and his fist over it while he changes hats

const std = @import("std");
const stored = @import("../../art/base/stored.zig");
const Game = @import("../../Game.zig");
const Sorted = @import("engine:Sorted.zig");
const pirate_pack = @import("../../art/form/pirate/pack.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const player_form_pirate = @import("../../player/form/pirate.zig");
const player_look = @import("../../player/look.zig");
const key_bias = @import("../key_bias.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const form_plain = @import("plain.zig");

pub const light = form_plain.light;

/// the water he bows into, and what is left of it after
pub fn add_field(sorted: *Sorted, game: *const Game) void {
    const player = &game.player;
    if (player.form != .pirate) return;
    if (player.pool.frame()) |frame| {
        add_pool(sorted, player.pool.dir, frame, player_form_pirate.ground(player.pool.pos));
    }
    if (player.mode != .swap) return;
    const frame = player.mode_ticks / fight_form_pirate.frame_ticks;
    add_pool(sorted, player.dir, frame, player_form_pirate.ground(player.pos));
}

pub fn add(
    sorted: *Sorted,
    game: *const Game,
    _: f32,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    if (player.form != .pirate or player.mode != .swap) return;
    const frame = player.mode_ticks / fight_form_pirate.frame_ticks;
    const at = feet_of(body);

    if (player.flinching() or frame >= pirate_pack.loose_frames) return;
    const facing: usize = @backingInt(player_form_pirate.facing(player.dir));
    const flip = player.dir == .left;
    const table = &pirate_pack.table;
    const hat: usize = @backingInt(player.hats.set);
    const level = player_form_pirate.level(player) - 1;
    const loose = table.hat[hat][level][facing][frame];
    if (loose == pirate_pack.no_body) return;
    const foot = table.hat_foot[hat][level][facing][frame];
    const front = feet_key + key_bias.sword_front;
    sorted.add_keyed(stored.standing(at, loose, foot, flip), front);
    const fist = table.fist[facing][frame];
    const fist_foot = table.fist_foot[facing][frame];
    sorted.add_keyed(stored.standing(at, fist, fist_foot, flip), front);
}

// it lies flat on the ground, under him and whatever stands there
fn add_pool(sorted: *Sorted, dir: SheetStrip.Dir, frame: usize, at: [2]f32) void {
    const facing: usize = @backingInt(player_form_pirate.facing(dir));
    const body = pirate_pack.table.pool[facing][frame];
    const foot = pirate_pack.table.pool_foot[facing][frame];
    const pool = stored.standing(at, body, foot, dir == .left);
    sorted.add_ground(cell.flat(pool));
}

// the ground his drawn body stands on
fn feet_of(body: layout.Sprite) [2]f32 {
    const size: layout.Size = @bitCast(body.size);
    const corner = stored.stand(body);
    return .{
        corner[0] + @as(f32, @floatFromInt(size.feet_x)),
        corner[1] - @as(f32, @floatFromInt(size.feet_up)),
    };
}

test "the bow under every hat, level and facing: the water all through, the hat and his fist" {
    const t = std.testing;
    for (std.enums.values(fight_form_pirate.Hat)) |hat| for (1..pirate_pack.levels + 1) |level| {
        var game = Game.init_plain();
        game.player.form = .pirate;
        game.player.hats = .{ .set = hat, .levels = .initFill(@intCast(level)) };
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            game.player.dir = dir;
            game.player.mode = .swap;
            var loose: usize = 0;
            for (0..fight_form_pirate.swap_ticks) |tick| {
                game.player.mode_ticks = @intCast(tick);
                const figure = player_look.sprite(&game.player);
                var room: Sorted.Buffers(8, 8) = .{};
                var out = room.sorted();
                add_field(&out, &game);
                add(&out, &game, 0, player_look.drawn(&game.player, figure), 0);
                try t.expect(out.n_ground == 1 and (out.n == 0 or out.n == 2));
                loose += @intFromBool(out.n == 2);
            }
            // under water for a frame or a few, on his head at the end
            const seen = loose / fight_form_pirate.frame_ticks;
            try t.expect(seen >= 14 and seen <= pirate_pack.loose_frames);
        }
    };
}
