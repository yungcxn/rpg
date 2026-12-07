//! the player as sprites: body, vampire eyes, sword overlay, held lantern, carried thing, wading

const std = @import("std");
const art = @import("../art.zig");
const tile_px = art.tile_px;
const world_mod = @import("../world.zig");
const Game = @import("../Game.zig");
const View = @import("View.zig");
const Player = @import("../Player.zig");
const flora = @import("../flora.zig");
const Dynamic = @import("dynamic.zig");
const Lantern = @import("../Game/Lantern.zig");
const held_lantern = Lantern.held_lantern;
const carry = @import("carry.zig");
const rewind = @import("rewind.zig");
const vampire_eyes = @import("vampire_eyes.zig");
const Dir = art.Dir;

// the body's 48 px frame in the overlay: its corner from the body cell, its feet above its bottom
const frame_offset = [2]f32{ -tile_px, -tile_px / 2 };
const frame_feet_up = 8;
const room = art.sword.room;

fn sword_sprite(p: *const Player, me: art.Sprite) ?art.Sprite {
    if (p.mode != .attack or p.fighter() == .strikes) return null;
    const f = p.swing_phase();
    const b = p.blade_block();
    var c: art.Cell = @bitCast(art.sword.frame(b, p.smeared(), p.dir, f));

    c.flip = p.dir == .left;
    const room_before: f32 = if (c.flip) room.right else room.left;
    const x = me.x + p.overhang() + frame_offset[0] - room_before;
    const y = me.y + frame_offset[1] - room.up;
    const cell = art.sword.cell_tiles;
    const s = art.sprite(x, y, @bitCast(c), cell[0], cell[1]);
    const feet_x: i3 = if (c.flip) feet_off_middle else -feet_off_middle;
    return art.feet_x(art.feet_up(s, frame_feet_up + room.down), feet_x);
}

// the cell reaches further right than left: the body's feet stand left of its middle
const feet_off_middle = (room.right - room.left) / 2;
comptime {
    if ((room.right - room.left) % 2 != 0) @compileError("the feet between two px columns");
}

test "the sword overlay stands on the player's feet (its shadow and light count from there)" {
    var g = Game.init(&world_mod.overworld);
    g.player.mode = .attack;
    const me = g.player.sprite_at(0);
    const sw = sword_sprite(&g.player, me).?;
    const size: art.Size = @bitCast(sw.size);
    try std.testing.expect(!size.flat);
    try std.testing.expectEqual(world_mod.bottom(me), world_mod.bottom(sw) - size.feet_up);
    for ([_]Dir{ .right, .left }) |d| {
        g.player.dir = d;
        const side = sword_sprite(&g.player, me).?;
        const s: art.Size = @bitCast(side.size);
        const middle = side.x + @as(f32, @floatFromInt(s.w)) * tile_px / 2;
        try std.testing.expectEqual(me.x + tile_px / 2, middle + @as(f32, @floatFromInt(s.feet_x)));
    }
}

test "the overlay's 48 px body frame stays on the body, the left facing mirrored" {
    var g = Game.init(&world_mod.overworld);
    g.player.mode = .attack;
    for ([_]Dir{ .right, .left, .down, .up }) |d| {
        g.player.dir = d;
        const me = g.player.sprite_at(0);
        const sw = sword_sprite(&g.player, me).?;
        const frame_left = me.x + g.player.overhang() + frame_offset[0];
        const cell_w: f32 = @floatFromInt(room.cell_px[0]);
        // the frame's first column lands on the frame's left, or mirrored on its right
        const first = if (d == .left) sw.x + cell_w - 1 - room.left else sw.x + room.left;
        const want = if (d == .left) frame_left + room.frame_px - 1 else frame_left;
        try std.testing.expectEqual(want, first);
        try std.testing.expectEqual(me.y + frame_offset[1], sw.y + room.up);
    }
}

const blink_ticks = 4;
const Stance = struct { me: art.Sprite, feet_key: f32 };

fn stance(game: *const Game, look: View) Stance {
    const on_ground = game.player.sprite_at(look.draw_t);
    var me = on_ground;
    me.y -= game.player.hop_lift();
    return .{ .me = me, .feet_key = world_mod.bottom(on_ground) };
}

const behind_player = 0.01;

// the dash's afterimages as picked: tinted silhouettes of the lean where the body was, drawn
// between ticks like the body; the dither that thins the older ones is baked in their cells
fn add_afterimages(dyn: *Dynamic, game: *const Game, draw_t: f32, feet_key: f32) void {
    const player = &game.player;
    if (player.form != .cyborg) return;
    var found: [Player.trail_ticks / Player.trail_gap][2]f32 = undefined;
    const w = art.cyborg.afterimage_w;
    const centered = @as(f32, @floatFromInt(w - 1)) * tile_px / 2;
    for (player.afterimages(&found, draw_t), 0..) |was, i| {
        const cell = art.cyborg.afterimage(player.dir, i);
        const ghost = art.sprite(was[0] - centered, was[1] - tile_px, cell, w, w);
        const age: f32 = @floatFromInt(i + 1);
        const key = feet_key + was[1] - player.pos[1] - behind_player * age;
        dyn.add_keyed(ghost, key);
    }
}

pub fn add(dyn: *Dynamic, game: *const Game, look: View) flora.Wade {
    const bias = Dynamic.key_bias;
    const here = stance(game, look);
    const me = here.me;
    const feet_key = here.feet_key;
    // the hurt blink stops with the world: the body rides the rewind seen
    const blinked = game.hurt_cool > 0 and game.hurt_cool / blink_ticks % 2 == 1;
    const shown = !blinked or game.perks.rewind.holding();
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

    if (game.perks.soul.shown()) |s| dyn.add_keyed(s, world_mod.bottom(s));
    rewind.add(dyn, &game.perks.rewind, look.draw_t);
    if (shown) {
        add_afterimages(dyn, game, look.draw_t, feet_key);
        const body = carry.body(game, me) orelse game.player.drawn(me);
        dyn.add_keyed(body, feet_key);
        vampire_eyes.add(dyn, game, body, feet_key);
        if (sword_sprite(&game.player, me)) |sw| {
            const side = game.player.dir == .left or game.player.dir == .right;
            const behind = game.player.dir == .up or (side and game.player.swing_phase() == 0);
            const shift = if (behind) bias.sword_behind else bias.sword_front;
            dyn.add_keyed(sw, feet_key + shift);
        }
        if (held_lantern(game, me)) |s| dyn.add(s);
        if (game.carry) |i| carry.add_object(dyn, game, me, feet_key, i);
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

test {
    _ = rewind;
}
