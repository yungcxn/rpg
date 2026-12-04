// the player as sprites: body, sword overlay, held lantern, carried thing, wading
const std = @import("std");
const art = @import("../art.zig");
const tile_px = art.tile_px;
const world_mod = @import("../world.zig");
const Game = @import("../Game.zig");
const Player = @import("../Player.zig");
const flora = @import("../flora.zig");
const common = @import("frames.zig");
const Dynamic = @import("dynamic.zig");
const Dir = art.Dir;

const sword_offset = [2]f32{ -tile_px, -tile_px / 2 };
const sword_feet_up = 8;

const hand = std.enums.EnumArray(Dir, [2]f32).init(.{
    .down = .{ 12, 17 },
    .up = .{ 1, 15 },
    .right = .{ 9, 17 },
    .left = .{ 1, 17 },
});

pub const flame = [2]f32{ 3, 4 };
const carry_dy = 11;

fn sword_sprite(p: *const Player, me: art.Sprite) ?art.Sprite {
    if (p.mode != .attack) return null;
    const f = p.swing_phase();
    const b = p.blade_block();
    var c: art.Cell = @bitCast(switch (p.dir) {
        .right, .left => art.sword.right(b)[f],
        .down => art.sword.down(b)[f],
        .up => art.sword.up(b)[f],
    });

    c.flip = p.dir == .left;
    const x = me.x + p.overhang();
    const at = [2]f32{ x + sword_offset[0], me.y + sword_offset[1] };
    return art.feet_up(art.sprite(at[0], at[1], @bitCast(c), 3, 3), sword_feet_up);
}

pub const Flame = struct { at: [2]f32, foot: f32 };

pub fn lantern_flame(game: *const Game) ?Flame {
    const s = held_lantern(game, game.player.sprite()) orelse return null;
    return .{ .at = .{ s.x + flame[0], s.y + flame[1] }, .foot = world_mod.bottom(s) };
}

pub fn held_lantern(game: *const Game, me: art.Sprite) ?art.Sprite {
    const p = &game.player;
    const hands_free = p.mode != .roll and p.mode != .morph and p.shape().lantern;
    if (game.inventory.held != .lantern or !hands_free) return null;
    const o = hand.get(game.player.dir);
    return art.sprite(me.x + o[0], me.y + o[1], art.items.lantern_held, 1, 1);
}

test "the sword overlay stands on the player's feet row (its shadow and light count from there)" {
    var g = Game.init(&world_mod.overworld);
    g.player.mode = .attack;
    const me = g.player.sprite_at(0);
    const sw = sword_sprite(&g.player, me).?;
    const size: art.Size = @bitCast(sw.size);
    try std.testing.expect(!size.flat);
    try std.testing.expectEqual(world_mod.bottom(me), world_mod.bottom(sw) - size.feet_up);
}

const blink_ticks = 4;
const Stance = struct { me: art.Sprite, feet_key: f32 };

fn stance(game: *const Game) Stance {
    const on_ground = game.player.sprite_at(game.draw_t);
    var me = on_ground;
    me.y -= game.player.hop_lift();
    return .{ .me = me, .feet_key = world_mod.bottom(on_ground) };
}

pub fn add(dyn: *Dynamic, game: *const Game) flora.Wade {
    const bias = Dynamic.key_bias;
    const here = stance(game);
    const me = here.me;
    const feet_key = here.feet_key;
    const shown = game.hurt_cool == 0 or game.hurt_cool / blink_ticks % 2 == 0;
    const wade: flora.Wade = if (game.player.hop != null) .none else blk: {
        const feet_box = game.player.feet();
        const mid = [2]f32{ feet_box[0] + feet_box[2] / 2, feet_box[1] + feet_box[3] / 2 };
        break :blk flora.wade_at(&game.world.tall, world_mod.w, mid);
    };

    if (wade.kind != .none) {
        dyn.add_keyed(flora.parted(wade), feet_key + bias.wade_back);
        const body: art.Size = @bitCast(me.size);
        const player = &game.player;
        const stepping = player.mode == .walk or player.mode == .run;
        const half_steps = player.frame() * 2 / player.strip().frames % 2;
        const rustle: u1 = if (stepping) @intCast(half_steps) else 0;
        if (shown) for (0..body.w) |i| {
            const x = me.x + @as(f32, @floatFromInt(i * tile_px));
            const front = flora.front(wade, x, feet_key, rustle);
            dyn.add_keyed(front, feet_key + bias.wade_front);
        };
    }

    if (shown) {
        dyn.add_keyed(game.player.drawn(me), feet_key);
        if (sword_sprite(&game.player, me)) |sw| {
            const side = game.player.dir == .left or game.player.dir == .right;
            const behind = game.player.dir == .up or (side and game.player.swing_phase() == 0);
            const shift = if (behind) bias.sword_behind else bias.sword_front;
            dyn.add_keyed(sw, feet_key + shift);
        }
        if (held_lantern(game, me)) |s| dyn.add(s);
        if (game.carry) |i| {
            const cell = common.object_cell(game.world.obj_kind[i]);
            const at = [2]f32{ me.x, me.y - carry_dy };
            dyn.add_keyed(art.sprite(at[0], at[1], cell, 1, 1), feet_key + bias.carried);
        }
    }

    return wade;
}

pub fn add_ripple(dyn: *Dynamic, game: *const Game) void {
    const bias = Dynamic.key_bias;
    const me = stance(game).me;
    const feet_box = game.player.feet();
    const max_tile = [2]f32{ world_mod.w - 1, world_mod.h - 1 };
    const feet_tile = [2]usize{
        @intFromFloat(std.math.clamp((feet_box[0] + feet_box[2] / 2) / tile_px, 0, max_tile[0])),
        @intFromFloat(std.math.clamp((feet_box[1] + feet_box[3] / 2) / tile_px, 0, max_tile[1])),
    };
    const wading = game.world.shallow[feet_tile[1] * world_mod.w + feet_tile[0]];

    if (wading and game.player.hop == null) {
        const ripple = art.sprite(me.x, me.y + tile_px, art.objects.ripple, 1, 1);
        dyn.add_keyed(ripple, stance(game).feet_key + bias.ripple);
    }
}
