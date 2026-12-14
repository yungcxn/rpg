//! the player as sprites: body, vampire eyes, sword overlay, held lantern, carried thing, wading

const std = @import("std");
const overworld = @import("../world/overworld.zig");
const Game = @import("../Game.zig");
const View = @import("../View.zig");
const Player = @import("../Player.zig");
const flora = @import("../world/flora.zig");
const Sorted = @import("Sorted.zig");
const lantern = @import("../systems/world/lantern.zig");
const carry = @import("player/carry.zig");
const rewind = @import("fight/rewind.zig");
const vampire = @import("player/vampire.zig");
const particles = @import("../fx/particles.zig");
const combat = @import("../fight/combat.zig");
const wellchain = @import("fight/wellchain.zig");

// the body's 48 px frame in the overlay: its corner from the body cell
const frame_offset = [2]f32{ -engine.layout.tile_px, -engine.layout.tile_px / 2 };
const cell_feet = blade_room.feet;
const art_blade_pack = @import("../art/base/blade_pack.zig");
const art_cyborg = @import("../art/forms/cyborg.zig");
const art_ink = @import("../art/base/ink.zig");
const art_player = @import("../art/player.zig");
const art_sheet = @import("../art/base/sheet.zig");
const blade_room = @import("blade_room");
const art_props = @import("../art/props.zig");
const engine = @import("engine");
const Boulderhead = @import("../systems/weapons/Boulderhead.zig");
const Glowy = @import("../systems/weapons/Glowy.zig");
const Wellchain = @import("../systems/weapons/Wellchain.zig");
const grid = @import("../world/overworld/grid.zig");
const player_look = @import("../player/look.zig");
comptime {
    if (art_blade_pack.FeetX != @FieldType(engine.layout.Size, "feet_x")) @compileError(
        "pack feet x: Size's",
    );
    if (art_blade_pack.FeetUp != @FieldType(engine.layout.Size, "feet_up")) @compileError(
        "pack feet up: Size's",
    );
}

fn sword_sprite(
    p: *const Player,
    look: art_player.sword.BladeLook,
    me: engine.layout.Sprite,
) ?engine.layout.Sprite {
    // turning through the facings, the left one's trail comes from below: its frame is the other
    const swung = p.swing_phase();
    const rounds = player_look.pose(p).rounds;
    const turning = p.mode == .attack and rounds > 0 and (swung == 1 or swung == 2);
    const phase: u32 = phase: {
        if (!turning) break :phase swung;
        if (player_look.shown_dir(p) == .left) break :phase 2;
        break :phase 1;
    };
    return blade_at(
        p,
        player_look.blade_block(p),
        player_look.smeared(p),
        look,
        me,
        phase,
        .{ 0, 0 },
    );
}

// Shears' off hand blade: the far hand's but facing down
fn off_sprite(
    p: *const Player,
    look: art_player.sword.BladeLook,
    me: engine.layout.Sprite,
) ?engine.layout.Sprite {
    const block = player_look.off_blade(p) orelse return null;
    return blade_at(p, block, null, look, me, p.swing_phase(), .{ 0, 0 });
}

// the blade's frame of `phase`, moved by `shift` px (a chain head the game holds elsewhere)
fn blade_at(
    p: *const Player,
    block: art_player.sword.Source,
    own_smear: ?art_player.sword.Source,
    look: art_player.sword.BladeLook,
    me: engine.layout.Sprite,
    phase: u32,
    shift: [2]f32,
) ?engine.layout.Sprite {
    // a scroll is read aloud, no blade comes out (the body strips hold the roll)
    if (p.mode != .attack or p.fighter() == .strikes or p.shape().arms or p.casts()) return null;
    const shown = art_player.sword.frame(
        block,
        own_smear,
        look,
        player_look.shown_dir(p),
        phase,
    ) orelse return null;
    var c: engine.layout.Cell = @bitCast(shown.cell);
    c.flip = player_look.shown_dir(p) == .left;

    const corner = cell_corner(p, me);
    const box_w = @as(u32, shown.w) * engine.layout.tile_px;
    const cell_w = blade_room.cell_px[0];
    const box_x = if (c.flip) cell_w - shown.at[0] - box_w else shown.at[0];
    const x = corner[0] + @as(f32, @floatFromInt(box_x)) + @round(shift[0]);
    const y = corner[1] + @as(f32, @floatFromInt(shown.at[1])) + @round(shift[1]);
    const s = engine.cell.sprite(x, y, @bitCast(c), shown.w, shown.h);
    const feet = box_feet(shown);
    const feet_x: art_blade_pack.FeetX = @intCast(if (c.flip) -feet[0] else feet[0]);
    return engine.cell.feet_x(engine.cell.feet_up(s, @intCast(feet[1])), feet_x);
}

// a blade's charge come full: a star twinkles on its tip, a step every `glint_step_ticks`
const glint_steps = [_]particles.Shape{ .dot, .plus, .star, .star, .plus, .dot };
const glint_step_ticks = 2;

fn charge_glint(
    p: *const Player,
    look: art_player.sword.BladeLook,
    me: engine.layout.Sprite,
) ?engine.layout.Sprite {
    const since = p.charge_full_for() orelse return null;
    const step = since / glint_step_ticks;
    if (step >= glint_steps.len) return null;
    const dir = player_look.shown_dir(p);
    const shown = art_player.sword.frame(
        player_look.blade_block(p),
        null,
        look,
        dir,
        p.swing_phase(),
    ) orelse return null;
    const cell_w = blade_room.cell_px[0];
    const tip_x = if (dir == .left) cell_w - 1 - shown.tip[0] else shown.tip[0];
    const corner = cell_corner(p, me);
    const cell = particles.shape_cell(glint_steps[step], .snow, true);
    return engine.cell.sprite(
        corner[0] + @as(f32, @floatFromInt(tip_x)) - particles.origin[0],
        corner[1] + @as(f32, @floatFromInt(shown.tip[1])) - particles.origin[1],
        cell,
        1,
        1,
    );
}

// the blade cell's top left corner, the left facing mirrored about the body's frame
fn cell_corner(p: *const Player, me: engine.layout.Sprite) [2]f32 {
    const room = blade_room.room;
    const before = if (player_look.shown_dir(p) == .left) room.right else room.left;
    const x = me.x + player_look.overhang(p) + frame_offset[0] - @as(f32, @floatFromInt(before));
    return .{ x, me.y + frame_offset[1] - @as(f32, @floatFromInt(room.up)) };
}

// the body's feet from a right facing box: px right of its middle, px above its bottom
fn box_feet(shown: art_player.sword.Shown) [2]i32 {
    const at = [2]i32{ @intCast(shown.at[0]), @intCast(shown.at[1]) };
    const middle = at[0] + @as(i32, shown.w) * (engine.layout.tile_px / 2);
    const bottom = at[1] + @as(i32, shown.h) * engine.layout.tile_px;
    return .{ cell_feet[0] - middle, bottom - cell_feet[1] };
}

// the player's attack ticks on to phase f, false when its move never shows it
fn at_phase(p: *Player, f: usize) bool {
    p.mode_ticks = 0;
    while (p.mode_ticks < 1000) : (p.mode_ticks += 1) if (p.swing_phase() == f) return true;
    return false;
}

test "the sword overlay stands on the player's feet (its shadow and light count from there)" {
    var g = Game.init();
    g.player.mode = .attack;
    for ([_]engine.Strip.Dir{
        .right,
        .left,
        .down,
        .up,
    }) |d| for (0..art_player.sword.frames) |f| {
        g.player.dir = d;
        if (!at_phase(&g.player, f)) continue;
        const me = player_look.sprite_at(&g.player, 0);
        const sw = sword_sprite(&g.player, 0, me) orelse continue;
        const size: engine.layout.Size = @bitCast(sw.size);
        try std.testing.expect(!size.flat);
        const feet_up: f32 = @floatFromInt(size.feet_up);
        try std.testing.expectEqual(engine.cull.bottom(me), engine.cull.bottom(sw) - feet_up);
        if (d == .down or d == .up) continue;
        const middle = sw.x + @as(f32, @floatFromInt(size.w)) * engine.layout.tile_px / 2;
        const feet_x: f32 = @floatFromInt(size.feet_x);
        try std.testing.expectEqual(me.x + engine.layout.tile_px / 2, middle + feet_x);
    };
}

test "every packed blade frame's feet fit the sprite's feet fields, either facing" {
    const facings = [_]engine.Strip.Dir{ .right, .down, .up };
    for (0..art_blade_pack.names.len) |source| for (0..blade_room.looks) |l| for (facings) |d| {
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
            const x_most = std.math.maxInt(art_blade_pack.FeetX);
            try std.testing.expect(feet[0] >= -x_most and feet[0] <= x_most);
            try std.testing.expect(feet[1] >= std.math.minInt(art_blade_pack.FeetUp));
            try std.testing.expect(feet[1] <= std.math.maxInt(art_blade_pack.FeetUp));
        }
    };
}

test "a charge come full glints on its blade's tip in every facing, then stops" {
    var g = Game.init();
    const p = &g.player;
    p.mode = .attack;
    p.move = .charge;
    p.charge_from = .light1;
    for ([_]combat.Weapon{ .hedgecutter, .bridgebreaker, .glowy, .moon, .wellchain }) |w| {
        p.weapon = w;
        for ([_]engine.Strip.Dir{ .right, .left, .down, .up }) |d| {
            p.dir = d;
            p.mode_ticks = combat.charge_full - 1;
            const me = player_look.sprite_at(p, 0);
            try std.testing.expectEqual(@as(?engine.layout.Sprite, null), charge_glint(p, 0, me));
            p.mode_ticks = combat.charge_full + 2 * glint_step_ticks;
            const glint = charge_glint(p, 0, me).?;
            const blade = sword_sprite(p, 0, me).?;
            const c: engine.layout.Cell = @bitCast(blade.cell);
            const size: engine.layout.Size = @bitCast(blade.size);
            const box_w = @as(usize, size.w) * engine.layout.tile_px;
            const in_x: usize = @intFromFloat(glint.x + particles.origin[0] - blade.x);
            const in_y: usize = @intFromFloat(glint.y + particles.origin[1] - blade.y);
            const sheet_x = @as(usize, c.tx) * engine.layout.tile_px +
                if (c.flip) box_w - 1 - in_x else in_x;
            const sheet_y = @as(usize, c.ty) * engine.layout.tile_px + in_y;
            try std.testing.expect(art_sheet.pixel(sheet_x, sheet_y) != 0);
            p.mode_ticks = combat.charge_full + glint_steps.len * glint_step_ticks;
            try std.testing.expectEqual(@as(?engine.layout.Sprite, null), charge_glint(p, 0, me));
        }
    }
}

// the lowest inked px of a frame's box, from the box's top (the sheet's ink per tile)
fn ink_bottom(shown: art_player.sword.Shown) ?u32 {
    const c: engine.layout.Cell = @bitCast(shown.cell);
    var row: u32 = shown.h;
    while (row > 0) {
        row -= 1;
        var lowest: ?u32 = null;
        for (0..shown.w) |col| {
            const t = art_ink.tile(c.tx + col, c.ty + row);
            if (t.y1 > t.y0) lowest = @max(lowest orelse 0, t.y1);
        }
        if (lowest) |y| return row * engine.layout.tile_px + y;
    }
    return null;
}

test "facing up no blade reaches below the feet: behind the body it reads as through it" {
    const sources = art_blade_pack.names.len;
    const frames = art_player.sword.frames;
    for (0..sources) |source| for (0..blade_room.looks) |l| for (0..frames) |f| {
        const look: art_player.sword.BladeLook = @intCast(l);
        const shown = art_player.sword.frame(@intCast(source), null, look, .up, @intCast(f)) orelse
            continue;
        const bottom = ink_bottom(shown) orelse continue;
        const under = @as(i32, @intCast(shown.at[1] + bottom)) - cell_feet[1];
        if (under > 0) std.debug.print("{s} look {d} frame {d}: {d} px under\n", .{
            art_blade_pack.names[source], l, f, under,
        });
        try std.testing.expect(under <= 0);
    };
}

test "every blade frame's box lies in the blade cell at its place, the left facing mirrored" {
    var g = Game.init();
    g.player.mode = .attack;
    for ([_]engine.Strip.Dir{
        .right,
        .left,
        .down,
        .up,
    }) |d| for (0..art_player.sword.frames) |f| {
        g.player.dir = d;
        if (!at_phase(&g.player, f)) continue;
        const me = player_look.sprite_at(&g.player, 0);
        const corner = cell_corner(&g.player, me);
        const frame_left = me.x + player_look.overhang(&g.player) + frame_offset[0];
        const room = blade_room.room;
        const before: f32 = @floatFromInt(if (d == .left) room.right else room.left);
        const up: f32 = @floatFromInt(room.up);
        try std.testing.expectEqual(frame_left - before, corner[0]);
        try std.testing.expectEqual(me.y + frame_offset[1] - up, corner[1]);
        const sw = sword_sprite(&g.player, 0, me) orelse continue;
        const size: engine.layout.Size = @bitCast(sw.size);
        const cell_px: [2]f32 = .{
            @floatFromInt(blade_room.cell_px[0]),
            @floatFromInt(blade_room.cell_px[1]),
        };
        try std.testing.expect(sw.x >= corner[0] and sw.y >= corner[1]);
        const box = [2]f32{
            @floatFromInt(size.w * engine.layout.tile_px),
            @floatFromInt(size.h * engine.layout.tile_px),
        };
        try std.testing.expect(sw.x + box[0] <= corner[0] + cell_px[0]);
        try std.testing.expect(sw.y + box[1] <= corner[1] + cell_px[1]);
    };
}

const blink_ticks = 4;
const Stance = struct { me: engine.layout.Sprite, feet_key: f32 };

fn stance(game: *const Game, look: View) Stance {
    const on_ground = player_look.sprite_at(&game.player, look.draw_t);
    var me = on_ground;
    me.y -= game.player.hop_lift();
    return .{ .me = me, .feet_key = engine.cull.bottom(on_ground) };
}

const behind_player = 0.01;

// the dash's afterimages as picked: tinted silhouettes of the lean where the body was, drawn
// between ticks like the body; the dither that thins the older ones is baked in their cells
fn add_afterimages(sorted: *Sorted, game: *const Game, draw_t: f32, feet_key: f32) void {
    const player = &game.player;
    if (player.form != .cyborg) return;
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    const w = art_cyborg.afterimage_w;
    const centered = @as(f32, @floatFromInt(w - 1)) * engine.layout.tile_px / 2;
    for (player.afterimages(&found, draw_t), 0..) |was, i| {
        const cell = art_cyborg.afterimage(player.dir, i);
        const ghost = engine.cell.sprite(
            was[0] - centered,
            was[1] - engine.layout.tile_px,
            cell,
            w,
            w,
        );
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
        const body: engine.layout.Size = @bitCast(me.size);
        const player = &game.player;
        const stepping = player.mode == .walk or player.mode == .run;
        const half_steps = player_look.frame(player) * 2 / player_look.strip(player).frames % 2;
        const rustle: u1 = if (stepping) @intCast(half_steps) else 0;
        if (shown) for (0..body.w) |i| {
            const x = me.x + @as(f32, @floatFromInt(i * engine.layout.tile_px));
            const front = flora.front(wade, x, feet_key, rustle);
            sorted.add_keyed(front, feet_key + bias.wade_front);
        };
    }

    if (game.worn.soul.shown()) |s| sorted.add_keyed(s, engine.cull.bottom(s));
    rewind.add(sorted, &game.worn.rewind, look.draw_t);
    if (shown) {
        add_afterimages(sorted, game, look.draw_t, feet_key);
        const body = carry.body(game, me) orelse player_look.drawn(&game.player, me);
        sorted.add_keyed(body, feet_key);
        vampire.add(sorted, game, body, feet_key);
        const dir = player_look.shown_dir(&game.player);
        const side = dir == .left or dir == .right;
        const wound = game.player.swing_phase() == 0;
        const behind = dir == .up or (wound and switch (player_look.pose(&game.player).wound) {
            .side => side,
            .before => false,
            .behind => true,
        });
        const blade_key = feet_key + if (behind) bias.sword_behind else bias.sword_front;
        if (game.player.fighter() == .wellchain and game.player.mode == .attack) {
            add_chain(sorted, game, me, blade_key);
        } else if (Glowy.thrown(game) != null and
            player_look.pose(&game.player).arc != .glowy_throw)
        {
            // the blade flies (view/fight/effects.zig add_thrown): the hand is bare; the throw's
            // own frames past the coil hold only the hand's whip
        } else if (Boulderhead.rolling(game)) {
            // shortcut: the mast is not drawn while its millstone rolls on the rope (the look is
            // mast and stone in one), a mast alone look when Boulderhead gets one
        } else if (sword_sprite(&game.player, game.blade_look(), me)) |sw| {
            sorted.add_keyed(sw, blade_key);
            const glint = charge_glint(&game.player, game.blade_look(), me);
            if (glint) |g| sorted.add_keyed(g, blade_key);
        }
        if (off_sprite(&game.player, game.blade_look(), me)) |sw| {
            const far = game.player.dir != .down;
            sorted.add_keyed(sw, feet_key + if (far) bias.sword_behind else bias.sword_front);
        }
        if (lantern.held(game, me)) |s| sorted.add(s);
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

fn add_chain(sorted: *Sorted, game: *const Game, me: engine.layout.Sprite, key: f32) void {
    const p = &game.player;
    const look = game.blade_look();
    const phase = p.swing_phase();
    const grip_frame = if (p.move == .reel) pull_frame else phase;
    const held = grip_at(p, me, grip_frame) orelse return;
    var head = held.head;
    var sag = slack[@min(phase, slack.len - 1)];
    var shift = [2]f32{ 0, 0 };
    var head_phase = phase;
    if (Wellchain.head(game)) |tip| {
        const away = p.dir.ahead();
        head = .{ tip[0] - away[0] * head_hook_px, tip[1] - away[1] * head_hook_px };
        head_phase = contact_phase;
        const resting = p.move == .charged and phase > contact_phase;
        sag = if (resting) slam_rest_slack else 0;
        const drawn = (grip_at(p, me, contact_phase) orelse return).head;
        shift = .{ head[0] - drawn[0], head[1] - drawn[1] };
    }
    wellchain.add(sorted, .{ .hand = held.hand, .head = head, .sag = sag }, look, key);
    const sw = blade_at(
        p,
        player_look.blade_block(p),
        player_look.smeared(p),
        look,
        me,
        head_phase,
        shift,
    );
    if (sw) |s| sorted.add_keyed(s, key);
    if (charge_glint(p, look, me)) |g| sorted.add_keyed(g, key);
}

// a chain frame's hand in the world and where its head starts, the left facing mirrored
fn grip_at(
    p: *const Player,
    me: engine.layout.Sprite,
    frame: u32,
) ?struct { hand: [2]f32, head: [2]f32 } {
    const facing: usize = switch (p.dir) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
    const grip = art_blade_pack.grip(player_look.blade_block(p), facing, frame) orelse return null;
    const flip = p.dir == .left;
    const corner = cell_corner(p, me);
    const cell_x = @as(f32, @floatFromInt(@as(i32, blade_room.room.left) + grip.x)) + 0.5;
    const cell_w: f32 = @floatFromInt(blade_room.cell_px[0]);
    const hand = [2]f32{
        corner[0] + if (flip) cell_w - cell_x else cell_x,
        corner[1] + @as(f32, @floatFromInt(@as(i32, blade_room.room.up) + grip.y)) + 0.5,
    };
    const deg: f32 = @floatFromInt(if (flip) 180 - @as(i32, grip.ang) else grip.ang);
    const rad = deg * std.math.pi / 180;
    const len = blade_room.wellchain_len;
    return .{ .hand = hand, .head = .{ hand[0] + @cos(rad) * len, hand[1] + @sin(rad) * len } };
}

pub fn add_ripple(sorted: *Sorted, game: *const Game, look: View) void {
    const bias = Sorted.key_bias;
    const me = stance(game, look).me;
    const feet_box = game.player.feet();
    const max_tile = [2]f32{ grid.w - 1, grid.h - 1 };
    const feet_tile = [2]usize{
        @intFromFloat(
            std.math.clamp((feet_box[0] + feet_box[2] / 2) / engine.layout.tile_px, 0, max_tile[0]),
        ),
        @intFromFloat(
            std.math.clamp((feet_box[1] + feet_box[3] / 2) / engine.layout.tile_px, 0, max_tile[1]),
        ),
    };
    const wading = overworld.baked.shallow[feet_tile[1] * grid.w + feet_tile[0]];

    if (wading and game.player.ledge_hop == null) {
        const ripple = engine.cell.sprite(
            me.x,
            me.y + engine.layout.tile_px,
            art_props.objects.ripple,
            1,
            1,
        );
        sorted.add_keyed(ripple, stance(game, look).feet_key + bias.ripple);
    }
}

test {
    _ = rewind;
}

test "a scroll is read aloud: no blade overlay through any phase of a cast" {
    var g = Game.init();
    g.player.mode = .attack;
    for ([_]combat.Weapon{ .fire, .thunder }) |w| {
        g.player.weapon = w;
        g.player.move = .light1;
        for (0..g.player.spec().total()) |k| {
            g.player.mode_ticks = @intCast(k);
            try std.testing.expectEqual(
                null,
                sword_sprite(&g.player, 0, player_look.sprite_at(&g.player, 0)),
            );
        }
    }
}

test "Reach's rake: its blade turns with the body, the left one's trail its own frame" {
    var g = Game.init();
    g.player.weapon = .reach;
    g.player.mode = .attack;
    g.player.move = .charged;
    g.player.dir = .right;
    const s = g.player.spec();
    const rake = player_look.blade_block(&g.player);
    var turned: usize = 0;
    for (s.windup..s.windup + s.active) |k| {
        g.player.mode_ticks = @intCast(k);
        const dir = player_look.shown_dir(&g.player);
        const frame: u32 = if (dir == .left) 2 else 1;
        const want: engine.layout.Cell = @bitCast(
            art_player.sword.frame(rake, null, 0, dir, frame).?.cell,
        );
        const sw = sword_sprite(&g.player, 0, player_look.sprite_at(&g.player, 0)).?;
        const got: engine.layout.Cell = @bitCast(sw.cell);
        try std.testing.expectEqual([2]u32{ want.tx, want.ty }, [2]u32{ got.tx, got.ty });
        try std.testing.expectEqual(dir == .left, got.flip);
        if (dir == .left) turned += 1;
    }
    try std.testing.expect(turned > 0);
}
