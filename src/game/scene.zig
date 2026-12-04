// what the renderer sees each frame: camera and the y sorted sprite list.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Game = @import("Game.zig");
const Player = @import("Player.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");
const text = @import("text.zig");
const ui = @import("ui.zig");
const items = @import("items.zig");
const input = @import("input.zig");
const pad = @import("pad.zig");
const combat = @import("combat.zig");
const particles = @import("particles.zig");
const ambience = @import("ambience.zig");
const robots_mod = @import("robots.zig");
const sfx = @import("sfx.zig");
const flora = @import("flora.zig");
const tripod = @import("tripod.zig");
const palette = @import("palette");
const Dir = art.Dir;

const tile_px = art.tile_px;
const hearts = 3;
const hud_margin = 4;
const max_dynamic = 192 + particles.max + robots_mod.max * (poise_bar_w + 2) +
    tripod.max_sprites;
// a carried pot or rock sits this far above the player's sprite top
const carry_dy = 11;
const max_fireflies = 8;
// fireflies: out at night, drifting around their spots, px and radians per second
const firefly_drift = [2]f32{ 14, 8 };
const firefly_light_radius = 14;
const firefly_color = 0x9c8a30;
const lamp_light_radius = 60;
const firefly_height = 12;
const sunflower_head_height = 23;
const lamp_color = 0xffb060;
// house windows (art.Window): a warm light each from dusk to dawn, the glass glowing once
// the light burns at `glass_from` of its full strength (by_night on a 255 channel)
const window_color = 0xc07838;
const glass_from = 0x80;
const blink_ticks = 4;
const robot_eye_radius = 18;
const robot_eye_color = 0xff7040;
const robot_snow_color = 0xd8ecff;
// a winding up robot's lit eye: px right of and below its position (the ground under the
// eye) and its height over that ground
const robot_eye = std.EnumArray(robots_mod.Kind, [3]f32).init(.{
    .grazer = .{ 8, 15, 8 },
    .crab = .{ 16, 25, 15 },
    .collie = .{ 16, 25, 8 },
    .banger = .{ 16, 29, 22 },
    .tripod = .{ 24, 42, 33 },
});
const robot_walk_ticks = 8;
// the crab's idle breath, chase steps, the spin's turn (two in its 16 ticks), the dazed sway
// and its legs kicking on its back (the art's timings, kb/creatures.txt)
const crab_idle_ticks = 30;
const crab_chase_ticks = 6;
const crab_spin_ticks = 2;
const crab_sway_ticks = 15;
const crab_kick_ticks = 8;
// the collie's run (the chase and its circling), the gallop of its drive; a call's blink: the
// called grazer's lamp and the whistling collie's lamp on and off twice in the call
const collie_run_ticks = 4;
const collie_gallop_ticks = 3;
const call_blink_ticks = robots_mod.call_ticks / 4;
// a hit dummy leans away while the wobble is above this, swings back past upright, stands
const dummy_back_from = 11;
const dummy_still_from = 4;
const robot_shiver_ticks = 3;
// a chipped robot's poise: a 1 px bar this wide, this far over the robot's highest art px,
// its fill dimming down the ramp (sand, orange, rust) over the last ticks before the bar is
// whole
const poise_bar_w = 10;
const poise_bar_dy = 2;
const poise_fade_ticks = 16;
// the highest art px over the body (its row's size, the cell's middle) in any frame of a
// robot on its feet (the grazer's lunge leap passes under the bar), from its cell top: the
// bar stays put while the body bobs
const robot_top = std.EnumArray(robots_mod.Kind, f32).init(.{
    .grazer = top_of(.grazer, &(art.robot.walk ++ [_]u32{
        art.robot.alert,   art.robot.windup[0], art.robot.windup[1],
        art.robot.recover, art.robot.stagger,
    }), art.robot.w, 1),
    .crab = top_of(.crab, &crab_on_feet, art.crab.w, 2),
    .collie = top_of(.collie, &collie_on_feet, art.collie.w, 2),
    .banger = top_of(.banger, &banger_on_feet, art.banger.w, 2),
    .tripod = top_of(.tripod, &tripod_on_feet, art.tripod.w, 3),
});
const banger_on_feet = blk: {
    const c = art.banger;
    var out: []const u32 = &.{};
    for ([_]art.Strip{ c.turn_down_right, c.turn_right_up }) |s| for (0..s.frames) |f| {
        out = out ++ [_]u32{art.strip_cell(s, f)};
    };
    for ([_]art.Strips{ c.walk, c.hiss, c.bang, c.shove, c.hurt }) |m| {
        for ([_]Dir{ .down, .up, .right }) |d| for (0..m.get(d).frames) |f| {
            out = out ++ [_]u32{art.strip_cell(m.get(d), f)};
        };
    }
    break :blk out[0..out.len].*;
};
// the tripod's head is its top in every frame it stands in
const tripod_on_feet = blk: {
    const h = art.tripod.head;
    var out: [9]u32 = undefined;
    for ([_]Dir{ .down, .up, .right }, 0..) |d, k| for (0..3) |f| {
        out[k * 3 + f] = art.strip_cell(h.get(d), f);
    };
    break :blk out;
};
// the banger: its lamp snow over the last ticks of the hiss (lit), the bang's flash, the
// pressure's shiver, its turn's frames, its legs kicking toppled, the death's flicker
const banger_snow_ticks = 20;
const banger_snow_color = 0xd8e8ff;
const banger_flash_radius = 36;
const banger_flash_color = 0xfff0c0;
const banger_shiver_ticks = 4;
const banger_kick_ticks = 8;
const banger_flicker_ticks = 4;
const crab_on_feet = blk: {
    const c = art.crab;
    var out: []const u32 = &.{};
    for (0..c.spin.frames) |f| out = out ++ [_]u32{art.strip_cell(c.spin, f)};
    for ([_]art.Strips{ c.walk, c.idle, c.jab, c.clamp, c.hurt }) |m| {
        for ([_]Dir{ .down, .up, .right }) |d| for (0..m.get(d).frames) |f| {
            out = out ++ [_]u32{art.strip_cell(m.get(d), f)};
        };
    }
    break :blk out[0..out.len].*;
};

const collie_on_feet = blk: {
    const c = art.collie;
    var out: []const u32 = &.{};
    for ([_]art.Strips{ c.trot, c.crouch, c.nip, c.drive, c.hurt, c.whistle }) |m| {
        for ([_]Dir{ .down, .up, .right }) |d| for (0..m.get(d).frames) |f| {
            out = out ++ [_]u32{art.strip_cell(m.get(d), f)};
        };
    }
    break :blk out[0..out.len].*;
};

fn top_of(comptime k: robots_mod.Kind, comptime frames: []const u32, w: usize, h: usize) f32 {
    @setEvalBranchQuota(4_000_000);
    const size: usize = @intFromFloat(robots_mod.creatures.get(k).size);
    var top: usize = h * tile_px;
    for (frames) |f| {
        const c: art.Cell = @bitCast(f);
        const left = @as(usize, c.tx) * tile_px + (w * tile_px - size) / 2;
        for (0..h * tile_px) |y| for (0..size) |x| {
            if (art.pixel(left + x, @as(usize, c.ty) * tile_px + y) != 0) top = @min(top, y);
        };
    }
    return @floatFromInt(top);
}
// rain: drop tiles at full rain (two streaks each), splash cells on the ground (px) and the
// share of them splashing at full rain, px per tick a streak falls (sideways a third of
// that, like the streaks lean)
const max_drops = 90;
const storm_pour = 1.6;
const splash_cell = 32;
const splash_share = 0.7;
const fall_px = 5.0;
const splash_ticks = 8;
const rain_margin = 16.0;
// leaves in a windy spell: how many at full wind, px per tick they fly (with the rain) and
// bob, ticks per tumble frame
const max_leaves = 36;
const leaf_px = 2.5;
const leaf_bob = 6.0;
const tumble_ticks = 5;
// the lantern in hand: top left of its cell from the player's top left per facing; down,
// right and left draw it in front (its cell bottom below the player's feet), up behind
const hand = std.enums.EnumArray(Dir, [2]f32).init(.{
    .down = .{ 12, 17 },
    .up = .{ 1, 15 },
    .right = .{ 9, 17 },
    .left = .{ 1, 17 },
});
// the flame inside the held lantern cell
const flame = [2]f32{ 3, 4 };
// the narrowest view (4:3 at 180 px, `engine.Renderer.Config.min_aspect`)
pub const min_view_w = 240;
pub const view_h = 180;
// windows: px from a plate's edge to its content, between rows of text, blink of the arrow
const inset = 9;
const arrow_blink_ticks = 20;
const tab_pad = 5;
const tab_dx = 6;
// a tab's bottom stays on the plate's top band
const tab_rise = art.plate.tab_h - 6;
// the dialogue box at the bottom of the view, its text `dialogue.width` px wide, its rows
// from `talk_text_dy`, below the last one's descenders its shadow, 5 px of plate (the next page
// arrow 1 px under the text) and the edge
const talk_text_dy = inset + 1;
const talk_size: ui.Size = .{ .w = 208, .h = even(talk_text_dy + (dialogue.rows - 1) *
    art.font.line + art.font.cap + art.font.descender + 10) };
const talk_margin = 6;
// a typed letter of a person rises from 1 px below for this many ticks; machines run this
// many glyphs of static ahead of the text, a static glyph changes every `static_ticks`
const drop_ticks = 2;
const static_ahead = 3;
const static_ticks = 2;
// bold glyphs catch a glint (gild) sweeping 1 glyph every 2 ticks, 3 wide, every 180 ticks;
// cursive ones ride a wave 1 px up, 2 glyphs wide, 1 glyph every 4 ticks, every 64 ticks
const glint_step = 2;
const glint_len = 3;
const glint_every = 90;
const wave_step = 4;
const wave_len = 2;
const wave_every = 16;
// the bag: a heading column, 4 x 3 slots `bag_pitch` apart, the item line under them (the
// gild name, then the about); as wide as the longest item line, the slots centered right of
// the headings
pub const bag_pitch = [2]i16{ 22, 22 };
const bag_heads = [_][]const u8{ "Kept", "Food" };
const bag_heading_w = 30;
const bag_grid_w: u32 = bag_heading_w + ui.bag_cols * bag_pitch[0] - 6;
const bag_name_gap = 2;
const bag_line_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: u32 = 0;
    for (items.info.values) |i| {
        w = @max(w, text.bold_px(i.name) + text.space + bag_name_gap + text.line_px(i.about));
    }
    break :blk w;
};
const bag_size: ui.Size = .{
    .w = even(2 * inset + @as(u32, @max(bag_grid_w, bag_line_w))),
    .h = inset + ui.bag_rows * bag_pitch[1] + 4 + art.font.line + inset - 1,
};
const bag_grid_dx = (bag_size.w - 2 * inset - bag_grid_w) / 2;
comptime {
    for (bag_heads) |h| {
        if (text.bold_px(h) + 3 > bag_heading_w) @compileError("a bag heading over its slots");
    }
}
// keycaps: px of padding around the key name, between two keys, the label column
const key_pad = 2;
const key_gap = 2;
const menu_row = art.plate.key_h + 2;
const menu_col_gap = 10;
const menu_label_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: u16 = 0;
    for (input.menu_groups) |g| for (g.entries) |e| {
        w = @max(w, text.line_px(e.label));
    };
    break :blk w + 5;
};
const menu_col_w = blk: {
    @setEvalBranchQuota(100_000);
    var w: [input.menu_groups.len]u16 = @splat(0);
    for (input.menu_groups, &w) |g, *cw| for (g.entries) |e| {
        cw.* = @max(cw.*, menu_label_w + @max(caps_px(e, .world, false), caps_px(e, .world, true)));
    };
    break :blk w;
};
// px from the plate's top to the headings, the first row, the rule over the footer, the
// footer
const menu_entries: u32 = @max(
    input.menu_groups[0].entries.len,
    input.menu_groups[1].entries.len,
);
const menu_head_dy = inset + 3;
const menu_rows_dy = menu_head_dy + art.font.line + 3;
const menu_rule_dy = menu_rows_dy + (menu_entries - 1) * menu_row + art.plate.key_h + 2;
const menu_footer_dy = menu_rule_dy + 4;
const menu_size: ui.Size = .{
    .w = even(2 * inset + menu_col_w[0] + menu_col_gap + menu_col_w[1]),
    .h = even(menu_footer_dy + art.plate.key_h + inset - 2),
};
// the pickup toast under the bars: its text, below the descenders their shadow, then the edge
const toast_text_dy = 7;
const toast_h = even(toast_text_dy + art.font.cap + art.font.descender + 5);
const toast_y = 48;
// the weapon sign's cell right of the bars, under the last heart, centered on the bars
const weapon_sign_at = [2]f32{ 40, 25 };
comptime {
    for ([_]ui.Size{ talk_size, bag_size, menu_size }) |sz| {
        if (sz.w + 2 > min_view_w or sz.h + 2 > view_h) @compileError("a window wider than a view");
    }
    if (talk_size.w < dialogue.width + 2 * inset) @compileError("the box narrower than its text");
    for ([_]bool{ false, true }) |glyphs| {
        var w: u32 = 0;
        for (input.menu_footer) |e| w += caps_px(e, .menu, glyphs) + 3 + text.line_px(e.label) + 10;
        if (w - 10 > menu_size.w - 2 * inset) @compileError("the menu footer wider than its plate");
    }
}

fn even(v: u32) u32 {
    return (v + 1) & ~@as(u32, 1);
}

// the pad's glyphs of an action in a context (`pad.binds`), the note after them
const pad_cells = blk: {
    var out: std.enums.EnumArray(pad.Control, u32) = undefined;
    for (std.enums.values(pad.Control)) |c| out.set(c, @field(art.pad, @tagName(c)));
    break :blk out;
};
const pad_widths = blk: {
    var out: std.enums.EnumArray(pad.Control, u8) = undefined;
    for (std.enums.values(pad.Control)) |c| out.set(c, art.pad.width(pad_cells.get(c)));
    break :blk out;
};
const pad_notes = std.enums.EnumArray(input.Action, []const u8).initDefault("", .{
    .run = "hold",
    .roll = "tap",
});
const note_gap = 3;

fn pads_px(a: input.Action, ctx: pad.Context) u16 {
    @setEvalBranchQuota(100_000);
    var w: u16 = 0;
    for (pad.binds.get(ctx).get(a), 0..) |c, i| {
        w += pad_widths.get(c) + @as(u16, if (i > 0) key_gap else 0);
    }
    const note = pad_notes.get(a);
    if (note.len > 0) w += note_gap + text.line_px(note);
    return w;
}

// an entry without an action (debug) shows its keys with the pad too
fn caps_px(e: input.Entry, ctx: pad.Context, glyphs: bool) u16 {
    const a = e.act orelse return keys_px(e.keys);
    return if (glyphs) pads_px(a, ctx) else keys_px(e.keys);
}

fn keys_px(keys: []const []const u8) u16 {
    var w: u16 = 0;
    for (keys) |k| w += key_w(k) + key_gap;
    return w - key_gap;
}

// at least both ends and one middle: strips cannot draw a part of a middle
fn key_w(name: []const u8) u16 {
    const P = art.plate;
    return @max(2 * P.end_px + P.mid_px, text.line_px(name) + 2 * key_pad);
}

// bolts fly this high over their ground point; their and the saber's light
const bolt_lift = 10;
const bolt_frame_ticks = 4;
const bolt_light_radius = 14;
const bolt_color = 0x90d8ff;
const saber_light_radius = 44;
const saber_color = 0xb0f0ff;
// the cable's crackle flashes its end this many ticks
const arc_flash_ticks = 4;
const arc_light_radius = 26;
const arc_color = 0xd0f0ff;
const arc_height = 3;
// the "press E" bubble sits just above the princess's head
const bubble_dy = 4;
// screen sprites drawn last: the hud, the toast and the windows (a test opens them all)
pub const max_ui = 768;

// extra render load for performance tests, spread over the view; not part of the world
pub const Stress = struct {
    sprites: u32 = 0,
    lights: u32 = 0,
};
const stress_spacing = 8;
const stress_light_radius = 48;
const stress_light_color = 0x604830;

// centers `target`, clamps to the map, centers the map when it is smaller than the view
pub fn camera(target: [2]f32, view: [2]f32) [2]f32 {
    const map_px = [2]f32{ world_mod.w * tile_px, world_mod.h * tile_px };
    var cam: [2]f32 = undefined;
    inline for (0..2) |i| {
        cam[i] = if (view[i] >= map_px[i])
            (map_px[i] - view[i]) / 2
        else
            std.math.clamp(target[i] - view[i] / 2, 0, map_px[i] - view[i]);
    }
    return cam;
}

// the sword overlay is 3x3 tiles centered on the player sprite, one frame per swing phase;
// it hangs `sword_feet_up` px below the player's feet and stands on them (shadow, light)
const sword_offset = [2]f32{ -tile_px, -tile_px / 2 };
const sword_feet_up = 8;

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
    // a wider form's sprite reaches past the feet; the overlay stays on them
    const x = me.x + p.overhang();
    const at = [2]f32{ x + sword_offset[0], me.y + sword_offset[1] };
    return art.feet_up(art.sprite(at[0], at[1], @bitCast(c), 3, 3), sword_feet_up);
}

// the blade passes behind the body facing up, and while raised behind the head on the sides
fn sword_behind(p: *const Player) bool {
    const side = p.dir == .left or p.dir == .right;
    return p.dir == .up or (side and p.swing_phase() == 0);
}

// a robot's frame by what it does, facing the player (or where it lunges); a wreck stays
// where it went down until the robots reset
fn robot_sprite(game: *const Game, i: usize) art.Sprite {
    const r = &game.robots;
    if (r.kind[i] == .crab) return crab_sprite(game, i);
    if (r.kind[i] == .collie) return collie_sprite(game, i);
    if (r.kind[i] == .banger) return banger_sprite(game, i);
    if (r.kind[i] == .tripod) return tripod.drawn(game, i).legs;
    const p = r.pos[i];
    const me = game.player.feet();
    const left = if (r.state[i] == .lunge) r.aim[i][0] < 0 else me[0] + me[2] / 2 < p[0] + 8;
    const step = game.tick / robot_walk_ticks % art.robot.walk.len;
    const shiver = game.tick / robot_shiver_ticks % art.robot.windup.len;
    var c: art.Cell = @bitCast(switch (r.state[i]) {
        // called in by its collie: the hot lamp blinks twice
        .patrol, .chase => if (called_lit(r, i))
            art.robot.windup[0]
        else
            art.robot.walk[step],
        .alert => art.robot.alert,
        .windup => art.robot.windup[shiver],
        .lunge => art.robot.lunge,
        .recover => art.robot.recover,
        // shortcut: a parried robot shows its stagger frame until it gets its own
        .stagger, .open => art.robot.stagger,
        .down => art.robot.wreck,
        // a grazer has no second snap, guard, back to lie on or blast
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold => unreachable,
    });
    c.flip = left;
    const w = art.robot.w;
    return art.sprite(p[0] - (w - 1) * tile_px / 2, p[1], @bitCast(c), w, 1);
}

// the crab's pick: its row's attacks in order, then its guard's spin
const CrabMove = enum(u8) { clamp, jab, spin };
comptime {
    const row = robots_mod.creatures.get(.crab);
    const a = row.attacks;
    if (a.len != 2 or a[0].again == 0 or a[1].again != 0 or row.guard.?.then.parry) {
        @compileError("CrabMove no longer matches the crab row's attacks");
    }
}
// the spin's frames are the crab tucked facing down, right, up, left: its guard
const crab_guard_frame = std.EnumArray(Dir, u32).init(.{
    .down = 0,
    .up = 2,
    .right = 1,
    .left = 3,
});

// a crab's frame by what it does, facing where it looks (left mirrors right; on its back and
// the death mirror too, the spin has its own left); the spin's wind up shivers the guard a
// px side to side, its recover is the jab's; the death plays once by its timer and its last
// frame stays until the robots reset
fn crab_sprite(game: *const Game, i: usize) art.Sprite {
    const c = art.crab;
    const r = &game.robots;
    const d = facing(r.face[i]);
    const t = game.tick;
    const move: CrabMove = @fromBackingInt(@intCast(r.pick[i]));
    const shiver = t / robot_shiver_ticks % 2;
    const s: art.Strip, const f: u32 = switch (r.state[i]) {
        .patrol => .{ c.walk.get(d), t / robot_walk_ticks },
        .chase => .{ c.walk.get(d), t / crab_chase_ticks },
        .alert => .{ c.idle.get(d), t / crab_idle_ticks },
        .windup => switch (move) {
            .clamp => .{ c.clamp.get(d), @backingInt(c.Clamp.wind) },
            .jab => .{ c.jab.get(d), @backingInt(c.Jab.wind) + shiver },
            .spin => .{ c.spin, crab_guard_frame.get(d) },
        },
        .lunge, .again => switch (move) {
            .clamp => .{ c.clamp.get(d), @backingInt(c.Clamp.snap) },
            .jab => .{ c.jab.get(d), @backingInt(c.Jab.snap) },
            .spin => .{ c.spin, t / crab_spin_ticks },
        },
        .gap => .{ c.clamp.get(d), @backingInt(c.Clamp.gap) },
        .recover => switch (move) {
            .clamp => .{ c.clamp.get(d), @backingInt(c.Clamp.recover) },
            .jab, .spin => .{ c.jab.get(d), @backingInt(c.Jab.recover) },
        },
        .stagger => .{ c.hurt.get(d), @backingInt(c.Hurt.hit) },
        .open => .{ c.hurt.get(d), @backingInt(c.Hurt.dazed) + t / crab_sway_ticks % 2 },
        .guard => .{ c.spin, crab_guard_frame.get(d) },
        .flipped => .{ mirrored(c.back, d), t / crab_kick_ticks },
        .down => .{
            mirrored(c.death, d),
            death_frame(r.row(i).death, r.timer[i], c.death.frames),
        },
        // a crab has no blast
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => unreachable,
    };
    const p = r.pos[i];
    const spin_tell = r.state[i] == .windup and move == .spin;
    const dx: f32 = if (spin_tell) @as(f32, @floatFromInt(shiver * 2)) - 1 else 0;
    const x = p[0] + r.row(i).size / 2 - c.w * tile_px / 2 + dx;
    return art.feet_up(art.sprite(x, p[1], art.strip_cell(s, f), c.w, 2), c.feet_up);
}

// the crab's sound this tick over the robots' shared ones (Game.robot_sounds), `tick` the
// one its frame shows: its legs skitter on each chase step, the clamp's snaps clack (the
// second its own), the spin whirrs from its wind up through its turn (no servo whine: the
// spin is roll only, never a parry)
pub fn crab_sound(r: *const robots_mod.Robots, i: usize, e: ?robots_mod.Event, tick: u32) ?sfx.Sfx {
    const move: CrabMove = @fromBackingInt(@intCast(r.pick[i]));
    const event = e orelse {
        if (r.state[i] != .chase or tick % crab_chase_ticks != 0) return null;
        return if (tick / crab_chase_ticks % 2 == 0) .crab_skitter else .crab_skitter_b;
    };
    return switch (event) {
        .alert => Game.robot_sounds.get(.alert),
        .windup => if (move == .spin) .crab_whirr else Game.robot_sounds.get(.windup),
        .lunge => switch (move) {
            .clamp => if (r.state[i] == .again) .crab_clack_b else .crab_clack,
            .jab => Game.robot_sounds.get(.lunge),
            .spin => null,
        },
        // a crab has no blast
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
    };
}

// a collie's sound this tick (`tick` the one its frame shows): the whistle, the nip's tell
// and snap, the drive's gather and gallop, a foot every other trot frame in a chase
pub fn collie_sound(
    r: *const robots_mod.Robots,
    i: usize,
    e: ?robots_mod.Event,
    tick: u32,
) ?sfx.Sfx {
    const move: CollieMove = @fromBackingInt(@intCast(r.pick[i]));
    const foot_ticks = 2 * collie_run_ticks;
    const event = e orelse {
        if (r.state[i] != .chase or tick % foot_ticks != 0) return null;
        return if (tick / foot_ticks % 2 == 0) .collie_trot else .collie_trot_b;
    };
    return switch (event) {
        .alert => .collie_whistle,
        .windup => if (move == .nip) .collie_tell else .collie_gather,
        .lunge => if (move == .nip) .collie_snap else .collie_gallop,
        // a collie has no blast and no beam
        .hiss, .bang, .vent, .ring, .plant, .burst, .lost, .cool, .fold, .wake => unreachable,
    };
}

// a banger's own kick over the blast sounds every kind shares (Game.robot_sounds)
pub fn banger_sound(e: ?robots_mod.Event) ?sfx.Sfx {
    const event = e orelse return null;
    return switch (event) {
        .windup => .banger_kick,
        .lunge => .banger_stomp,
        else => Game.robot_sounds.get(event),
    };
}

// a call's lamp is on: its first and third quarter (a call blinks from call_ticks + 1 to 1)
fn called_lit(r: *const robots_mod.Robots, i: usize) bool {
    const c = r.call[i];
    return c > 1 and (robots_mod.call_ticks + 1 - c) / call_blink_ticks % 2 == 0;
}

// the collie's pick: its row's attacks in order
const CollieMove = enum(u8) { nip, drive };
comptime {
    const a = robots_mod.creatures.get(.collie).attacks;
    if (a.len != 2 or !a[0].parry or a[1].parry) {
        @compileError("CollieMove no longer matches the collie row's attacks");
    }
}

// a collie's frame by what it does, facing where it looks (left mirrors right, the death
// too): the alert is its whistle, the lamp blinking with the called grazer's; the nip's wind
// up is the crouch shivering, the drive's its own roll only stance, both recover spent; the
// death plays once by its timer, its last frame held
fn collie_sprite(game: *const Game, i: usize) art.Sprite {
    const c = art.collie;
    const r = &game.robots;
    const d = facing(r.face[i]);
    const t = game.tick;
    const move: CollieMove = @fromBackingInt(@intCast(r.pick[i]));
    const blink = (robots_mod.call_ticks -| r.timer[i]) / call_blink_ticks % 2;
    const gallop = t / collie_gallop_ticks % 2;
    const s: art.Strip, const f: u32 = switch (r.state[i]) {
        .patrol => .{ c.trot.get(d), t / robot_walk_ticks },
        .chase => .{ c.trot.get(d), t / collie_run_ticks },
        .alert => .{ c.whistle.get(d), @backingInt(c.Whistle.lit) + blink },
        .windup => switch (move) {
            .nip => .{ c.crouch.get(d), t / robot_shiver_ticks % 2 },
            .drive => .{ c.drive.get(d), @backingInt(c.Drive.wind) },
        },
        .lunge => switch (move) {
            .nip => .{ c.nip.get(d), @backingInt(c.Nip.dart) },
            .drive => .{ c.drive.get(d), @backingInt(c.Drive.gallop) + gallop },
        },
        .recover => .{ c.nip.get(d), @backingInt(c.Nip.recover) },
        .stagger => .{ c.hurt.get(d), @backingInt(c.Hurt.hit) },
        .open => .{ c.hurt.get(d), @backingInt(c.Hurt.dazed) },
        .down => .{
            mirrored(c.death, d),
            death_frame(r.row(i).death, r.timer[i], c.death.frames),
        },
        // a collie has no second snap, guard or back to lie on, no blast
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold => unreachable,
    };
    const x = r.pos[i][0] + r.row(i).size / 2 - c.w * tile_px / 2;
    return art.feet_up(art.sprite(x, r.pos[i][1], art.strip_cell(s, f), c.w, 2), c.feet_up);
}

// a banger's frame by what it does, facing where it looks (left mirrors right): braced it
// stands (asleep in the quiet: the vent's frame), the hiss shivers the pressure up until the
// lamp goes snow, then the bang and the vent; the quarter turn sweeps the horn through the
// turn frames toward the next quarter; up close the kick; toppled (parried or its bar broken)
// its legs kick; its death hisses flickering, then lies a wreck
fn banger_sprite(game: *const Game, i: usize) art.Sprite {
    const c = art.banger;
    const r = &game.robots;
    const d = facing(r.face[i]);
    const t = game.tick;
    const timer = r.timer[i];
    const braced = @backingInt(c.Hiss.braced);
    const vent = @backingInt(c.Bang.vent);
    const hissing = r.state[i] == .hiss;
    const snow = hissing and timer <= banger_snow_ticks;
    const s: art.Strip, const f: u32 = switch (r.state[i]) {
        .patrol, .alert, .chase => .{ c.walk.get(d), t / robot_walk_ticks },
        .brace => if (r.quiet) .{ c.bang.get(d), vent } else .{ c.hiss.get(d), braced },
        .hiss => .{ c.hiss.get(d), if (snow) @backingInt(c.Hiss.snow) else braced },
        .bang => .{ c.bang.get(d), @backingInt(c.Bang.bang) },
        .vent => .{ c.bang.get(d), vent },
        .turn => banger_turn(r.row(i).blast.?.turn, timer, d),
        .windup => .{ c.shove.get(d), @backingInt(c.Shove.cock) },
        .lunge => .{ c.shove.get(d), @backingInt(c.Shove.kick) },
        .recover => .{ c.hiss.get(d), braced },
        .stagger => .{ c.hurt.get(d), 0 },
        .open, .flipped => .{ mirrored(c.topple, d), t / banger_kick_ticks },
        .down => .{
            mirrored(c.death, d),
            if (timer > 0) t / banger_flicker_ticks % 2 else c.death.frames - 1,
        },
        // a banger has no second snap or guard
        .gap, .again, .guard, .plant, .count, .burst, .cool, .fold => unreachable,
    };
    const p = r.pos[i];
    // the pressure rising shivers it a px side to side until the lamp goes snow
    const shiver = hissing and !snow and t / banger_shiver_ticks % 2 == 1;
    const x = p[0] + r.row(i).size / 2 - c.w * tile_px / 2 + @as(f32, if (shiver) 1 else 0);
    return art.feet_up(art.sprite(x, p[1], art.strip_cell(s, f), c.w, 2), c.feet_up);
}

// the quarter turn clockwise from facing `d` over `ticks`: its braced frame, then the three
// turn frames toward the next quarter (down to left and left to up mirror the right side's
// turns, up to right and right to down play them backward)
fn banger_turn(ticks: u16, timer: u16, d: Dir) struct { art.Strip, u32 } {
    const c = art.banger;
    const step = @min(3, @as(u32, ticks - timer) * 4 / ticks);
    if (step == 0) return .{ c.hiss.get(d), @backingInt(c.Hiss.braced) };
    const k = step - 1;
    return switch (d) {
        .down => .{ mirrored(c.turn_down_right, .left), k },
        .left => .{ mirrored(c.turn_right_up, .left), k },
        .up => .{ c.turn_right_up, 2 - k },
        .right => .{ c.turn_down_right, 2 - k },
    };
}

fn mirrored(s: art.Strip, d: Dir) art.Strip {
    var out = s;
    out.flip = d == .left;
    return out;
}

// the frame of a death `frames` long played over `ticks` as its timer counts down, the last
// one held
pub fn death_frame(ticks: u16, timer: u16, frames: u32) u32 {
    if (ticks == 0) return frames - 1;
    return @min(frames - 1, @as(u32, ticks - timer) * frames / ticks);
}

// the nearest of the four facings to a direction
pub fn facing(v: [2]f32) Dir {
    if (@abs(v[0]) > @abs(v[1])) return if (v[0] > 0) .right else .left;
    return if (v[1] > 0) .down else .up;
}

// the sort key of a sprite: its feet
fn feet(s: art.Sprite) f32 {
    const size: art.Size = @bitCast(s.size);
    return world_mod.bottom(s) - @as(f32, @floatFromInt(size.feet_up));
}

// over a chipped robot: the poise left in its color, the rest ink, a dot sprite per px
// (particle shapes), sorted just in front of the robot
fn poise_bar(dyn: *Dynamic, r: *const robots_mod.Robots, i: usize, key: f32) void {
    const rest = r.poise_rest[i];
    if (rest == 0 or !r.alive(i)) return;
    const fill = poise_bar_w * @as(u32, r.poise[i]) / r.row(i).poise;
    const half = poise_fade_ticks / 2;
    const c: palette.Color = if (rest > poise_fade_ticks)
        .sand
    else if (rest > half) .orange else .rust;
    const p = r.pos[i];
    const left = p[0] + (r.row(i).size - poise_bar_w) / 2 - particles.origin[0];
    const top = p[1] + robot_top.get(r.kind[i]) - poise_bar_dy - particles.origin[1];
    for (0..poise_bar_w) |x| {
        const lit = x < fill;
        const cell = particles.shape_cell(.dot, if (lit) c else .ink, lit);
        const at = left + @as(f32, @floatFromInt(x));
        dyn.add_keyed(art.flat(art.sprite(at, top, cell, 1, 1)), key + 0.1);
    }
}

// a small shake of the view after a hit: one art px, side to side, fading
pub fn shake(game: *const Game) [2]f32 {
    if (game.shake == 0) return .{ 0, 0 };
    const side: f32 = if (game.shake % 2 == 0) 1 else -1;
    return .{ side, if (game.shake > 3) side * 0.5 else 0 };
}

pub fn focus(game: *const Game) [2]f32 {
    const p = game.player.sprite_at(game.draw_t);
    return .{ p.x + tile_px / 2, p.y + tile_px };
}

// the cable's flash radius: full on its crackle, shrinking over the next ticks, null after
// (the game's tick is past the step that threw the sparks)
fn arc_flash(tick: u32) ?f32 {
    for (1..arc_flash_ticks + 1) |k| if (ambience.cable_spark(tick -% @as(u32, @intCast(k)))) {
        const left: f32 = @floatFromInt(arc_flash_ticks + 1 - k);
        return arc_light_radius * left / arc_flash_ticks;
    };
    return null;
}

// the houses' window glass lit from inside, flat over the house (drawn before anything
// standing in front of it), from dusk to dawn
fn window_glass(out: []art.Sprite, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    if (lighting.by_night(0xff, game.hour()) < glass_from) return 0;
    var n: usize = 0;
    for (game.world.houses) |house| for (house.windows) |win| {
        const x = house.at[0] + @as(f32, @floatFromInt(win.x));
        const y = house.at[1] + @as(f32, @floatFromInt(win.y));
        const cell = art.glowing(art.cell(win.tx, win.ty));
        const s = art.flat(art.sprite(x, y, cell, 1, win.tiles));
        if (!visible(s, cam, view)) continue;
        if (n == out.len) return n;
        out[n] = s;
        n += 1;
    };
    return n;
}

fn visible(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    return overlaps(s, .{ cam[0], cam[1], cam[0] + view[0], cam[1] + view[1] });
}

// on screen or close enough to throw a sun shadow into it
fn casts_in(s: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    const r = art.cast_reach;
    const right = cam[0] + view[0] + r[0];
    return overlaps(s, .{ cam[0] - r[0], cam[1] - r[1], right, cam[1] + view[1] + r[1] });
}

fn rain_hash(i: usize, salt: u32) u32 {
    var v = @as(u32, @intCast(i)) *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

// falling streaks over the view (and a margin), on top of the world; flat so they are lit
// like the ground and throw no shadow
fn drops(out: []art.Sprite, rain: f32, t: f32, cam: [2]f32, view: [2]f32) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(rain * max_drops))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    for (out[0..count], 0..) |*s, i| {
        const x0: f32 = @floatFromInt(rain_hash(i, 1) % 4096);
        const y0: f32 = @floatFromInt(rain_hash(i, 2) % 4096);
        const x = @mod(x0 - t * fall_px / 3, span[0]);
        const y = @mod(y0 + t * fall_px, span[1]);
        const at = [2]f32{ cam[0] - rain_margin + x, cam[1] - rain_margin + y };
        s.* = art.flat(art.sprite(at[0], at[1], art.weather.drop, 1, 1));
    }
    return count;
}

// splashes where drops hit the ground, each a crown then a ring, on spots fixed in the world
// (they stay put as the view moves): each `splash_cell` px square of ground holds one now
// and then, more often the harder it rains
fn splashes(out: []art.Sprite, rain: f32, tick: u32, cam: [2]f32, view: [2]f32) usize {
    if (rain <= 0) return 0;
    const cell: f32 = splash_cell;
    const first = [2]i32{
        @intFromFloat(@floor((cam[0] - tile_px) / cell)),
        @intFromFloat(@floor((cam[1] - tile_px) / cell)),
    };
    const last = [2]i32{
        @intFromFloat(@floor((cam[0] + view[0]) / cell)),
        @intFromFloat(@floor((cam[1] + view[1]) / cell)),
    };
    const share: u32 = @intFromFloat(rain * splash_share * 1024);
    var n: usize = 0;
    var cy = first[1];
    while (cy <= last[1]) : (cy += 1) {
        var cx = first[0];
        while (cx <= last[0]) : (cx += 1) {
            if (n == out.len) return n;
            const id: usize = @as(u32, @bitCast(cx)) *% 7919 +% @as(u32, @bitCast(cy)) *% 104729;
            const life = tick + rain_hash(id, 6) % splash_ticks;
            const spot = life / splash_ticks;
            if (rain_hash(id, spot +% 13) % 1024 >= share) continue;
            const x: f32 = @floatFromInt(rain_hash(id, spot) % splash_cell);
            const y: f32 = @floatFromInt(rain_hash(id, spot +% 7) % splash_cell);
            const phase = life % splash_ticks * art.weather.splash.len / splash_ticks;
            const corner = [2]f32{ @floatFromInt(cx), @floatFromInt(cy) };
            const at = [2]f32{ corner[0] * cell + x, corner[1] * cell + y };
            out[n] = art.flat(art.sprite(at[0], at[1], art.weather.splash[phase], 1, 1));
            n += 1;
        }
    }
    return n;
}

// the puddles the ground is wet enough for, on screen
fn puddles(out: []art.Sprite, game: *const Game, cam: [2]f32, view: [2]f32) usize {
    var n: usize = 0;
    const w = game.world;
    for (w.puddle_pos, w.puddle_fill, 0..) |p, fill, i| {
        if (n == out.len) break;
        if (game.wetness < fill) continue;
        const c = art.weather.puddle[i % art.weather.puddle.len];
        const s = art.flat(art.sprite(p[0], p[1], c, 1, 1));
        if (!visible(s, cam, view)) continue;
        out[n] = s;
        n += 1;
    }
    return n;
}

// leaves blown across the view in a windy spell, tumbling (flipping) as they go
fn leaves(out: []art.Sprite, windy: f32, t: f32, cam: [2]f32, view: [2]f32) usize {
    const count = @min(out.len, @as(usize, @intFromFloat(@round(windy * max_leaves))));
    const span = [2]f32{ view[0] + 2 * rain_margin, view[1] + 2 * rain_margin };
    for (out[0..count], 0..) |*s, i| {
        const fi: f32 = @floatFromInt(i);
        const x0: f32 = @floatFromInt(rain_hash(i, 3) % 4096);
        const y0: f32 = @floatFromInt(rain_hash(i, 4) % 4096);
        const x = @mod(x0 - t * leaf_px, span[0]);
        const y = @mod(y0 + t * leaf_px / 6, span[1]) + @sin(t * 0.08 + fi) * leaf_bob;
        const turn = (@as(usize, @intFromFloat(t)) / tumble_ticks + i) % art.weather.leaf_frames;
        const tx = art.weather.leaf[i % 2] + turn;
        var c: art.Cell = @bitCast(art.cell(@intCast(tx), art.weather.leaf_ty));
        c.flip = i % 3 == 0;
        const at = [2]f32{ @floor(cam[0] - rain_margin + x), @floor(cam[1] - rain_margin + y) };
        s.* = art.flat(art.sprite(at[0], at[1], @bitCast(c), 1, 1));
    }
    return count;
}

fn block_casts_in(b: art.Sprite, cam: [2]f32, view: [2]f32) bool {
    const k: art.Block = @bitCast(b.cell);
    const r = art.cast_reach;
    const right = b.x + @as(f32, @floatFromInt(k.w));
    const bottom = b.y + @as(f32, @floatFromInt(k.h));
    return right > cam[0] - r[0] and bottom > cam[1] - r[1] and
        b.x < cam[0] + view[0] + r[0] and b.y < cam[1] + view[1] + r[1];
}

// sprite rect against a world rect: left, top, right, bottom
fn overlaps(s: art.Sprite, r: [4]f32) bool {
    const size: art.Size = @bitCast(s.size);
    const right = s.x + @as(f32, @floatFromInt(@as(u32, size.w) * tile_px));
    return right > r[0] and world_mod.bottom(s) > r[1] and s.x < r[2] and s.y < r[3];
}

fn princess_facing(game: *const Game) art.Dir {
    const p = game.player.sprite();
    return facing(.{ p.x - game.world.princess[0], p.y - game.world.princess[1] });
}

// fills `out` back to front and returns the used part
pub fn sprites(
    out: []art.Sprite,
    game: *const Game,
    cam: [2]f32,
    view: [2]f32,
    // terrain blocks (`world.terrain_blocks`), only their sun shadows show
    blocks: []const art.Sprite,
    stress: Stress,
) []art.Sprite {
    var dyn: Dynamic = .{};
    const me_ground = game.player.sprite_at(game.draw_t);
    var me = me_ground;
    me.y -= game.player.hop_lift();
    const feet_key = world_mod.bottom(me_ground);
    // after a hit the player blinks
    const shown = game.hurt_cool == 0 or game.hurt_cool / blink_ticks % 2 == 0;
    const wade = wade_under(game);
    if (wade.kind != .none) {
        dyn.add_keyed(flora.parted(wade), feet_key - 0.1);
        const body: art.Size = @bitCast(me.size);
        if (shown) for (0..body.w) |i| {
            const x = me.x + @as(f32, @floatFromInt(i * tile_px));
            dyn.add_keyed(flora.front(wade, x, feet_key, wade_step(&game.player)), feet_key + 0.3);
        };
    }
    if (shown) {
        dyn.add_keyed(game.player.drawn(me), feet_key);
        if (sword_sprite(&game.player, me)) |sw| {
            const behind = sword_behind(&game.player);
            dyn.add_keyed(sw, if (behind) feet_key - 0.5 else feet_key + 0.5);
        }
        if (held_lantern(game, me)) |s| dyn.add(s);
        // carried over the head, drawn in front of it
        if (game.carry) |i| {
            const c = object_cell(game.world.obj_kind[i]);
            dyn.add_keyed(art.sprite(me.x, me.y - carry_dy, c, 1, 1), feet_key + 0.1);
        }
    }
    // spell bolts, glowing sparks a hand high over their ground point
    const shimmer = game.tick / bolt_frame_ticks % art.bolt.len;
    for (game.bolts.pos[0..game.bolts.n]) |b| {
        const at = [2]f32{ b[0] - tile_px / 2, b[1] - tile_px / 2 - bolt_lift };
        dyn.add_keyed(art.sprite(at[0], at[1], art.bolt[shimmer], 1, 1), b[1] + bolt_lift);
    }
    // the nova's ring grows around where it went off, over everything near it
    if (game.nova_age < Game.nova_ticks) {
        const f = @as(usize, game.nova_age) * art.nova.len / Game.nova_ticks;
        const c = game.nova_at;
        const at = [2]f32{ c[0] - 1.5 * tile_px, c[1] - 1.5 * tile_px - bolt_lift };
        const frames = if (game.nova_howl) art.howl else art.nova;
        const ring = art.sprite(at[0], at[1], frames[f], 3, 3);
        dyn.add_keyed(art.flat(ring), c[1] + tile_px);
    }
    const fe = game.player.feet();
    const wading = game.world.shallow[tile_of_point(.{ fe[0] + fe[2] / 2, fe[1] + fe[3] / 2 })];
    if (wading and game.player.hop == null) {
        dyn.add_keyed(art.sprite(me.x, me.y + tile_px, art.objects.ripple, 1, 1), feet_key + 0.2);
    }
    for (game.world.obj_pos, game.world.obj_kind, 0..) |p, k, i| {
        if (game.gone.isSet(i)) continue;
        const sp = art.sprite(p[0], p[1], object_cell(k), 1, 1);
        if (casts_in(sp, cam, view)) dyn.add(sp);
    }
    if (game.shot) |sh| {
        const c = object_cell(game.world.obj_kind[sh.obj]);
        const sp = art.sprite(sh.pos[0] - tile_px / 2, sh.pos[1] - tile_px - sh.z, c, 1, 1);
        dyn.add_keyed(sp, sh.pos[1] + 2);
    }
    {
        // the dummy leans away from a hit, back upright as the wobble fades
        const d = game.world.dummy;
        var c: art.Cell = @bitCast(art.dummy.stand);
        if (game.dummy_wobble >= dummy_back_from) {
            c = @bitCast(art.dummy.lean);
            c.flip = game.dummy_side < 0;
        } else if (game.dummy_wobble >= dummy_still_from) {
            c = @bitCast(art.dummy.lean_back);
            c.flip = game.dummy_side < 0;
        }
        const sp = art.sprite(d[0], d[1], @bitCast(c), 1, 2);
        if (casts_in(sp, cam, view)) dyn.add(sp);
    }
    for (0..game.robots.n) |i| {
        if (game.robots.kind[i] == .tripod) {
            // the beam strings from its lens over whatever stands between
            var chunks: [tripod.max_sprites]art.Sprite = undefined;
            const r = &game.robots;
            const n_chunks, const beam_key = tripod.beam_sprites(&chunks, r, i, game.tick);
            for (chunks[0..n_chunks]) |s| dyn.add_keyed(s, beam_key);
            const t = tripod.drawn(game, i);
            if (!casts_in(t.legs, cam, view)) continue;
            const key = feet(t.legs);
            dyn.add_keyed(t.legs, key);
            if (t.head) |h| dyn.add_keyed(h, key + 0.01);
            if (t.lens) |l| dyn.add_keyed(l, key + 0.02);
            poise_bar(&dyn, &game.robots, i, key);
            continue;
        }
        const sp = robot_sprite(game, i);
        if (!casts_in(sp, cam, view)) continue;
        dyn.add_keyed(sp, feet(sp));
        poise_bar(&dyn, &game.robots, i, feet(sp));
    }
    const parts = &game.parts;
    for (0..parts.n) |i| {
        const s = parts.sprite(i);
        if (visible(s, cam, view)) dyn.add_keyed(s, parts.ground(i)[1]);
    }
    for (game.drops) |dr| if (dr.alive) {
        dyn.add(art.sprite(dr.pos[0], dr.pos[1], items.info.get(dr.item).icon, 1, 1));
    };
    for (game.world.thing_pos, game.world.thing_kind, 0..) |p, k, i| {
        const s = switch (k) {
            .sign => art.sprite(p[0], p[1], art.things.sign, 1, 1),
            .chest => art.sprite(p[0], p[1], if (game.used.isSet(i))
                art.things.chest_open
            else
                art.things.chest, 1, 1),
            .vending => art.sprite(p[0], p[1], art.things.vending, 1, 2),
            // drawn as props
            .well, .dish, .door => continue,
        };
        if (!casts_in(s, cam, view)) continue;
        dyn.add(s);
    }
    var flies: [max_fireflies][2]f32 = undefined;
    for (fireflies(game, &flies)) |f| dyn.add(art.sprite(f[0], f[1], art.things.firefly, 1, 1));
    for (game.world.pickup_pos, game.world.pickup_item, 0..) |p, it, i| {
        if (game.taken.isSet(i)) continue;
        const s = art.sprite(p[0], p[1], items.info.get(it).icon, 1, 1);
        if (!casts_in(s, cam, view)) continue;
        dyn.add(s);
    }
    const pr = game.world.princess;
    dyn.add(art.sprite(pr[0], pr[1], art.princess.get(princess_facing(game)), 1, 2));
    if (game.talk == null and game.can_talk()) {
        dyn.add(art.sprite(pr[0], pr[1] + bubble_dy, art.talk_bubble, 1, 1));
    }
    std.sort.insertion(Keyed, dyn.items[0..dyn.n], {}, by_key);

    const room = out.len - max_ui;
    var n: usize = 0;
    var d: usize = 0;
    // flat sprites lie on the ground: under everything standing
    for (game.world.props) |prop| {
        if (n == room) break;
        if (!is_flat(prop) or !casts_in(prop, cam, view)) continue;
        out[n] = prop;
        n += 1;
    }
    n += window_glass(out[n..room], game, cam, view);
    const wx = game.weather();
    const rain = wx.rain();
    // storms pour harder than rain
    const pour = wx.of(.rain) + wx.of(.storm) * storm_pour;
    n += splashes(out[n..room], rain, game.tick, cam, view);
    n += puddles(out[n..room], game, cam, view);
    for (game.world.props) |prop| {
        if (n == room) break;
        if (is_flat(prop) or !casts_in(prop, cam, view)) continue;
        const drawn = flora.shown(prop, wade) orelse continue;
        while (d < dyn.n and n < room and dyn.items[d].key <= world_mod.bottom(prop)) {
            out[n] = dyn.items[d].s;
            n += 1;
            d += 1;
        }
        if (n == room) break;
        out[n] = drawn;
        n += 1;
    }
    while (d < dyn.n and n < room) : (d += 1) {
        out[n] = dyn.items[d].s;
        n += 1;
    }
    const now = @as(f32, @floatFromInt(game.tick)) + game.draw_t;
    n += drops(out[n..room], pour, now, cam, view);
    n += leaves(out[n..room], wx.of(.windy), now, cam, view);
    for (blocks) |b| {
        if (n == room) break;
        if (!block_casts_in(b, cam, view)) continue;
        out[n] = b;
        n += 1;
    }
    // stress sprites on a grid over the view, on top of the world, unsorted
    const cols: u32 = @max(1, @as(u32, @intFromFloat(view[0])) / stress_spacing);
    for (0..stress.sprites) |i| {
        if (n == room) break;
        const k: u32 = @intCast(i);
        const x: f32 = @floatFromInt(k % cols * stress_spacing);
        const y: f32 = @floatFromInt(k / cols * stress_spacing);
        out[n] = art.sprite(cam[0] + x, cam[1] + @mod(y, view[1]), art.props.sunflower, 1, 2);
        n += 1;
    }
    // a lock from off screen glints on the edge toward its lens, under the hud
    for (0..game.robots.n) |i| {
        if (n == room or game.robots.kind[i] != .tripod) continue;
        const s = tripod.marker(&game.robots, i, cam, view, game.tick) orelse continue;
        out[n] = s;
        n += 1;
    }
    n += hud(out[n..], game);
    n += windows(out[n..], game, view);
    return out[0..n];
}

// the windows showing (open, opening or closing): the bag, the dialogue, the controls menu
pub fn windows(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    var n: usize = 0;
    if (game.ui.bag.shape(bag_size) != null) n += bag(out[n..], game, view);
    if (game.ui.talk.shape(talk_size) != null) n += talk_box(out[n..], game, view);
    if (game.ui.menu.shape(menu_size) != null) n += controls(out[n..], game, view);
    return n;
}

// hearts (a lost half flashes, then its heart jolts and sheds chips), stamina per px with
// its lag trail and red empty flash, mana, the wolf gauge, the held item, the pickup toast
fn hud(out: []art.Sprite, game: *const Game) usize {
    const h = &game.ui.hud;
    var n: usize = 0;
    for (0..hearts) |i| {
        var x: f32 = @floatFromInt(hud_margin + i * (tile_px + 2));
        var y: f32 = hud_margin;
        const hit = i == h.heart and h.heart_t < ui.heart_flash + ui.heart_chips;
        if (hit and h.heart_t == ui.heart_flash) y += 1;
        const left = @as(i32, game.health) - @as(i32, @intCast(i * 2));
        if (left == 1) {
            out[n] = art.hud(x, y, art.heart_empty);
            n += 1;
        }
        const c = if (left >= 2)
            art.heart_full
        else if (left == 1)
            art.heart_half
        else
            art.heart_empty;
        out[n] = art.hud(x, y, c);
        n += 1;
        if (!hit) continue;
        if (h.heart_t < ui.heart_flash) {
            out[n] = art.hud(x, y, art.heart_flash);
            n += 1;
            continue;
        }
        x += tile_px / 2;
        y += tile_px / 2;
        n += chips(out[n..], x, y, h.heart_t - ui.heart_flash);
    }
    const bar_y = hud_margin + tile_px + 2;
    n += stamina_bar(out[n..], bar_y, game);
    n += gauge(out[n..], bar_y + mana_dy, game.mana / combat.max_mana, art.stamina.mana_fill);
    const wolf_share = game.wolf_time / Game.wolf_max;
    n += wolf_gauge(out[n..], bar_y + 2 * mana_dy, wolf_share);
    const sign = h.sign(@backingInt(game.player.weapon));
    const sign_cell = art.weapon_sign[sign.class][@backingInt(sign.pose)];
    out[n] = art.hud(weapon_sign_at[0], weapon_sign_at[1], sign_cell);
    n += 1;
    const slot_x: f32 = @floatFromInt(hud_margin + hearts * (tile_px + 2) + 4);
    n += slot(out[n..], slot_x, hud_margin, game.inventory.held, 0);
    n += toast(out[n..], game);
    return n;
}

// shards off a broken heart: thrown up and out, falling, `t` ticks after the break
const chip_v = [3][2]f32{ .{ -0.8, -1.6 }, .{ 0.9, -1.3 }, .{ 0.2, -2.0 } };
const chip_fall = 0.22;

fn chips(out: []art.Sprite, x: f32, y: f32, t: u8) usize {
    const ft: f32 = @floatFromInt(t);
    for (chip_v, 0..) |v, i| {
        const cx = x + v[0] * ft;
        const cy = y + v[1] * ft + chip_fall * ft * ft / 2;
        out[i] = art.hud(@round(cx), @round(cy), art.heart_chips[i % 2]);
    }
    return chip_v.len;
}

// stamina in fill px (the bar fills per px)
pub fn stamina_px(stamina: f32) u8 {
    const share = std.math.clamp(stamina / Game.max_stamina, 0, 1);
    return @intFromFloat(@round(share * art.stamina.fill_total));
}

// the capsule (red while an empty bar flashes, shaking), the trail, the fill over it
fn stamina_bar(out: []art.Sprite, y: f32, game: *const Game) usize {
    const S = art.stamina;
    const h = &game.ui.hud;
    const fill = stamina_px(game.stamina);
    const box = if (h.red > 0) S.red_box else S.box;
    const x0: f32 = @floatFromInt(hud_margin + @as(i32, h.shake()));
    var n: usize = 0;
    var x = x0;
    for (0..S.pieces) |i| {
        const kind = piece_kind(i);
        out[n] = art.hud(x, y, box[kind]);
        n += 1;
        x += @floatFromInt(S.width[kind]);
    }
    if (h.trail > fill) n += bar_px(out[n..], x0, y, h.trail, S.trail, S.trail_cut);
    n += bar_px(out[n..], x0, y, fill, S.fill, S.fill_cut);
    return n;
}

fn piece_kind(i: usize) usize {
    return if (i == 0) 0 else if (i + 1 == art.stamina.pieces) 2 else 1;
}

// the first `px` fill px of the bar: whole pieces, then the last one cut
fn bar_px(out: []art.Sprite, x0: f32, y: f32, px: u8, whole: [3]u32, cuts: [3][3]u32) usize {
    var n: usize = 0;
    var x = x0;
    var at: u8 = 0;
    for (0..art.stamina.pieces) |i| {
        const kind = piece_kind(i);
        const w = art.stamina.fill_px[kind];
        if (px <= at) break;
        out[n] = art.hud(x, y, if (px >= at + w) whole[kind] else cuts[kind][px - at - 1]);
        n += 1;
        at += w;
        x += @floatFromInt(art.stamina.width[kind]);
    }
    return n;
}

// the last pickup slides in under the bars on a small plate: icon, `+n` and the name
fn toast(out: []art.Sprite, game: *const Game) usize {
    const h = &game.ui.hud;
    const it: items.Item = @fromBackingInt(@intCast(h.toast_item));
    var buf: [32]u8 = undefined;
    const line = std.fmt.bufPrint(&buf, "*+{d}* {s}", .{ h.toast_n, items.info.get(it).name }) catch
        return 0;
    const w = even(@max(48, 4 + tile_px + 3 + text.line_px(line) + inset));
    const out_px = h.toast_out_px(w + hud_margin) orelse return 0;
    const x = @as(f32, hud_margin) - @as(f32, @floatFromInt(out_px));
    var n = plate(out, x, toast_y, .{ .w = w, .h = toast_h }, false);
    out[n] = art.hud(x + 4, toast_y + 2, items.info.get(it).icon);
    n += 1;
    const ink: Ink = .{ .bold = .gild, .tick = game.tick };
    n += text_at(out[n..], line, x + 4 + tile_px + 3, toast_y + toast_text_dy, ink);
    return n;
}

// the controls menu: a plate with its label, two groups of labelled keycaps (from
// `input.menu_groups`), the footer
fn controls(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.menu;
    const at = window(out, w.*, menu_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!w.ready()) return n;
    n += tab(out[n..], at.x, at.y, "Controls", false);
    var col_x = at.x + inset;
    for (input.menu_groups, menu_col_w) |g, cw| {
        n += text_at(out[n..], g.title, col_x, at.y + menu_head_dy, .{ .plain = .gild });
        for (g.entries, 0..) |e, r| {
            const y = at.y + menu_rows_dy + @as(f32, @floatFromInt(r * menu_row));
            n += entry(out[n..], e, game.pad_glyphs, col_x, y);
        }
        col_x += @floatFromInt(cw + menu_col_gap);
    }
    n += rule(out[n..], at.x + 4, at.y + menu_rule_dy, menu_size.w - 8);
    var x = at.x + inset;
    const y = at.y + menu_footer_dy;
    for (input.menu_footer) |e| {
        n += caps(out[n..], e, .menu, game.pad_glyphs, x, y);
        const caps_w = caps_px(e, .menu, game.pad_glyphs);
        x += @floatFromInt(caps_w + 3);
        n += text_at(out[n..], e.label, x, y + 1, .{});
        x += @floatFromInt(text.line_px(e.label) + 10);
    }
    return n;
}

// a label, then its keys as keycaps or its pad glyphs
fn entry(out: []art.Sprite, e: input.Entry, glyphs: bool, x: f32, y: f32) usize {
    var n = text_at(out, e.label, x, y + 1, .{});
    n += caps(out[n..], e, .world, glyphs, x + menu_label_w, y);
    return n;
}

fn caps(out: []art.Sprite, e: input.Entry, ctx: pad.Context, glyphs: bool, x: f32, y: f32) usize {
    if (!glyphs or e.act == null) return keycaps(out, e.keys, x, y);
    var n: usize = 0;
    var gx = x;
    for (pad.binds.get(ctx).get(e.act.?)) |c| {
        out[n] = art.hud(gx, y, pad_cells.get(c));
        n += 1;
        gx += @floatFromInt(pad_widths.get(c) + key_gap);
    }
    const note = pad_notes.get(e.act.?);
    if (note.len > 0) n += text_at(out[n..], note, gx - key_gap + note_gap, y + 1, .{});
    return n;
}

fn keycaps(out: []art.Sprite, keys: []const []const u8, x0: f32, y: f32) usize {
    var n: usize = 0;
    var x = x0;
    for (keys) |k| {
        const w = key_w(k);
        n += strip(out[n..], art.plate.key, x, y, w);
        const in: f32 = @floatFromInt((w - text.line_px(k)) / 2);
        n += text_at(out[n..], k, x + in, y + 1, .{ .plain = .dark });
        x += @floatFromInt(w + key_gap);
    }
    return n;
}

fn is_night(game: *const Game) bool {
    const h = game.hour();
    return h >= 20.5 or h < 5;
}

// where the fireflies are now (none by day); they fade out now and then
fn fireflies(game: *const Game, out: *[max_fireflies][2]f32) [][2]f32 {
    if (!is_night(game)) return out[0..0];
    const t = (@as(f32, @floatFromInt(game.tick)) + game.draw_t) / Game.ticks_per_second;
    var n: usize = 0;
    for (game.world.fireflies[0..@min(game.world.fireflies.len, max_fireflies)], 0..) |a, i| {
        const fi: f32 = @floatFromInt(i);
        if (@sin(t * 1.3 + fi * 2.1) < -0.4) continue;
        out[n] = .{
            a[0] + @sin(t * 0.6 + fi * 1.7) * firefly_drift[0],
            a[1] + @sin(t * 0.9 + fi * 2.3) * firefly_drift[1],
        };
        n += 1;
    }
    return out[0..n];
}

// where the held lantern's flame burns (world px) and the feet y its lantern sorts by, at
// the tick's position (embers start there)
pub const Flame = struct { at: [2]f32, foot: f32 };
pub fn lantern_flame(game: *const Game) ?Flame {
    const s = held_lantern(game, game.player.sprite()) orelse return null;
    return .{ .at = .{ s.x + flame[0], s.y + flame[1] }, .foot = world_mod.bottom(s) };
}

// the held lantern as a world sprite at the player's hand (not while rolling)
fn held_lantern(game: *const Game, me: art.Sprite) ?art.Sprite {
    const p = &game.player;
    const hands_free = p.mode != .roll and p.mode != .morph and p.shape().lantern;
    if (game.inventory.held != .lantern or !hands_free) return null;
    const o = hand.get(game.player.dir);
    return art.sprite(me.x + o[0], me.y + o[1], art.items.lantern_held, 1, 1);
}

// the empty capsule, a fill over each piece the share (0..1) reaches (rounded to the
// nearest piece); screen sprites, returns the count
fn gauge(out: []art.Sprite, y: f32, share: f32, fill: [3]u32) usize {
    return gauge_in(out, y, share, art.stamina.box, fill);
}

fn gauge_in(out: []art.Sprite, y: f32, share: f32, box: [3]u32, fill: [3]u32) usize {
    const pieces: f32 = art.stamina.pieces;
    var n: usize = 0;
    var x: f32 = hud_margin;
    for (0..art.stamina.pieces) |i| {
        const kind = piece_kind(i);
        out[n] = art.hud(x, y, box[kind]);
        n += 1;
        if (share * pieces >= @as(f32, @floatFromInt(i)) + 0.5) {
            out[n] = art.hud(x, y, fill[kind]);
            n += 1;
        }
        x += @floatFromInt(art.stamina.width[kind]);
    }
    return n;
}

const mana_dy = 7;

// the wolf gauge in its own capsule
fn wolf_gauge(out: []art.Sprite, y: f32, share: f32) usize {
    return gauge_in(out, y, share, art.stamina.wolf_box, art.stamina.wolf_fill);
}

// a slot frame with an item icon and, above 1, a count in the gap right of the slot;
// screen sprites, returns the count
fn slot(out: []art.Sprite, x: f32, y: f32, it: ?items.Item, count: u8) usize {
    out[0] = art.hud(x, y, art.items.slot);
    const i = it orelse return 1;
    return 1 + stack(out[1..], x, y, i, count, 0);
}

// an item's icon (`lift` px up, a used one hops) and, above 1, its count beside the slot
fn stack(out: []art.Sprite, x: f32, y: f32, it: items.Item, count: u8, lift: f32) usize {
    out[0] = art.hud(x, y - lift, items.info.get(it).icon);
    if (count <= 1) return 1;
    const digits = [1]u8{'0' + @as(u8, @min(count, 9))};
    return 1 + text_at(out[1..], &digits, x + tile_px + 1, y + tile_px - art.font.cap - 1, .{});
}

// the open bag: its label, a row of key items, two rows of stacks, the cursor (gliding,
// breathing) and the selected item's line
fn bag(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.bag;
    const at = window(out, w.*, bag_size, view, @floor(view[1] / 2));
    var n = at.n;
    if (!w.ready()) return n;
    n += tab(out[n..], at.x, at.y, "Bag", false);
    const grid_x = at.x + inset + bag_heading_w + bag_grid_dx;
    const grid_y = at.y + inset;
    for (bag_heads, 0..) |hd, r| {
        const y = grid_y + @as(f32, @floatFromInt(r * bag_pitch[1])) + 5;
        n += text_at(out[n..], hd, at.x + inset, y, .{ .plain = .gild });
    }
    const c = &game.ui.cursor;
    const inv = &game.inventory;
    for (0..ui.bag_slots) |s| {
        const sx = grid_x + @as(f32, @floatFromInt(s % ui.bag_cols * bag_pitch[0]));
        const sy = grid_y + @as(f32, @floatFromInt(s / ui.bag_cols * bag_pitch[1]));
        out[n] = art.hud(sx, sy, art.items.slot);
        n += 1;
        const it = game.bag_item(@intCast(s)) orelse continue;
        const count: u8 = if (s >= ui.bag_cols) inv.count[s - ui.bag_cols] else 0;
        const hop: f32 = @floatFromInt(@intFromBool(s == c.slot and c.used < ui.hop_ticks));
        n += stack(out[n..], sx, sy, it, count, hop);
    }
    const cs = c.slot;
    const cx = grid_x + @as(f32, @floatFromInt(cs % ui.bag_cols * bag_pitch[0] + c.dx));
    const cy = grid_y + @as(f32, @floatFromInt(cs / ui.bag_cols * bag_pitch[1] + c.dy));
    const breathe: f32 = @floatFromInt(game.tick / ui.breathe_ticks % 2);
    const lo = -2 - breathe;
    const hi = tile_px + 2 - art.cursor_px + breathe;
    const corners = [4][2]f32{ .{ lo, lo }, .{ hi, lo }, .{ lo, hi }, .{ hi, hi } };
    for (art.cursor, corners) |cell, o| {
        out[n] = art.hud(cx + o[0], cy + o[1], cell);
        n += 1;
    }
    const line_y = grid_y + ui.bag_rows * bag_pitch[1] + 1;
    n += rule(out[n..], at.x + 4, line_y, bag_size.w - 8);
    if (game.bag_item(cs)) |it| {
        const info = items.info.get(it);
        const ty = line_y + 4;
        n += text_at(out[n..], info.name, at.x + inset, ty, .{ .plain = .gild });
        const name_w: f32 = @floatFromInt(text.bold_px(info.name) + text.space + bag_name_gap);
        n += text_at(out[n..], info.about, at.x + inset + name_w, ty, .{});
    }
    return n;
}

// a 1 px blue rule `w` px long
fn rule(out: []art.Sprite, x: f32, y: f32, w: u32) usize {
    var n: usize = 0;
    var px: u32 = 0;
    while (px < w) : (px += tile_px) {
        out[n] = art.hud(x + @as(f32, @floatFromInt(@min(px, w - tile_px))), y, art.separator);
        n += 1;
    }
    return n;
}

// the dialogue: the plate, the speaker's label (red for people), the page typing (letters
// rise for people, static runs ahead for machines), the old page scrolling out on a turn,
// the arrow blinking when the next page waits
fn talk_box(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.talk;
    const mid = view[1] - talk_margin - @as(f32, talk_size.h / 2);
    const at = window(out, w.*, talk_size, view, mid);
    var n = at.n;
    const t = game.talk orelse return n;
    if (!w.ready()) return n;
    n += tab(out[n..], at.x, at.y, t.speech.who, t.speech.voice == .person);
    const tx = at.x + inset;
    const ty = at.y + talk_text_dy;
    if (t.turning()) |tt| {
        const old = t.speech.pages[t.page - 1];
        const scroll = scroll_of(tt);
        n += text_at(out[n..], old, tx, ty, .{ .tick = game.tick, .scroll = scroll });
        n += arrow(out[n..], at, @intFromBool(tt < ui.dip_ticks));
        return n;
    }
    const page = t.speech.pages[t.page];
    const typing: Typing = .{ .ticks = t.ticks, .voice = t.speech.voice, .pace = t.speech.pace() };
    n += text_at(out[n..], page, tx, ty, .{ .tick = game.tick, .typing = typing });
    if (t.done() and !t.last_page() and game.tick / arrow_blink_ticks % 2 == 0) {
        n += arrow(out[n..], at, 0);
    }
    return n;
}

fn scroll_of(tt: u8) u8 {
    return if (tt < ui.dip_ticks) 0 else (tt - ui.dip_ticks + 1) * ui.scroll_px;
}

fn arrow(out: []art.Sprite, at: Placed, dip: u1) usize {
    const x = at.x + @as(f32, talk_size.w) - inset - 6;
    const y = at.y + @as(f32, talk_size.h) - inset + @as(f32, @floatFromInt(dip));
    out[0] = art.hud(x, y, art.next_arrow);
    return 1;
}

// a window's plate as it opens or closes, centered across the view and on `mid` down it
const Placed = struct { x: f32, y: f32, n: usize };

fn window(out: []art.Sprite, w: ui.Window, full: ui.Size, view: [2]f32, mid: f32) Placed {
    const size = w.shape(full).?;
    const x0 = @floor((view[0] - @as(f32, @floatFromInt(full.w))) / 2);
    const y0 = @floor(mid - @as(f32, @floatFromInt(full.h / 2)));
    const x = @floor((view[0] - @as(f32, @floatFromInt(size.w))) / 2);
    const y = @floor(mid - @as(f32, @floatFromInt(size.h / 2)));
    const ly = if (size.h == 0) y - 1 else y;
    return .{ .x = x0, .y = y0, .n = plate(out, x, ly, size, w.glint()) };
}

// a plate `size` px from overlapping pieces (art.plate); h 0 draws the signal line
fn plate(out: []art.Sprite, x: f32, y: f32, size: ui.Size, glint: bool) usize {
    const P = art.plate;
    const w: f32 = @floatFromInt(size.w);
    if (size.h == 0) return stretch(out, P.line, x, y, w, tile_px, tile_px);
    const h: f32 = @floatFromInt(size.h);
    var n: usize = 0;
    const middle = size.h - P.min_h;
    if (middle > 0) {
        const k: usize = for (P.middle_px, 0..) |px, i| {
            if (middle >= px) break i;
        } else P.middle_px.len - 1;
        const px: f32 = @floatFromInt(P.middle_px[k]);
        const end = y + P.band + @as(f32, @floatFromInt(middle));
        var my = y + P.band;
        while (true) : (my += px) {
            const row_y = @min(my, end - px);
            n += band(out[n..], P.middle[k], x, row_y, w);
            if (row_y + px >= end) break;
        }
    }
    n += band(out[n..], if (glint) P.glint else P.top, x, y, w);
    n += band(out[n..], P.bottom, x, y + h - tile_px + 2, w);
    return n;
}

// a left piece, fill pieces, a right piece 14 px in from the right edge, all 16 wide
fn band(out: []art.Sprite, cells: [3]u32, x: f32, y: f32, w: f32) usize {
    out[0] = art.hud(x, y, cells[0]);
    var n: usize = 1;
    const right = x + w - art.plate.right_in;
    var fx = x + tile_px;
    while (fx < right) : (fx += tile_px) {
        out[n] = art.hud(@min(fx, right - tile_px), y, cells[1]);
        n += 1;
    }
    out[n] = art.hud(right, y, cells[2]);
    return n + 1;
}

// end pieces and middles of `mid` px over `w` px: lines, tabs, keycaps
fn stretch(out: []art.Sprite, cells: [3]u32, x: f32, y: f32, w: f32, end: f32, mid: f32) usize {
    out[0] = art.hud(x, y, cells[0]);
    var n: usize = 1;
    const right = x + w - end;
    var mx = x + end;
    while (mx < right) : (mx += mid) {
        out[n] = art.hud(@min(mx, right - mid), y, cells[1]);
        n += 1;
    }
    out[n] = art.hud(right, y, cells[2]);
    return n + 1;
}

fn strip(out: []art.Sprite, cells: [3]u32, x: f32, y: f32, w: u16) usize {
    return stretch(out, cells, x, y, @floatFromInt(w), art.plate.end_px, art.plate.mid_px);
}

// a label riveted over a plate's top edge: sand with dark text, red with snow for people
fn tab(out: []art.Sprite, x: f32, y: f32, label: []const u8, person: bool) usize {
    const w = text.line_px(label) + 2 * tab_pad;
    const cells = if (person) art.plate.tab_red else art.plate.tab;
    var n = strip(out, cells, x + tab_dx, y - tab_rise, w);
    const ink: Ink = .{ .plain = if (person) .plain else .dark };
    n += text_at(out[n..], label, x + tab_dx + tab_pad, y - tab_rise + 2, ink);
    return n;
}

// how text is set: the faces of plain and bold glyphs, the tick (the bold glint and the
// cursive wave), typing (null: all shown), px the rows scrolled up (a page turn)
const Ink = struct {
    plain: art.font.Face = .plain,
    bold: art.font.Face = .bold,
    tick: u32 = 0,
    typing: ?Typing = null,
    scroll: u8 = 0,
};
const Typing = struct { ticks: u32, voice: dialogue.Voice, pace: dialogue.Pace = .{} };

// glyph sprites of text (rows split by '\n', markup for styles) from its top left at x, y;
// words sit where the proven wrap measured them (text.Pen per word); returns the count
pub fn text_at(out: []art.Sprite, t: []const u8, x: f32, y: f32, ink: Ink) usize {
    var n: usize = 0;
    var s: text.Style = .plain;
    var row: u8 = 0;
    var word_x = x;
    var pen: text.Pen = .{};
    var shows: u32 = 0;
    var ahead: u8 = 0;
    var k: i64 = 0;
    for (t) |ch| {
        var age: ?u32 = null;
        if (ink.typing) |ty| {
            shows += dialogue.cost(ch, ty.pace);
            if (shows <= ty.ticks) age = ty.ticks - shows;
            shows += dialogue.pause(ch, ty.pace);
        }
        if (ch == '\n' or ch == ' ') {
            word_x += @floatFromInt(pen.right + text.space);
            if (ch == '\n') {
                row += 1;
                word_x = x;
            }
            pen = .{};
            continue;
        }
        if (text.marker(ch)) |m| {
            s = text.toggle(s, m);
            continue;
        }
        const gi = art.glyph_index(ch) orelse continue;
        // gild plain text draws bold glyphs: it takes their widths (text.bold_px)
        const ws: text.Style = if (s == .plain and ink.plain == .gild) .bold else s;
        const gx = word_x + @as(f32, @floatFromInt(pen.put(text.width(gi, ws), s)));
        const row_px = @as(u32, row) * art.font.line;
        const ry = y + @as(f32, @floatFromInt(row_px)) - @as(f32, @floatFromInt(ink.scroll));
        k += 1;
        if (ink.scroll > 4 * @as(u32, row) + 2) continue;
        if (ink.typing != null and age == null) {
            if (ink.typing.?.voice != .machine or ahead == static_ahead) break;
            ahead += 1;
            const v = (ink.tick / static_ticks + @as(u32, @intCast(k))) % art.static.len;
            out[n] = art.hud(gx, ry, art.static[v]);
            n += 1;
            continue;
        }
        var gy = ry;
        var face = ink.plain;
        var cx = gx;
        switch (s) {
            .plain => {},
            .bold => {
                face = ink.bold;
                const sweep = @mod(@as(i64, ink.tick / glint_step) - k, glint_every);
                if (face == .bold and sweep < glint_len) face = .gild;
            },
            .cursive => {
                face = .cursive;
                cx -= art.font.cursive_lead;
                if (@mod(@as(i64, ink.tick / wave_step) - k, wave_every) < wave_len) gy -= 1;
            },
        }
        const person = ink.typing != null and ink.typing.?.voice == .person;
        if (person and age.? < drop_ticks) gy += 1;
        out[n] = art.hud(cx, gy, art.glyph(gi, face));
        n += 1;
    }
    return n;
}

// the held light first (the lantern in hand), then glows of visible sunflowers, up to
// `out.len`
pub fn lights(
    out: []art.Light,
    game: *const Game,
    cam: [2]f32,
    view: [2]f32,
    stress: Stress,
) []art.Light {
    if (out.len == 0) return out[0..0];
    var n: usize = 0;
    const me = game.player.sprite_at(game.draw_t);
    const lantern = if (game.player.shape().lantern) game.inventory.light() else null;
    if (lantern) |l| {
        // standing at the player's feet, shining from the flame in the hand
        const ground = [2]f32{ me.x + tile_px / 2, world_mod.bottom(me) - 1 };
        const height = if (held_lantern(game, me)) |s| ground[1] - (s.y + flame[1]) else tile_px;
        const color = lighting.by_night(l.color, game.hour());
        out[0] = .{
            .x = ground[0],
            .y = ground[1],
            .radius = l.radius,
            .color = color,
            .height = height,
        };
        n = 1;
    }
    for (game.world.lamps) |l| {
        if (n == out.len) break;
        const r = lamp_light_radius;
        const near = l[0] > cam[0] - r and l[0] < cam[0] + view[0] + r and
            l[1] > cam[1] - r and l[1] < cam[1] + view[1] + r;
        if (!near) continue;
        out[n] = .{
            .x = l[0],
            .y = l[1],
            .radius = lamp_light_radius,
            .color = lighting.by_night(lamp_color, game.hour()),
            .height = world_mod.lamp_height,
        };
        n += 1;
    }
    houses: for (game.world.houses) |house| for (house.windows) |win| {
        if (n == out.len) break :houses;
        const r: f32 = @floatFromInt(win.radius);
        const x = house.at[0] + @as(f32, @floatFromInt(win.light[0]));
        const y = house.at[1] + @as(f32, @floatFromInt(win.light[1]));
        const near = x > cam[0] - r and x < cam[0] + view[0] + r and
            y > cam[1] - r and y < cam[1] + view[1] + r + @as(f32, @floatFromInt(win.light[2]));
        if (!near) continue;
        out[n] = .{
            .x = x,
            .y = y,
            .radius = r,
            .color = lighting.by_night(window_color, game.hour()),
            .height = @floatFromInt(win.light[2]),
        };
        n += 1;
    };
    // the light saber glows from the hand, bolts as they fly
    if (game.player.weapon == .saber and n < out.len) {
        out[n] = .{
            .x = me.x + tile_px / 2,
            .y = world_mod.bottom(me) - 1,
            .radius = saber_light_radius,
            .color = lighting.by_night(saber_color, game.hour()),
            .height = tile_px,
        };
        n += 1;
    }
    for (game.bolts.pos[0..game.bolts.n]) |b| {
        if (n == out.len) break;
        out[n] = .{
            .x = b[0],
            .y = b[1] + bolt_lift,
            .radius = bolt_light_radius,
            .color = bolt_color,
            .height = bolt_lift,
        };
        n += 1;
    }
    if (arc_flash(game.tick)) |r| for (game.world.buzz) |b| {
        if (n == out.len) break;
        const end = [2]f32{ b[0] + Game.cable_end[0], b[1] + Game.cable_end[1] };
        const near = end[0] > cam[0] - r and end[0] < cam[0] + view[0] + r and
            end[1] > cam[1] - r and end[1] < cam[1] + view[1] + r;
        if (!near) continue;
        out[n] = .{
            .x = end[0],
            .y = end[1],
            .radius = r,
            .color = arc_color,
            .height = arc_height,
        };
        n += 1;
    };
    // a winding up robot's eye lights its surroundings: the telegraph shows in the dark too,
    // snow before a roll only attack (the lamp code); so does a called grazer's blink; a
    // banger's lamp snow at the end of its hiss and its bang's flash light the dusk (by day
    // they would only stipple the ground: its lamp on the sprite is the tell)
    for (0..game.robots.n) |i| {
        if (n == out.len) break;
        const r = &game.robots;
        if (r.kind[i] == .tripod) n += tripod.lights(out[n..], r, i, game.hour());
        if (n == out.len) break;
        const winding = r.state[i] == .windup;
        const snow = r.state[i] == .hiss and r.timer[i] <= banger_snow_ticks;
        const flash = r.state[i] == .bang;
        if (!winding and !called_lit(r, i) and !snow and !flash) continue;
        const p = r.pos[i];
        const eye = robot_eye.get(r.kind[i]);
        const lamp: u32 = if (flash) banger_flash_color else banger_snow_color;
        const color: u32 = if (snow or flash)
            lighting.by_night(lamp, game.hour())
        else if (winding and !r.strike(i).parry) robot_snow_color else robot_eye_color;
        if (color == 0) continue;
        out[n] = .{
            .x = p[0] + eye[0],
            .y = p[1] + eye[1],
            .radius = if (flash) banger_flash_radius else robot_eye_radius,
            .color = color,
            .height = eye[2],
        };
        n += 1;
    }
    var flies: [max_fireflies][2]f32 = undefined;
    for (fireflies(game, &flies)) |f| {
        if (n == out.len) break;
        const glow = firefly_color;
        out[n] = .{
            .x = f[0] + 1,
            .y = f[1] + 1 + firefly_height,
            .radius = firefly_light_radius,
            .color = glow,
            .height = firefly_height,
        };
        n += 1;
    }
    for (game.world.props) |prop| {
        if (n == out.len) break;
        if (prop.cell != art.props.sunflower or !visible(prop, cam, view)) continue;
        // standing at its root, glowing from the flower head
        out[n] = .{
            .x = prop.x + tile_px / 2,
            .y = world_mod.bottom(prop) - 1,
            .height = sunflower_head_height,
            .radius = lighting.sunflower_glow.radius,
            .color = lighting.by_night(lighting.sunflower_glow.color, game.hour()),
        };
        n += 1;
    }
    // stress lights on a coprime walk over the view
    for (0..stress.lights) |i| {
        if (n == out.len) break;
        const fi: f32 = @floatFromInt(i);
        out[n] = .{
            .x = cam[0] + @mod(fi * 97, view[0]),
            .y = cam[1] + @mod(fi * 61, view[1]),
            .radius = stress_light_radius,
            .color = stress_light_color,
        };
        n += 1;
    }
    return out[0..n];
}

// moving and changing sprites with the y they sort by (their feet, unless said otherwise)
const Keyed = struct { s: art.Sprite, key: f32 };
const Dynamic = struct {
    items: [max_dynamic]Keyed = undefined,
    n: usize = 0,

    fn add(d: *Dynamic, s: art.Sprite) void {
        d.add_keyed(s, world_mod.bottom(s));
    }

    fn add_keyed(d: *Dynamic, s: art.Sprite, key: f32) void {
        if (d.n == max_dynamic) return;
        d.items[d.n] = .{ .s = s, .key = key };
        d.n += 1;
    }
};

fn by_key(_: void, a: Keyed, b: Keyed) bool {
    return a.key < b.key;
}

fn object_cell(k: world_mod.Object) u32 {
    return switch (k) {
        .pot => art.objects.pot,
        .rock => art.objects.rock,
        .bush => art.objects.bush,
    };
}

// the tall plant under the player's feet (none while they hop down a ledge)
fn wade_under(game: *const Game) flora.Wade {
    if (game.player.hop != null) return .none;
    const f = game.player.feet();
    return flora.wade_at(&game.world.tall, world_mod.w, .{ f[0] + f[2] / 2, f[1] + f[3] / 2 });
}

// the leg band's frame: it rustles once a step of the walk or run (half its strip)
fn wade_step(p: *const Player) u1 {
    if (p.mode != .walk and p.mode != .run) return 0;
    return @intCast(p.frame() * 2 / p.strip().frames % 2);
}

fn tile_of_point(p: [2]f32) usize {
    const tx: usize = @intFromFloat(std.math.clamp(p[0] / tile_px, 0, world_mod.w - 1));
    const ty: usize = @intFromFloat(std.math.clamp(p[1] / tile_px, 0, world_mod.h - 1));
    return ty * world_mod.w + tx;
}

fn is_flat(s: art.Sprite) bool {
    return @as(art.Size, @bitCast(s.size)).flat;
}

fn by_bottom(_: void, a: art.Sprite, b: art.Sprite) bool {
    return world_mod.bottom(a) < world_mod.bottom(b);
}

test "lights: the lantern only while held, first; only visible sunflowers" {
    var g = Game.init(&world_mod.overworld);
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    const without = lights(&buf, &g, cam, view, .{}).len;
    _ = g.inventory.add(.lantern, 1);
    const ls = lights(&buf, &g, cam, view, .{});
    try std.testing.expectEqual(without + 1, ls.len);
    try std.testing.expectEqual(items.info.get(.lantern).light.?.radius, ls[0].radius);
    // the sunflowers at tiles 36..38, 26..27 are near the spawn
    try std.testing.expect(ls.len >= 4);
    for (ls[1..]) |l| {
        const on_screen = l.x > cam[0] - tile_px and l.x < cam[0] + view[0] + tile_px;
        try std.testing.expect(on_screen);
    }
    g.inventory.cycle_held();
    try std.testing.expectEqual(without, lights(&buf, &g, cam, view, .{}).len);
}

test "lights: the cable's crackle flashes its end, shrinking, then goes out" {
    var t: u32 = 0;
    while (!ambience.cable_spark(t)) t += 1;
    try std.testing.expectEqual(null, arc_flash(t));
    try std.testing.expectEqual(@as(?f32, arc_light_radius), arc_flash(t + 1));
    try std.testing.expect(arc_flash(t + arc_flash_ticks).? < arc_light_radius / 2);
    try std.testing.expectEqual(null, arc_flash(t + arc_flash_ticks + 1));
}

test "lights: the saber glows from the player at night, every bolt in flight" {
    var g = Game.init(&world_mod.overworld);
    g.day_tick = 21 * lighting.ticks_per_hour;
    var buf: [art.max_lights]art.Light = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    const without = lights(&buf, &g, cam, view, .{}).len;
    g.player.weapon = .saber;
    g.bolts.spawn(.{ 100, 100 }, .{ 1, 0 }, 1);
    const ls = lights(&buf, &g, cam, view, .{});
    try std.testing.expectEqual(without + 2, ls.len);
    var saber = false;
    for (ls) |l| saber = saber or (l.radius == saber_light_radius and l.color != 0);
    try std.testing.expect(saber);
}

test "stress adds sprites before the hud and lights up to the cap" {
    const g = Game.init(&world_mod.overworld);
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    var sbuf: [2048]art.Sprite = undefined;
    const plain = sprites(&sbuf, &g, cam, view, &.{}, .{}).len;
    const loaded = sprites(&sbuf, &g, cam, view, &.{}, .{ .sprites = 100 });
    try std.testing.expectEqual(plain + 100, loaded.len);
    const last: art.Size = @bitCast(loaded[loaded.len - 1].size);
    try std.testing.expect(last.screen);
    var lbuf: [art.max_lights]art.Light = undefined;
    const many = lights(&lbuf, &g, cam, view, .{ .lights = 99 });
    try std.testing.expectEqual(art.max_lights, many.len);
}

test "talking: every glyph of the page and the label inside the narrowest view" {
    var g = Game.init(&world_mod.overworld);
    g.talk = .{ .speech = &dialogue.princess, .ticks = 10_000, .wait = 0 };
    g.ui.talk = .{ .open = true };
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ min_view_w, view_h };
    const list = sprites(&buf, &g, camera(focus(&g), view), view, &.{}, .{});
    var want: usize = 0;
    for (dialogue.princess.pages[0] ++ dialogue.princess.who) |ch| {
        want += @intFromBool(art.glyph_index(ch) != null);
    }
    var glyphs: usize = 0;
    for (list) |s| {
        if (!@as(art.Size, @bitCast(s.size)).screen or !art.is_glyph(s.cell)) continue;
        try std.testing.expect(s.x >= 0 and s.x + 8 <= view[0]);
        try std.testing.expect(s.y >= 0 and s.y + art.font.line <= view[1]);
        glyphs += 1;
    }
    try std.testing.expectEqual(want, glyphs);
}

test "windows: all open at once stay under max_ui, inside the narrowest view" {
    for ([_]bool{ false, true }) |glyphs| try all_windows(glyphs);
}

fn all_windows(glyphs: bool) !void {
    var g = Game.init(&world_mod.overworld);
    g.pad_glyphs = glyphs;
    _ = g.inventory.add(.lantern, 1);
    for (0..items.bag_slots) |_| _ = g.inventory.add(.apple, 9);
    // the speech with the most glyphs on a page, typed out
    const all = dialogue.signs ++ [_]dialogue.Speech{ dialogue.princess, dialogue.vending_empty };
    var most: usize = 0;
    for (all, 0..) |sp, i| for (sp.pages, 0..) |page, k| if (page.len > most) {
        most = page.len;
        g.talk = .{ .speech = &all[i], .page = @intCast(k), .ticks = 10_000, .wait = 0 };
    };
    g.ui = .{ .talk = .{ .open = true }, .bag = .{ .open = true }, .menu = .{ .open = true } };
    g.ui.hud.toast_t = ui.toast_in;
    var buf: [max_ui]art.Sprite = undefined;
    const view = [2]f32{ min_view_w, view_h };
    const h = hud(&buf, &g);
    const w = windows(buf[h..], &g, view);
    try std.testing.expect(h + w <= max_ui);
    for (buf[h..][0..w]) |s| {
        try std.testing.expect(s.x >= 0 and s.y >= 0 and s.x < view[0] and s.y < view[1]);
        if (art.is_glyph(s.cell)) try std.testing.expect(s.x + 8 <= view[0]);
    }
}

test "text: words where the pen puts them, cursive leaning left, markers drawn as nothing" {
    const t = std.testing;
    var buf: [16]art.Sprite = undefined;
    const n = text_at(&buf, "Ab _cd_ e", 10, 20, .{});
    try t.expectEqual(@as(usize, 5), n);
    const a = art.glyph_index('A').?;
    const b = art.glyph_index('b').?;
    const c = art.glyph_index('c').?;
    try t.expectEqual(@as(f32, 10), buf[0].x);
    try t.expectEqual(10 + @as(f32, @floatFromInt(art.font.upright[a] + text.gap)), buf[1].x);
    const word2 = 10 + @as(f32, @floatFromInt(text.line_px("Ab") + text.space));
    try t.expectEqual(word2 - art.font.cursive_lead, buf[2].x);
    try t.expectEqual(art.glyph(c, .cursive), buf[2].cell);
    try t.expectEqual(art.glyph(b, .plain), buf[1].cell);
    const word3 = word2 + @as(f32, @floatFromInt(text.line_px("_cd_") + text.space));
    try t.expectEqual(word3, buf[4].x);
}

test "text: a person's letters drop in, a machine's static runs ahead, a turn scrolls out" {
    const t = std.testing;
    var buf: [32]art.Sprite = undefined;
    const person: Ink = .{ .typing = .{ .ticks = 2 * dialogue.letter_ticks, .voice = .person } };
    const shown = text_at(&buf, "Hello", 0, 0, person);
    try t.expectEqual(@as(usize, 2), shown);
    try t.expectEqual(@as(f32, 0), buf[0].y);
    try t.expectEqual(@as(f32, 1), buf[1].y);
    const machine: Ink = .{ .typing = .{ .ticks = dialogue.letter_ticks, .voice = .machine } };
    const n = text_at(&buf, "Clunk sold", 0, 0, machine);
    try t.expectEqual(@as(usize, 1 + static_ahead), n);
    for (buf[1..n]) |s| try t.expect(std.mem.indexOfScalar(u32, &art.static, s.cell) != null);
    const page = "One\nTwo\nSix";
    try t.expectEqual(@as(usize, 9), text_at(&buf, page, 0, 0, .{ .scroll = 2 }));
    try t.expectEqual(@as(usize, 6), text_at(&buf, page, 0, 0, .{ .scroll = 4 }));
    try t.expectEqual(@as(f32, art.font.line - 4), buf[0].y);
}

test "windows: every glyph inside its plate, tab or keycap, typing, waving, by the arrow" {
    var inks: Inks = .{};
    defer inks.map.deinit(std.testing.allocator);
    var buf: [max_ui]art.Sprite = undefined;
    const view = [2]f32{ min_view_w, view_h };
    var g = Game.init(&world_mod.overworld);
    // a full page of descenders over the arrow to the next page
    const tall = comptime blk: {
        const row: [dialogue.width / (art.font.upright[art.glyph_index('y').?] + text.gap)]u8 =
            @splat('y');
        break :blk row ++ "\n" ++ row ++ "\n" ++ row;
    };
    const sign = dialogue.signs[0];
    const full: dialogue.Speech = .{
        .who = "Sign",
        .voice = .machine,
        .speaker = sign.speaker,
        .pages = &.{ tall, "y" },
    };
    const all = dialogue.signs ++ [_]dialogue.Speech{
        dialogue.princess, dialogue.vending_empty, full,
    };
    g.ui.talk = .{ .open = true };
    for (&all) |*sp| for (sp.pages, 0..) |page, k| {
        for (0..dialogue.type_ticks(page, sp.pace()) + wave_every * wave_step) |t| {
            g.talk = .{ .speech = sp, .page = @intCast(k), .ticks = @intCast(t), .wait = 0 };
            g.tick = @intCast(t);
            try text_inside(buf[0..windows(&buf, &g, view)], &inks);
        }
    };
    g.ui.talk = .{};
    _ = g.inventory.add(.lantern, 1);
    while (g.inventory.add(.apple, 9) and g.inventory.add(.soda, 9)) {}
    g.ui.bag = .{ .open = true };
    for (0..ui.bag_slots) |s| {
        g.ui.cursor.slot = @intCast(s);
        try text_inside(buf[0..windows(&buf, &g, view)], &inks);
    }
    g.ui.bag = .{};
    g.ui.menu = .{ .open = true };
    for ([_]bool{ false, true }) |glyphs| {
        g.pad_glyphs = glyphs;
        try text_inside(buf[0..windows(&buf, &g, view)], &inks);
    }
    g.pad_glyphs = false;
    g.ui.hud.toast_t = ui.toast_in;
    g.ui.hud.toast_n = 9;
    for (std.enums.values(items.Item)) |it| {
        g.ui.hud.toast_item = @backingInt(it);
        try text_inside(buf[0..toast(&buf, &g)], &inks);
    }
}

// every glyph (and machine static) of `list` inside the box its top left lands in last: a
// plate's navy (rims of 3 px at the sides, 4 at the top and bottom), a tab's or a keycap's
// face (a keycap's descenders may sit on its bottom rim); none under the next page arrow
fn text_inside(list: []const art.Sprite, inks: *Inks) !void {
    const P = art.plate;
    const faces = [_]struct { cells: [3]u32, h: f32 }{
        .{ .cells = P.tab, .h = P.tab_h - 1 },
        .{ .cells = P.tab_red, .h = P.tab_h - 1 },
        .{ .cells = P.key, .h = P.key_h },
    };
    var boxes: [32][4]f32 = undefined;
    var after: [32]usize = undefined;
    var n: usize = 0;
    var arrow_ink: ?[4]f32 = null;
    for (list, 0..) |s, i| {
        const rest = list[i + 1 ..];
        if (s.cell == art.next_arrow) arrow_ink = try inks.at(s);
        if (s.cell == P.top[0] or s.cell == P.glint[0]) {
            const end = try next_piece(rest, P.bottom[2]);
            boxes[n] = .{ s.x + 3, s.y + 4, end.x + P.right_in - 3, end.y + tile_px - 6 };
            after[n] = i;
            n += 1;
        }
        for (faces) |f| if (s.cell == f.cells[0]) {
            const end = try next_piece(rest, f.cells[2]);
            boxes[n] = .{ s.x + 1, s.y + 1, end.x + P.end_px - 1, s.y + f.h };
            after[n] = i;
            n += 1;
        };
    }
    for (list, 0..) |s, i| {
        const static = std.mem.indexOfScalar(u32, &art.static, s.cell) != null;
        if (!art.is_glyph(s.cell) and !static) continue;
        const ink = try inks.at(s);
        var k = n;
        const box = while (k > 0) {
            k -= 1;
            if (after[k] < i and ink[0] >= boxes[k][0] and ink[1] >= boxes[k][1] and
                ink[0] < boxes[k][2] and ink[1] < boxes[k][3]) break boxes[k];
        } else return error.TextOutsideItsWindow;
        try std.testing.expect(ink[2] <= box[2] and ink[3] <= box[3]);
        const a = arrow_ink orelse continue;
        try std.testing.expect(ink[2] <= a[0] or a[2] <= ink[0] or ink[3] <= a[1] or
            a[3] <= ink[1]);
    }
}

fn next_piece(list: []const art.Sprite, c: u32) !art.Sprite {
    for (list) |s| if (s.cell == c) return s;
    return error.NoPiece;
}

// the drawn px of screen sprites (ink and shadow) in view px: left, top, right, bottom; each
// cell read from the sheet once
const Inks = struct {
    map: std.AutoHashMapUnmanaged(u32, [4]f32) = .empty,

    fn at(self: *Inks, s: art.Sprite) ![4]f32 {
        const got = try self.map.getOrPut(std.testing.allocator, s.cell);
        if (!got.found_existing) {
            const c: art.Cell = @bitCast(s.cell);
            const left = @as(usize, c.tx) * tile_px;
            const top = @as(usize, c.ty) * tile_px;
            var b = [4]f32{ tile_px, tile_px, 0, 0 };
            for (0..tile_px) |y| for (0..tile_px) |x| {
                if (art.pixel(left + x, top + y) == 0) continue;
                const fx: f32 = @floatFromInt(x);
                const fy: f32 = @floatFromInt(y);
                b = .{ @min(b[0], fx), @min(b[1], fy), @max(b[2], fx + 1), @max(b[3], fy + 1) };
            };
            got.value_ptr.* = b;
        }
        const b = got.value_ptr.*;
        return .{ s.x + b[0], s.y + b[1], s.x + b[2], s.y + b[3] };
    }
};

test "the weapon sign: the class in hand by the bars, a swap flips it in 6 ticks" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(.empty);
    var buf: [128]art.Sprite = undefined;
    const sign_cell = struct {
        fn of(list: []const art.Sprite) u32 {
            for (list) |s| if (s.x == weapon_sign_at[0] and s.y == weapon_sign_at[1]) {
                return s.cell;
            };
            return art.empty;
        }
    }.of;
    try t.expectEqual(art.weapon_sign[0][0], sign_cell(buf[0..hud(&buf, &g)]));
    var swap: input.Actions = .empty;
    swap.insert(.swap);
    g.step(swap);
    try t.expectEqual(combat.Weapon.great, g.player.weapon);
    const want = [_]u32{
        art.weapon_sign[0][1], art.weapon_sign[0][1], art.weapon_sign[0][2],
        art.weapon_sign[1][2], art.weapon_sign[1][1], art.weapon_sign[1][1],
        art.weapon_sign[1][0],
    };
    for (want) |c| {
        try t.expectEqual(c, sign_cell(buf[0..hud(&buf, &g)]));
        g.step(.empty);
    }
}

test "stamina per px: whole pieces, then the last one cut" {
    const t = std.testing;
    const S = art.stamina;
    var buf: [S.pieces]art.Sprite = undefined;
    try t.expectEqual(@as(usize, 0), bar_px(&buf, 0, 0, 0, S.fill, S.fill_cut));
    try t.expectEqual(@as(usize, 2), bar_px(&buf, 0, 0, S.fill_px[0] + 1, S.fill, S.fill_cut));
    try t.expectEqual(S.fill[0], buf[0].cell);
    try t.expectEqual(S.fill_cut[1][0], buf[1].cell);
    try t.expectEqual(@as(f32, @floatFromInt(S.width[0])), buf[1].x);
    try t.expectEqual(@as(usize, S.pieces), bar_px(&buf, 0, 0, S.fill_total, S.fill, S.fill_cut));
    try t.expectEqual(S.fill[2], buf[S.pieces - 1].cell);
    try t.expectEqual(@as(u8, S.fill_total), stamina_px(Game.max_stamina));
    try t.expectEqual(@as(u8, 0), stamina_px(-1));
}

test "props just outside the view stay in the list for their sun shadows" {
    var g = Game.init(&world_mod.overworld);
    g.teleport(56, 24);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 329, 180 };
    const cam = camera(focus(&g), view);
    var off_screen: usize = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        if (@as(art.Size, @bitCast(s.size)).screen) continue;
        try std.testing.expect(casts_in(s, cam, view));
        off_screen += @intFromBool(!visible(s, cam, view));
    }
    // the tree at tile 44,22 stands just left of this view
    try std.testing.expect(off_screen > 0);
}

test "camera clamps and centers" {
    const t = std.testing;
    const map_w: f32 = world_mod.w * tile_px;
    try t.expectEqual([2]f32{ 0, 0 }, camera(.{ 10, 10 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ map_w - 320, 0 }, camera(.{ map_w, 0 }, .{ 320, 180 }));
    try t.expectEqual([2]f32{ 500.5 - 160, 400 - 90 }, camera(.{ 500.5, 400 }, .{ 320, 180 }));
    try t.expectEqual((map_w - 4000) / 2, camera(.{ 0, 0 }, .{ 4000, 180 })[0]);
}

test "sprites: flat ground first, standing back to front, the hud last" {
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{};
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const list = sprites(&buf, &g, camera(focus(&g), view), view, &.{}, .{});
    var world_part: usize = 0;
    for (list) |s| {
        const size: art.Size = @bitCast(s.size);
        if (size.screen) break;
        world_part += 1;
    }
    // hearts, the stamina bar (box and fill per piece, full at the start), the weapon sign,
    // the empty slot
    try std.testing.expectEqual(list.len - hearts - 6 * art.stamina.pieces - 2, world_part);
    // flat ground sprites first (the player is never behind grass), then standing ones
    var flats: usize = 0;
    while (flats < world_part and is_flat(list[flats])) flats += 1;
    try std.testing.expect(flats > 0);
    for (list[flats..world_part]) |sp| try std.testing.expect(!is_flat(sp));
    for (flats + 1..world_part) |i|
        try std.testing.expect(world_mod.bottom(list[i - 1]) <= world_mod.bottom(list[i]));
}

test "rain falls as drops over the view and splashes on the ground, none when clear" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 427, 180 };
    const cam = camera(focus(&g), view);
    const count = struct {
        fn f(list: []const art.Sprite, c: u32) usize {
            var n: usize = 0;
            for (list) |s| n += @intFromBool(s.cell == c);
            return n;
        }
    }.f;
    g.weather_forced = .{};
    const dry = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(@as(usize, 0), count(dry, art.weather.drop));
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(@as(usize, max_drops), count(wet, art.weather.drop));
    var splashed: usize = 0;
    for (art.weather.splash) |c| splashed += count(wet, c);
    try t.expect(splashed > 20 and splashed < 100);
    for (wet) |s| if (s.cell == art.weather.drop) {
        try t.expect(s.x >= cam[0] - rain_margin and s.x < cam[0] + view[0] + rain_margin);
        try t.expect(is_flat(s));
    };
    // splashes stay on their ground spots when the view moves
    var a: [256]art.Sprite = undefined;
    var b: [256]art.Sprite = undefined;
    const here = a[0..splashes(&a, 1, 50, .{ 300, 300 }, view)];
    const there = b[0..splashes(&b, 1, 50, .{ 307, 296 }, view)];
    var kept: usize = 0;
    for (here) |s| for (there) |o| {
        kept += @intFromBool(s.x == o.x and s.y == o.y and s.cell == o.cell);
    };
    try t.expect(kept + 12 > here.len and kept > 20);
}

test "puddles fill with the wet, leaves fly only in a windy spell" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{};
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 4000, 4000 };
    const cam = [2]f32{ 0, 0 };
    const count = struct {
        fn f(list: []const art.Sprite) usize {
            var n: usize = 0;
            for (list) |s| for (art.weather.puddle) |c| {
                n += @intFromBool(s.cell == c);
            };
            return n;
        }
    }.f;
    const dry = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(@as(usize, 0), count(dry));
    g.wetness = 0.5;
    const some = count(sprites(&buf, &g, cam, view, &.{}, .{}));
    g.wetness = 1;
    const all = count(sprites(&buf, &g, cam, view, &.{}, .{}));
    try t.expect(some > 0 and some < all and all == world_mod.overworld.puddle_pos.len);
    var leaves_seen: usize = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        const c: art.Cell = @bitCast(s.cell);
        leaves_seen += @intFromBool(c.ty == art.weather.leaf_ty and c.tx >= art.weather.leaf[0] and
            c.tx < art.weather.leaf[1] + art.weather.leaf_frames);
    }
    try t.expectEqual(@as(usize, 0), leaves_seen);
    g.weather_forced = .{ .kind = .windy, .strength = 1 };
    leaves_seen = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        const c: art.Cell = @bitCast(s.cell);
        leaves_seen += @intFromBool(c.ty == art.weather.leaf_ty and c.tx >= art.weather.leaf[0] and
            c.tx < art.weather.leaf[1] + art.weather.leaf_frames);
    }
    try t.expectEqual(@as(usize, max_leaves), leaves_seen);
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

test "particles draw with the world, keyed by their ground y, inside the view" {
    var g = Game.init(&world_mod.overworld);
    g.weather_forced = .{};
    g.teleport(24, 30);
    var run: input.Actions = .empty;
    run.insert(.right);
    run.insert(.run);
    for (0..40) |_| g.step(run);
    try std.testing.expect(g.parts.n > 0);
    var buf: [2048]art.Sprite = undefined;
    const view = [2]f32{ 320, 180 };
    const cam = camera(focus(&g), view);
    var drawn: usize = 0;
    for (sprites(&buf, &g, cam, view, &.{}, .{})) |s| {
        const c: art.Cell = @bitCast(s.cell);
        if (c.ty < 6 or c.ty > 9 or @as(art.Size, @bitCast(s.size)).screen) continue;
        drawn += 1;
    }
    try std.testing.expect(drawn > 0);
}

// dots of color `c` on the poise bar's `row` (world px)
fn bar_dots(list: []const art.Sprite, row: f32, c: palette.Color) usize {
    var n: usize = 0;
    for (list) |s| {
        const dot = s.cell == particles.shape_cell(.dot, c, c != .ink);
        n += @intFromBool(dot and s.y + particles.origin[1] == row);
    }
    return n;
}

test "a crab shows its move's frame on its feet, left mirroring right, its death held" {
    const t = std.testing;
    const c = art.crab;
    var g = Game.init(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.crab});
    const r = &g.robots;
    r.state[0] = .guard;
    r.face[0] = .{ -1, 0.5 };
    var sp = robot_sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.spin, 3), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, feet(sp));
    r.state[0] = .flipped;
    var want: art.Cell = @bitCast(art.strip_cell(c.back, g.tick / crab_kick_ticks));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), robot_sprite(&g, 0).cell);
    r.state[0] = .gap;
    r.face[0] = .{ 0.2, -1 };
    sp = robot_sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.clamp.get(.up), @backingInt(c.Clamp.gap)), sp.cell);
    r.state[0] = .down;
    r.face[0] = .{ 0, 1 };
    r.timer[0] = r.row(0).death;
    try t.expectEqual(art.strip_cell(c.death, 0), robot_sprite(&g, 0).cell);
    r.timer[0] = 0;
    try t.expectEqual(art.strip_cell(c.death, c.death.frames - 1), robot_sprite(&g, 0).cell);
}

test "a collie shows its move's frame on its feet; its whistle blinks with the called lamp" {
    const t = std.testing;
    const c = art.collie;
    var g = Game.init(&world_mod.overworld);
    const h = g.world.robot_homes[0];
    g.robots = .init(&.{ h, .{ h[0] + 40, h[1] } }, &.{ .collie, .grazer });
    const r = &g.robots;
    try t.expectEqual(@as(?usize, 0), r.leader(1));
    r.state[0] = .windup;
    r.pick[0] = @backingInt(CollieMove.drive);
    r.face[0] = .{ 1, 0.2 };
    const sp = robot_sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.drive.get(.right), @backingInt(c.Drive.wind)), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, feet(sp));
    r.face[0] = .{ -1, 0.2 };
    try t.expectEqual(art.strip_cell(c.drive.get(.left), 0), robot_sprite(&g, 0).cell);
    // the whistle: lamp lit, dark, lit; the called grazer's hot lamp with it
    r.state[0] = .alert;
    r.face[0] = .{ 0, 1 };
    r.call[1] = robots_mod.call_ticks + 1;
    for ([_]u8{ 0, 1, 0, 1 }, 0..) |want, k| {
        const gone: u16 = @intCast(k * call_blink_ticks);
        r.timer[0] = robots_mod.call_ticks - gone;
        r.call[1] = @intCast(robots_mod.call_ticks + 1 - gone);
        try t.expectEqual(art.strip_cell(c.whistle.get(.down), want), robot_sprite(&g, 0).cell);
        var cell: art.Cell = @bitCast(robot_sprite(&g, 1).cell);
        cell.flip = false;
        try t.expectEqual(want == 0, @as(u32, @bitCast(cell)) == art.robot.windup[0]);
    }
    r.state[0] = .down;
    r.timer[0] = 0;
    try t.expectEqual(art.strip_cell(c.death, c.death.frames - 1), robot_sprite(&g, 0).cell);
}

test "a banger shows its state's frame on its feet: the snow lamp, asleep, the turn, the wreck" {
    const t = std.testing;
    const c = art.banger;
    var g = Game.init(&world_mod.overworld);
    g.robots = .init(g.world.robot_homes[0..1], &.{.banger});
    const r = &g.robots;
    r.state[0] = .hiss;
    r.timer[0] = banger_snow_ticks;
    const sp = robot_sprite(&g, 0);
    try t.expectEqual(art.strip_cell(c.hiss.get(.down), @backingInt(c.Hiss.snow)), sp.cell);
    try t.expectEqual(r.pos[0][1] + 32 - c.feet_up, feet(sp));
    r.state[0] = .brace;
    r.quiet = true;
    const asleep = art.strip_cell(c.bang.get(.down), @backingInt(c.Bang.vent));
    try t.expectEqual(asleep, robot_sprite(&g, 0).cell);
    // the turn from down to left: braced, then the down-right turn mirrored, nearest first
    r.state[0] = .turn;
    const turn = r.row(0).blast.?.turn;
    r.timer[0] = turn;
    const braced = art.strip_cell(c.hiss.get(.down), @backingInt(c.Hiss.braced));
    try t.expectEqual(braced, robot_sprite(&g, 0).cell);
    r.timer[0] = turn / 2;
    var want: art.Cell = @bitCast(art.strip_cell(c.turn_down_right, 1));
    want.flip = true;
    try t.expectEqual(@as(u32, @bitCast(want)), robot_sprite(&g, 0).cell);
    // up to right plays the right-up turn backward
    r.face[0] = .{ 0, -1 };
    r.timer[0] = 1;
    try t.expectEqual(art.strip_cell(c.turn_right_up, 0), robot_sprite(&g, 0).cell);
    r.state[0] = .down;
    r.timer[0] = 0;
    r.face[0] = .{ 0, 1 };
    try t.expectEqual(art.strip_cell(c.death, c.death.frames - 1), robot_sprite(&g, 0).cell);
}

test "a chipped robot shows its poise bar over it, dimming at the end, gone when whole" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.robots.n = 1;
    const p = g.robots.pos[0];
    const view = [2]f32{ 320, 180 };
    const cam = [2]f32{ p[0] - view[0] / 2, p[1] - view[1] / 2 };
    var buf: [2048]art.Sprite = undefined;
    const row = p[1] + robot_top.get(g.robots.kind[0]) - poise_bar_dy;
    try t.expectEqual(0, bar_dots(sprites(&buf, &g, cam, view, &.{}, .{}), row, .ink));
    _ = g.robots.hit(0, .{ p[0] - 20, p[1] }, 0, 1);
    const whole: usize = g.robots.row(0).poise;
    const fill = poise_bar_w * (whole - 1) / whole;
    var list = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(fill, bar_dots(list, row, .sand));
    try t.expectEqual(poise_bar_w - fill, bar_dots(list, row, .ink));
    g.robots.poise_rest[0] = poise_fade_ticks / 2;
    list = sprites(&buf, &g, cam, view, &.{}, .{});
    try t.expectEqual(fill, bar_dots(list, row, .rust));
    g.robots.poise_rest[0] = 0;
    g.robots.poise[0] = g.robots.row(0).poise;
    try t.expectEqual(0, bar_dots(sprites(&buf, &g, cam, view, &.{}, .{}), row, .ink));
}

// robot 0 against a player at `at` from tick 0 until it leaves `until` or 200 ticks pass:
// the crab's sounds by the tick they play
fn crab_heard(r: *robots_mod.Robots, at: [2]f32, until: robots_mod.State) [200]?sfx.Sfx {
    var out: [200]?sfx.Sfx = @splat(null);
    for (&out, 0..) |*o, n| {
        if (n > 0 and r.state[0] == until) break;
        const tick: u32 = @intCast(n);
        o.* = crab_sound(r, 0, r.update(0, at, tick, &world_mod.overworld.solid), tick);
    }
    return out;
}

test "the crab's sounds: a skitter a chase step, the clamp's two clacks, the spin's whirr" {
    const t = std.testing;
    const home = world_mod.overworld.robot_homes[0..1];
    var r: robots_mod.Robots = .init(home, &.{.crab});
    const m = r.middle(0);
    r.state[0] = .chase;
    var heard = crab_heard(&r, .{ m[0] + 60, m[1] }, .windup);
    for (heard[0..24], 0..) |h, n| try t.expectEqual(@as(?sfx.Sfx, switch (n) {
        0, 12 => .crab_skitter,
        6, 18 => .crab_skitter_b,
        else => null,
    }), h);
    r = .init(home, &.{.crab});
    r.state[0] = .chase;
    heard = crab_heard(&r, .{ m[0] + 12, m[1] }, .chase);
    const clamp = robots_mod.creatures.get(.crab).attacks[0];
    const second = clamp.windup + clamp.active + clamp.gap;
    for (heard, 0..) |h, n| {
        var want: ?sfx.Sfx = null;
        if (n == 0) want = Game.robot_sounds.get(.windup);
        if (n == clamp.windup) want = .crab_clack;
        if (n == second) want = .crab_clack_b;
        try t.expectEqual(want, h);
    }
    r = .init(home, &.{.crab});
    r.state[0] = .guard;
    r.timer[0] = 1;
    heard = crab_heard(&r, .{ m[0] + 12, m[1] }, .recover);
    try t.expectEqual(@as(?sfx.Sfx, .crab_whirr), heard[0]);
    for (heard[1..]) |h| try t.expectEqual(@as(?sfx.Sfx, null), h);
}

test "the whirr spans the spin's wind up and turn, the hubcap lands on the death's last frame" {
    const t = std.testing;
    const sounds = @import("sounds");
    const tps: f32 = Game.ticks_per_second;
    const row = robots_mod.creatures.get(.crab);
    const spin = row.guard.?.then;
    try t.expectEqual(@as(f32, @floatFromInt(spin.windup)) / tps, sounds.crab_spin_windup);
    try t.expectEqual(@as(f32, @floatFromInt(spin.active)) / tps, sounds.crab_spin_active);
    const turn: f32 = @floatFromInt(spin.windup + spin.active);
    const whirr: f32 = @floatFromInt(sfx.samples.get(.crab_whirr).len);
    try t.expect(whirr / @import("engine").synth.rate > turn / tps);
    const lands: u16 = @intFromFloat(@round(sounds.crab_cap_lands * tps));
    const last = art.crab.death.frames - 1;
    try t.expectEqual(last, death_frame(row.death, row.death - lands, art.crab.death.frames));
    try t.expect(death_frame(row.death, row.death - lands + 1, art.crab.death.frames) < last);
}
