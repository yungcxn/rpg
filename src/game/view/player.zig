//! the player as sprites: body, vampire eyes, sword overlay, held lantern, carried thing, wading

const std = @import("std");
const tile_px = engine.frame.tile_px;
const overworld = @import("../world/overworld.zig");
const Game = @import("../Game.zig");
const View = @import("../View.zig");
const Player = @import("../Player.zig");
const flora = @import("../world/flora.zig");
const Sorted = @import("Sorted.zig");
const Lantern = @import("../Game/forms/Lantern.zig");
const carry = @import("player/carry.zig");
const rewind = @import("fight/rewind.zig");
const vampire = @import("player/vampire.zig");
const wellchain = @import("fight/wellchain.zig");
const Dir = engine.Strip.Dir;

// the body's 48 px frame in the overlay: its corner from the body cell
const frame_offset = [2]f32{ -tile_px, -tile_px / 2 };
const room = art_player.sword.room;
const cell_feet = room.feet;
const pack = @import("../art/base/blade_pack.zig");
const art_cyborg = @import("../art/forms/cyborg.zig");
const art_ink = @import("../art/base/ink.zig");
const art_player = @import("../art/player.zig");
const art_props = @import("../art/props.zig");
const engine = @import("engine");
comptime {
    if (pack.FeetX != @FieldType(engine.frame.Size, "feet_x")) @compileError("pack feet x: Size's");
    if (pack.FeetUp != @FieldType(engine.frame.Size, "feet_up")) @compileError(
        "pack feet up: Size's",
    );
}

fn sword_sprite(
    p: *const Player,
    look: art_player.sword.BladeLook,
    me: engine.frame.Sprite,
) ?engine.frame.Sprite {
    // turning through the facings, the left one's trail comes from below: its frame is the other
    const swung = p.swing_phase();
    const turning = p.mode == .attack and p.pose().round and (swung == 1 or swung == 2);
    const phase = if (!turning) swung else if (p.shown_dir() == .left) @as(u32, 2) else 1;
    return blade_at(p, p.blade_block(), p.smeared(), look, me, phase, .{ 0, 0 });
}

// Shears' off hand blade: the far hand's but facing down
fn off_sprite(
    p: *const Player,
    look: art_player.sword.BladeLook,
    me: engine.frame.Sprite,
) ?engine.frame.Sprite {
    const block = p.off_blade() orelse return null;
    return blade_at(p, block, null, look, me, p.swing_phase(), .{ 0, 0 });
}

// the blade's frame of `phase`, moved by `shift` px (a chain head the game holds elsewhere)
fn blade_at(
    p: *const Player,
    block: art_player.sword.Source,
    own_smear: ?art_player.sword.Source,
    look: art_player.sword.BladeLook,
    me: engine.frame.Sprite,
    phase: u32,
    shift: [2]f32,
) ?engine.frame.Sprite {
    // a scroll is read aloud, no blade comes out (the body strips hold the roll)
    if (p.mode != .attack or p.fighter() == .strikes or p.shape().arms or p.casts()) return null;
    const shown = art_player.sword.frame(
        block,
        own_smear,
        look,
        p.shown_dir(),
        phase,
    ) orelse return null;
    var c: engine.frame.Cell = @bitCast(shown.cell);
    c.flip = p.shown_dir() == .left;

    const corner = cell_corner(p, me);
    const box_w = @as(u32, shown.w) * tile_px;
    const box_x = if (c.flip) room.cell_px[0] - shown.at[0] - box_w else shown.at[0];
    const x = corner[0] + @as(f32, @floatFromInt(box_x)) + @round(shift[0]);
    const y = corner[1] + @as(f32, @floatFromInt(shown.at[1])) + @round(shift[1]);
    const s = engine.cell.sprite(x, y, @bitCast(c), shown.w, shown.h);
    const feet = box_feet(shown);
    const feet_x: pack.FeetX = @intCast(if (c.flip) -feet[0] else feet[0]);
    return engine.cell.feet_x(engine.cell.feet_up(s, @intCast(feet[1])), feet_x);
}

// the blade cell's top left corner, the left facing mirrored about the body's frame
fn cell_corner(p: *const Player, me: engine.frame.Sprite) [2]f32 {
    const room_before: f32 = if (p.shown_dir() == .left) room.right else room.left;
    const x = me.x + p.overhang() + frame_offset[0] - room_before;
    return .{ x, me.y + frame_offset[1] - room.up };
}

// the body's feet from a right facing box: px right of its middle, px above its bottom
fn box_feet(shown: art_player.sword.Shown) [2]i32 {
    const at = [2]i32{ @intCast(shown.at[0]), @intCast(shown.at[1]) };
    const middle = at[0] + @as(i32, shown.w) * (tile_px / 2);
    const bottom = at[1] + @as(i32, shown.h) * tile_px;
    return .{ cell_feet[0] - middle, bottom - cell_feet[1] };
}

// the player's attack ticks on to phase f, false when its move never shows it
fn at_phase(p: *Player, f: usize) bool {
    p.mode_ticks = 0;
    while (p.mode_ticks < 1000) : (p.mode_ticks += 1) if (p.swing_phase() == f) return true;
    return false;
}

test "the sword overlay stands on the player's feet (its shadow and light count from there)" {
    var g = Game.init(&overworld.baked);
    g.player.mode = .attack;
    for ([_]Dir{ .right, .left, .down, .up }) |d| for (0..art_player.sword.frames) |f| {
        g.player.dir = d;
        if (!at_phase(&g.player, f)) continue;
        const me = g.player.sprite_at(0);
        const sw = sword_sprite(&g.player, 0, me) orelse continue;
        const size: engine.frame.Size = @bitCast(sw.size);
        try std.testing.expect(!size.flat);
        const feet_up: f32 = @floatFromInt(size.feet_up);
        try std.testing.expectEqual(overworld.bottom(me), overworld.bottom(sw) - feet_up);
        if (d == .down or d == .up) continue;
        const middle = sw.x + @as(f32, @floatFromInt(size.w)) * tile_px / 2;
        const feet_x: f32 = @floatFromInt(size.feet_x);
        try std.testing.expectEqual(me.x + tile_px / 2, middle + feet_x);
    };
}

test "every packed blade frame's feet fit the sprite's feet fields, either facing" {
    const facings = [_]Dir{ .right, .down, .up };
    for (0..pack.names.len) |source| for (0..pack.looks) |l| for (facings) |d| {
        for (0..art_player.sword.frames) |f| {
            const look: art_player.sword.BladeLook = @intCast(l);
            const shown = art_player.sword.frame(
                @intCast(source),
                null,
                look,
                d,
                @intCast(f),
            ) orelse
                continue;
            const feet = box_feet(shown);
            const x_most = std.math.maxInt(pack.FeetX);
            try std.testing.expect(feet[0] >= -x_most and feet[0] <= x_most);
            try std.testing.expect(feet[1] >= std.math.minInt(pack.FeetUp));
            try std.testing.expect(feet[1] <= std.math.maxInt(pack.FeetUp));
        }
    };
}

// the lowest inked px of a frame's box, from the box's top (the sheet's ink per tile)
fn ink_bottom(shown: art_player.sword.Shown) ?u32 {
    const c: engine.frame.Cell = @bitCast(shown.cell);
    var row: u32 = shown.h;
    while (row > 0) {
        row -= 1;
        var lowest: ?u32 = null;
        for (0..shown.w) |col| {
            const t = art_ink.tile(c.tx + col, c.ty + row);
            if (t.y1 > t.y0) lowest = @max(lowest orelse 0, t.y1);
        }
        if (lowest) |y| return row * tile_px + y;
    }
    return null;
}

test "facing up no blade reaches below the feet: behind the body it reads as through it" {
    for (0..pack.names.len) |source| for (0..pack.looks) |l| for (0..art_player.sword.frames) |f| {
        const look: art_player.sword.BladeLook = @intCast(l);
        const shown = art_player.sword.frame(@intCast(source), null, look, .up, @intCast(f)) orelse
            continue;
        const bottom = ink_bottom(shown) orelse continue;
        const under = @as(i32, @intCast(shown.at[1] + bottom)) - cell_feet[1];
        if (under > 0) std.debug.print("{s} look {d} frame {d}: {d} px under\n", .{
            pack.names[source], l, f, under,
        });
        try std.testing.expect(under <= 0);
    };
}

test "every blade frame's box lies in the blade cell at its place, the left facing mirrored" {
    var g = Game.init(&overworld.baked);
    g.player.mode = .attack;
    for ([_]Dir{ .right, .left, .down, .up }) |d| for (0..art_player.sword.frames) |f| {
        g.player.dir = d;
        if (!at_phase(&g.player, f)) continue;
        const me = g.player.sprite_at(0);
        const corner = cell_corner(&g.player, me);
        const frame_left = me.x + g.player.overhang() + frame_offset[0];
        const before: f32 = if (d == .left) room.right else room.left;
        try std.testing.expectEqual(frame_left - before, corner[0]);
        try std.testing.expectEqual(me.y + frame_offset[1] - room.up, corner[1]);
        const sw = sword_sprite(&g.player, 0, me) orelse continue;
        const size: engine.frame.Size = @bitCast(sw.size);
        const cell_px: [2]f32 = .{ @floatFromInt(room.cell_px[0]), @floatFromInt(room.cell_px[1]) };
        try std.testing.expect(sw.x >= corner[0] and sw.y >= corner[1]);
        const box = [2]f32{ @floatFromInt(size.w * tile_px), @floatFromInt(size.h * tile_px) };
        try std.testing.expect(sw.x + box[0] <= corner[0] + cell_px[0]);
        try std.testing.expect(sw.y + box[1] <= corner[1] + cell_px[1]);
    };
}

const blink_ticks = 4;
const Stance = struct { me: engine.frame.Sprite, feet_key: f32 };

fn stance(game: *const Game, look: View) Stance {
    const on_ground = game.player.sprite_at(look.draw_t);
    var me = on_ground;
    me.y -= game.player.hop_lift();
    return .{ .me = me, .feet_key = overworld.bottom(on_ground) };
}

const behind_player = 0.01;

// the dash's afterimages as picked: tinted silhouettes of the lean where the body was, drawn
// between ticks like the body; the dither that thins the older ones is baked in their cells
fn add_afterimages(sorted: *Sorted, game: *const Game, draw_t: f32, feet_key: f32) void {
    const player = &game.player;
    if (player.form != .cyborg) return;
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    const w = art_cyborg.afterimage_w;
    const centered = @as(f32, @floatFromInt(w - 1)) * tile_px / 2;
    for (player.afterimages(&found, draw_t), 0..) |was, i| {
        const cell = art_cyborg.afterimage(player.dir, i);
        const ghost = engine.cell.sprite(was[0] - centered, was[1] - tile_px, cell, w, w);
        const age: f32 = @floatFromInt(i + 1);
        const key = feet_key + was[1] - player.pos[1] - behind_player * age;
        sorted.add_keyed(ghost, key);
    }
}

pub fn add(sorted: *Sorted, game: *const Game, look: View) flora.Wade {
    const bias = Sorted.key_bias;
    const here = stance(game, look);
    const me = here.me;
    const feet_key = here.feet_key;
    // the hurt blink stops with the world: the body rides the rewind seen
    const blinked = game.vitals.hurt_cool > 0 and game.vitals.hurt_cool / blink_ticks % 2 == 1;
    const shown = !blinked or game.worn.rewind.holding();
    const wade = game.wade();

    if (wade.kind != .none) {
        sorted.add_keyed(flora.parted(wade), feet_key + bias.wade_back);
        const body: engine.frame.Size = @bitCast(me.size);
        const player = &game.player;
        const stepping = player.mode == .walk or player.mode == .run;
        const half_steps = player.frame() * 2 / player.strip().frames % 2;
        const rustle: u1 = if (stepping) @intCast(half_steps) else 0;
        if (shown) for (0..body.w) |i| {
            const x = me.x + @as(f32, @floatFromInt(i * tile_px));
            const front = flora.front(wade, x, feet_key, rustle);
            sorted.add_keyed(front, feet_key + bias.wade_front);
        };
    }

    if (game.worn.soul.shown()) |s| sorted.add_keyed(s, overworld.bottom(s));
    rewind.add(sorted, &game.worn.rewind, look.draw_t);
    if (shown) {
        add_afterimages(sorted, game, look.draw_t, feet_key);
        const body = carry.body(game, me) orelse game.player.drawn(me);
        sorted.add_keyed(body, feet_key);
        vampire.add(sorted, game, body, feet_key);
        const dir = game.player.shown_dir();
        const side = dir == .left or dir == .right;
        const wound = game.player.swing_phase() == 0;
        const behind = dir == .up or (wound and switch (game.player.pose().wound) {
            .side => side,
            .before => false,
            .behind => true,
        });
        const blade_key = feet_key + if (behind) bias.sword_behind else bias.sword_front;
        if (game.player.fighter() == .wellchain and game.player.mode == .attack) {
            add_chain(sorted, game, me, blade_key);
        } else if (Game.Boulderhead.rolling(game)) {
            // shortcut: the mast is not drawn while its millstone rolls on the rope (the look is
            // mast and stone in one), a mast alone look when Boulderhead gets one
        } else if (sword_sprite(&game.player, game.blade_look(), me)) |sw| {
            sorted.add_keyed(sw, blade_key);
        }
        if (off_sprite(&game.player, game.blade_look(), me)) |sw| {
            const far = game.player.dir != .down;
            sorted.add_keyed(sw, feet_key + if (far) bias.sword_behind else bias.sword_front);
        }
        if (Lantern.held(game, me)) |s| sorted.add(s);
        if (game.carry.held) |i| carry.add_object(sorted, game, me, feet_key, i);
    }

    return wade;
}

// Well Chain (view/fight/wellchain.zig): the links from the hand along the frame's angle to the
// head, or to the head the game holds (the cast's line, the catch, the leap's hold, the slam's
// ring), the contact frame's head moved there; slack hangs most at the ends of a swing
const head_hook_px = 5;
const contact_phase = 2;
const pull_frame = 4;
const slack = [_]f32{ 3, 1, 0, 2, 5 };
const slam_rest_slack = 3;

fn add_chain(sorted: *Sorted, game: *const Game, me: engine.frame.Sprite, key: f32) void {
    const p = &game.player;
    const look = game.blade_look();
    const phase = p.swing_phase();
    const grip_frame = if (p.move == .reel) pull_frame else phase;
    const held = grip_at(p, me, grip_frame) orelse return;
    var head = held.head;
    var sag = slack[@min(phase, slack.len - 1)];
    var shift = [2]f32{ 0, 0 };
    var head_phase = phase;
    if (Game.Wellchain.head(game)) |tip| {
        const away = p.dir.ahead();
        head = .{ tip[0] - away[0] * head_hook_px, tip[1] - away[1] * head_hook_px };
        head_phase = contact_phase;
        const resting = p.move == .charged and phase > contact_phase;
        sag = if (resting) slam_rest_slack else 0;
        const drawn = (grip_at(p, me, contact_phase) orelse return).head;
        shift = .{ head[0] - drawn[0], head[1] - drawn[1] };
    }
    wellchain.add(sorted, .{ .hand = held.hand, .head = head, .sag = sag }, look, key);
    const sw = blade_at(p, p.blade_block(), p.smeared(), look, me, head_phase, shift);
    if (sw) |s| sorted.add_keyed(s, key);
}

// a chain frame's hand in the world and where its head starts, the left facing mirrored
fn grip_at(
    p: *const Player,
    me: engine.frame.Sprite,
    frame: u32,
) ?struct { hand: [2]f32, head: [2]f32 } {
    const facing: usize = switch (p.dir) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
    const grip = pack.grip(p.blade_block(), facing, frame) orelse return null;
    const flip = p.dir == .left;
    const corner = cell_corner(p, me);
    const cell_x = @as(f32, @floatFromInt(@as(i32, room.left) + grip.x)) + 0.5;
    const cell_w: f32 = @floatFromInt(room.cell_px[0]);
    const hand = [2]f32{
        corner[0] + if (flip) cell_w - cell_x else cell_x,
        corner[1] + @as(f32, @floatFromInt(@as(i32, room.up) + grip.y)) + 0.5,
    };
    const deg: f32 = @floatFromInt(if (flip) 180 - @as(i32, grip.ang) else grip.ang);
    const rad = deg * std.math.pi / 180;
    const len = room.wellchain_len;
    return .{ .hand = hand, .head = .{ hand[0] + @cos(rad) * len, hand[1] + @sin(rad) * len } };
}

pub fn add_ripple(sorted: *Sorted, game: *const Game, look: View) void {
    const bias = Sorted.key_bias;
    const me = stance(game, look).me;
    const feet_box = game.player.feet();
    const max_tile = [2]f32{ overworld.w - 1, overworld.h - 1 };
    const feet_tile = [2]usize{
        @intFromFloat(std.math.clamp((feet_box[0] + feet_box[2] / 2) / tile_px, 0, max_tile[0])),
        @intFromFloat(std.math.clamp((feet_box[1] + feet_box[3] / 2) / tile_px, 0, max_tile[1])),
    };
    const wading = game.overworld.shallow[feet_tile[1] * overworld.w + feet_tile[0]];

    if (wading and game.player.ledge_hop == null) {
        const ripple = engine.cell.sprite(me.x, me.y + tile_px, art_props.objects.ripple, 1, 1);
        sorted.add_keyed(ripple, stance(game, look).feet_key + bias.ripple);
    }
}

test {
    _ = rewind;
}

test "a scroll is read aloud: no blade overlay through any phase of a cast" {
    var g = Game.init(&overworld.baked);
    g.player.mode = .attack;
    for ([_]@import("../fight/combat.zig").Weapon{ .fire, .thunder }) |w| {
        g.player.weapon = w;
        g.player.move = .light1;
        for (0..g.player.spec().total()) |k| {
            g.player.mode_ticks = @intCast(k);
            try std.testing.expectEqual(null, sword_sprite(&g.player, 0, g.player.sprite_at(0)));
        }
    }
}

test "Reach's rake: its blade turns with the body, the left one's trail its own frame" {
    var g = Game.init(&overworld.baked);
    g.player.weapon = .reach;
    g.player.mode = .attack;
    g.player.move = .charged;
    g.player.dir = .right;
    const s = g.player.spec();
    const rake = g.player.blade_block();
    var turned: usize = 0;
    for (s.windup..s.windup + s.active) |k| {
        g.player.mode_ticks = @intCast(k);
        const dir = g.player.shown_dir();
        const frame: u32 = if (dir == .left) 2 else 1;
        const want: engine.frame.Cell = @bitCast(
            art_player.sword.frame(rake, null, 0, dir, frame).?.cell,
        );
        const sw = sword_sprite(&g.player, 0, g.player.sprite_at(0)).?;
        const got: engine.frame.Cell = @bitCast(sw.cell);
        try std.testing.expectEqual([2]u32{ want.tx, want.ty }, [2]u32{ got.tx, got.ty });
        try std.testing.expectEqual(dir == .left, got.flip);
        if (dir == .left) turned += 1;
    }
    try std.testing.expect(turned > 0);
}
