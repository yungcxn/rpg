//! the player as sprites: body, sword overlay, held lantern, carried thing, wading

const std = @import("std");
const art = @import("../art.zig");
const tile_px = art.tile_px;
const world_mod = @import("../world.zig");
const Game = @import("../Game.zig");
const View = @import("View.zig");
const Player = @import("../Player.zig");
const flora = @import("../flora.zig");
const common = @import("frames.zig");
const Dynamic = @import("dynamic.zig");
const Lantern = @import("../Game/Lantern.zig");
const held_lantern = Lantern.held_lantern;
const Dir = art.Dir;

const sword_offset = [2]f32{ -tile_px, -tile_px / 2 };
const sword_feet_up = 8;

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

fn stance(game: *const Game, look: View) Stance {
    const on_ground = game.player.sprite_at(look.draw_t);
    var me = on_ground;
    me.y -= game.player.hop_lift();
    return .{ .me = me, .feet_key = world_mod.bottom(on_ground) };
}

const afterimage_dither_from = 3;
const behind_player = 0.01;

// the dash's afterimages: the body's cell where it was, shining; the oldest flicker
fn add_afterimages(dyn: *Dynamic, game: *const Game, me: art.Sprite, feet_key: f32) void {
    var found: [Player.trail_ticks / Player.trail_gap][2]f32 = undefined;
    for (game.player.afterimages(&found), 0..) |was, i| {
        if (i >= afterimage_dither_from and (game.tick + i) % 2 == 1) continue;
        var ghost = me;
        ghost.x += was[0] - game.player.pos[0];
        ghost.y += was[1] - game.player.pos[1];
        var cell: art.Cell = @bitCast(ghost.cell);
        cell.glow = true;
        ghost.cell = @bitCast(cell);
        const age: f32 = @floatFromInt(i + 1);
        const key = feet_key + was[1] - game.player.pos[1] - behind_player * age;
        dyn.add_keyed(game.player.drawn(ghost), key);
    }
}

pub fn add(dyn: *Dynamic, game: *const Game, look: View) flora.Wade {
    const bias = Dynamic.key_bias;
    const here = stance(game, look);
    const me = here.me;
    const feet_key = here.feet_key;
    const shown = game.hurt_cool == 0 or game.hurt_cool / blink_ticks % 2 == 0;
    const wade = game.wade();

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
        add_afterimages(dyn, game, me, feet_key);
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

pub fn add_ripple(dyn: *Dynamic, game: *const Game, look: View) void {
    const bias = Dynamic.key_bias;
    const me = stance(game, look).me;
    const feet_box = game.player.feet();
    const max_tile = [2]f32{ world_mod.w - 1, world_mod.h - 1 };
    const feet_tile = [2]usize{
        @intFromFloat(std.math.clamp((feet_box[0] + feet_box[2] / 2) / tile_px, 0, max_tile[0])),
        @intFromFloat(std.math.clamp((feet_box[1] + feet_box[3] / 2) / tile_px, 0, max_tile[1])),
    };
    const wading = game.world.shallow[feet_tile[1] * world_mod.w + feet_tile[0]];

    if (wading and game.player.hop == null) {
        const ripple = art.sprite(me.x, me.y + tile_px, art.objects.ripple, 1, 1);
        dyn.add_keyed(ripple, stance(game, look).feet_key + bias.ripple);
    }
}
