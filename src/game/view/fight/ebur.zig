//! Ebur as drawn: the bow in the body's frames, alone over the drawn roll; the draw's star

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const palette = @import("palette");
const FightSeen = @import("Seen.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const art_player = @import("../../art/player.zig");
const art_fx = @import("../../art/fx.zig");
const class = @import("../../fight/class.zig");
const game_fx_particle = @import("../../fx/particle.zig");
const Ebur = @import("../../system/weapon/Ebur.zig");
const key_bias = @import("../key_bias.zig");
const player_look = @import("../../player/look.zig");
const Player = @import("../../Player.zig");
const fight_weapon_ebur = @import("../../fight/weapon/ebur.zig");
const wield = @import("../../player/wield.zig");
const Cutout = @import("../../art/weapon/Cutout.zig");
const weapon_ebur_high = @import("../../art/weapon/ebur/high.zig");
const Layer = @import("Layer.zig");
const fight_ebur_high = @import("ebur/high.zig");

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    fight_ebur_high.add(sorted, seen);
}

/// the bow over the rolling body (behind it from the back: the key), lit from level 2; the
/// draw's star on the arrow's tip
pub fn hand(sorted: *Sorted, seen: FightSeen, figure: layout.Sprite, key: f32) bool {
    add_star(sorted, seen.player, figure, key);
    tipped_up(sorted, seen, figure, key);
    const bow = rolled(seen.player, figure) orelse return true;
    sorted.add_keyed(bow, key);
    if (seen.player.gain > 0) sorted.add_keyed(player_look.lit(bow), key + key_bias.lit);
    return true;
}

const feet = [2]f32{ 8, 30 };
// his arm's start, px off the grip
const shoulder = [2]i32{ -6, 9 };

// the second light from a side: the bow and his arm up to it, both behind him
fn tipped_up(sorted: *Sorted, seen: FightSeen, figure: layout.Sprite, key: f32) void {
    const player = seen.player;
    if (player.grip != null or player.flinching()) return;
    const shown = wield.shown(player) orelse return;
    const tip = fight_weapon_ebur.tip(player.mode_ticks) orelse return;
    const level = player.gain;
    var held: Cutout = undefined;
    held.begin();
    weapon_ebur_high.bow(&held, level, tip);
    var reaching: Cutout = undefined;
    reaching.begin();
    weapon_ebur_high.arm(&reaching, shoulder);
    reaching.outline();

    var layer: Layer = undefined;
    layer.begin(seen.cam);
    // the vein and the bow of light shine by night, his arm never
    const shines: []const palette.Color = switch (level) {
        0 => &.{},
        1 => &.{ .orange, .sand },
        2, 3 => &.{ .snow, .sand },
    };
    const coat = player_look.reach(player).hand;
    const grip = [2]f64{
        @round(figure.x) + feet[0] + shown.hand[0] + @as(f64, @floatFromInt(coat[0])),
        @round(figure.y) + feet[1] + shown.hand[1] + @as(f64, @floatFromInt(coat[1])),
    };
    const mirror: ?f64 = if (player.dir == .left) @round(figure.x) + feet[0] - 0.5 else null;
    var pen = layer.pen().in_light(shines);
    pen.mirror = mirror;
    held.stamp(pen, grip);
    var sleeve = layer.lit_pen();
    sleeve.mirror = mirror;
    reaching.stamp(sleeve, grip);
    // the key he gives it lies behind him only while he winds up
    const in_front = player.swing_phase() != 0;
    const back = if (in_front) key_bias.sword_behind - key_bias.sword_front else 0;
    layer.put(sorted, key + back);
}

// the draw's look (kb/design/weapons.txt Ebur, the user 2026-12-20): a dot from `dot_from` ticks
// of the draw, a plus from `plus_from`, at full the star through the perfect release's window,
// then a steady point; level 3 swells from `swell_from`, pops, then twinkles; motes spiral in
// all the draw and burst out once at full; level 2 drips embers once full, level 3 sheds sparks;
// the ticks count from the heavy's press, its wind up in (Player.mode_ticks, Ebur.drawn)
const dot_from = 15;
const plus_from = 30;
const swell_from = 38;
const full = class.by_weapon.getPtrConst(.ebur).charge.full;

// the star cells of levels 1 and 2 (four a level), then level 3's
const Plain = enum(u8) { dot, plus, flash, flash_small };
const Bright = enum(u8) { dot, plus, swell, pop1, pop2, pop3, pop4, twinkle };
const plain_steps: u32 = std.enums.values(Plain).len;
const bright_first = 2 * plain_steps;
const flash_ticks = 2;
const pop_ticks = 2;
const twinkle_ticks = 4;

fn star_frame(gain: u2, drawn: u32) ?u32 {
    if (drawn < dot_from) return null;
    const since = drawn -| full;
    const window = drawn >= full and since < Ebur.perfect_ticks;
    if (gain < 2) {
        const step: Plain = step: {
            if (drawn < plus_from) break :step .dot;
            if (!window) break :step .plus;
            if (since / flash_ticks % 2 == 0) break :step .flash;
            break :step .flash_small;
        };
        return @as(u32, gain) * plain_steps + @backingInt(step);
    }
    const step: Bright = step: {
        if (drawn < plus_from) break :step .dot;
        if (drawn < swell_from) break :step .plus;
        if (drawn < full) break :step .swell;
        const pop = @backingInt(Bright.pop1) + since / pop_ticks;
        if (window) break :step @fromBackingInt(@intCast(pop));
        if (since / twinkle_ticks % 2 == 0) break :step .swell;
        break :step .twinkle;
    };
    return bright_first + @backingInt(step);
}

// per level: the motes, their trails, the burst's every other dot at level 3
const mote_count = [3]u32{ 4, 6, 8 };
const mote_color = [3]palette.Color{ .sand, .orange, .snow };
const trail_color = [3]palette.Color{ .peach, .red, .sand };
const burst_other = [3]palette.Color{ .sand, .orange, .sand };
const mote_life = 16;
const mote_reach = 14;
const mote_spin = 0.15;
const trail_lag = 0.4;
const burst_from = 3;
const burst_speed = 1.6;
const burst_extra = 4;
const embers = 3;
const ember_period = 15;
const ember_apart = 5;
const ember_hot = 6;
const spark_hot = 8;
const spark_turn = 2.1;
const spark_spin = 0.1;
const most_motes = mote_count[2];
const most_burst = most_motes + burst_extra;
/// the most the draw adds a frame: the motes and their trails, the star, the embers (the burst
/// fewer than the motes)
const max_star = 2 * most_motes + 1 + embers;
// the bow tipped up and his arm, a px a sprite at the worst
const max_tipped: usize = 260;
/// the star or the tipped bow, and all that is in the sky and in the ground
pub const max_sprites: usize = fight_ebur_high.max_sprites + @max(@as(usize, max_star), max_tipped);

comptime {
    if (most_burst > 2 * most_motes) @compileError("the burst outgrows the room");
}

// px off the star, rounded as the approved mockup: cutting toward zero leaned every ring off it
const Mote = struct { at: @Vector(2, i8), trail: @Vector(2, i8) };

fn offset(x: f32, y: f32) @Vector(2, i8) {
    return .{ @intFromFloat(@floor(x + 0.5)), @intFromFloat(@floor(y + 0.5)) };
}

// a level's mote `n` at the draw's tick mod `mote_life`, null once it has vanished in the star
const motes = table: {
    @setEvalBranchQuota(100_000);
    var out: [3][most_motes][mote_life]?Mote = undefined;
    for (mote_count, 0..) |count, gain| for (0..count) |n| for (0..mote_life) |tick| {
        const age: f32 = @floatFromInt((tick + n * mote_life / count) % mote_life);
        const r = mote_reach * (1 - age / mote_life) + 1;
        const turn = @as(f32, @floatFromInt(n)) * std.math.tau / @as(f32, @floatFromInt(count));
        const a = turn + age * mote_spin;
        const lag = a - trail_lag;
        out[gain][n][tick] = if (r < 2) null else .{
            .at = offset(@cos(a) * r, @sin(a) * r),
            .trail = offset(@cos(a) * r - @cos(lag), @sin(a) * r - @sin(lag)),
        };
    };
    break :table out;
};

// a level's burst dot `n` the window's tick `since`
const burst = table: {
    @setEvalBranchQuota(100_000);
    var out: [3][Ebur.perfect_ticks][most_burst]@Vector(2, i8) = undefined;
    for (mote_count, 0..) |count, gain| for (0..Ebur.perfect_ticks) |since| {
        const r = burst_from + @as(f32, @floatFromInt(since)) * burst_speed;
        const dots = count + burst_extra;
        for (0..dots) |n| {
            const a = @as(f32, @floatFromInt(n)) * std.math.tau / @as(f32, @floatFromInt(dots));
            out[gain][since][n] = offset(@cos(a) * r, @sin(a) * r);
        }
    };
    break :table out;
};

// level 3's spark `n` the tick `since` full, up to the draw going off by itself
const held_most = class.by_weapon.getPtrConst(.ebur).charge.max - full;
const sparks = table: {
    @setEvalBranchQuota(100_000);
    var out: [held_most][embers]@Vector(2, i8) = undefined;
    for (0..held_most) |since| for (0..embers) |n| {
        const age: f32 = @floatFromInt((since + ember_apart * n) % ember_period);
        const turn = @as(f32, @floatFromInt(n)) * spark_turn;
        const a = turn + @as(f32, @floatFromInt(since + full)) * spark_spin;
        const r = 2 + age / 2;
        out[since][n] = offset(@cos(a) * r, @sin(a) * r);
    };
    break :table out;
};

fn add_star(sorted: *Sorted, player: *const Player, figure: layout.Sprite, key: f32) void {
    const drawing = player.mode == .attack and player.move == .charge and !player.flinching();
    if (!drawing) return;
    const drawn = player.mode_ticks;
    const gain = @min(player.gain, 2);
    const at = star_middle(player, figure);

    add_motes(sorted, at, gain, drawn, key);
    if (star_frame(gain, drawn)) |frame| {
        const middle: f32 = art_fx.ebur_star_middle;
        const sheet_cell = art_fx.ebur_star.cell(frame);
        const size = art_fx.ebur_star.w;
        sorted.add_keyed(cell.sprite(at[0] - middle, at[1] - middle, sheet_cell, size, size), key);
    }
    add_embers(sorted, at, gain, drawn, key);
}

// the star's middle on screen: the drawn body cell's corner and the spot of its frame
fn star_middle(player: *const Player, figure: layout.Sprite) @Vector(2, f32) {
    const body = player_look.on_sheet(player, figure);
    const spot = art_player.ebur.star_at.get(player_look.shown_dir(player));
    const frame = player_look.frame(player) % spot.y.len;
    const x: f32 = @floatFromInt(spot.x);
    const y: f32 = @floatFromInt(spot.y[frame]);
    return .{ body.x + x, body.y + y };
}

// motes spiral in from a ring and vanish in the star while the draw builds; at full they burst
// out of it once as a ring
fn add_motes(sorted: *Sorted, at: @Vector(2, f32), gain: u2, drawn: u32, key: f32) void {
    const count = mote_count[gain];
    if (drawn < full) {
        for (motes[gain][0..count]) |mote| if (mote[drawn % mote_life]) |seen| {
            add_dot(sorted, at, seen.trail, trail_color[gain], key);
            add_dot(sorted, at, seen.at, mote_color[gain], key);
        };
        return;
    }
    const since = drawn - full;
    if (since >= Ebur.perfect_ticks) return;
    for (burst[gain][since][0 .. count + burst_extra], 0..) |dot, n| {
        const color = if (n % 2 == 1) burst_other[gain] else mote_color[gain];
        add_dot(sorted, at, dot, color, key);
    }
}

// once full, level 2 drips embers off the head, level 3 sheds sparks around the star
fn add_embers(sorted: *Sorted, at: @Vector(2, f32), gain: u2, drawn: u32, key: f32) void {
    if (gain == 0 or drawn < full) return;
    const since = drawn - full;
    for (0..embers) |n| {
        const age = (since + ember_apart * n) % ember_period;
        if (gain == 1) {
            const color: palette.Color = if (age < ember_hot) .orange else .red;
            const drip = @Vector(2, i8){ @as(i8, @intCast(n)) - 1, @intCast(2 + age / 2) };
            add_dot(sorted, at, drip, color, key);
            continue;
        }
        if (since >= held_most) return;
        const color: palette.Color = if (age < spark_hot) .snow else .sand;
        add_dot(sorted, at, sparks[since][n], color, key);
    }
}

fn add_dot(
    sorted: *Sorted,
    star: @Vector(2, f32),
    off: @Vector(2, i8),
    color: palette.Color,
    key: f32,
) void {
    const at = star + @as(@Vector(2, f32), @floatFromInt(off)) - game_fx_particle.origin;
    const dot = game_fx_particle.shape_cell(.dot, color, true);
    sorted.add_keyed(cell.sprite(at[0], at[1], dot, 1, 1), key);
}

// the roll's bow cell, its middle on the figure's
fn rolled(player: *const Player, figure: layout.Sprite) ?layout.Sprite {
    if (player.mode != .roll or player.grip != null or player.flinching()) return null;
    const dir = player.dir;
    const strip = art_player.ebur.leveled(art_player.ebur.roll_bow.get(dir), player.gain);
    const size: layout.Size = @bitCast(figure.size);
    const overhang = @as(f32, @floatFromInt(@as(i32, strip.w) - size.w)) * layout.tile_px / 2;
    const at = strip.cell(player_look.frame(player));
    return cell.sprite(figure.x - overhang, figure.y, at, strip.w, strip.h);
}

test "the roll's bow sits on the rolling body's middle, a frame per body frame, per level" {
    var player = Player.init(fixed.from_px(.{ 37, 52 }));
    player.set_mode(.roll);
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        player.dir = dir;
        player.gain = 2;
        const figure = player_look.sprite_at(&player, 1);
        const body = player_look.on_sheet(&player, figure);
        const bow = rolled(&player, figure).?;
        const body_size: layout.Size = @bitCast(body.size);
        const bow_size: layout.Size = @bitCast(bow.size);
        const body_middle = body.x + @as(f32, @floatFromInt(body_size.w)) * layout.tile_px / 2;
        const bow_middle = bow.x + @as(f32, @floatFromInt(bow_size.w)) * layout.tile_px / 2;
        try std.testing.expectEqual(body_middle, bow_middle);
        const strip = art_player.ebur.leveled(art_player.ebur.roll_bow.get(dir), 2);
        try std.testing.expectEqual(strip.cell(player_look.frame(&player)), bow.cell);
    }
    player.set_mode(.idle);
    try std.testing.expectEqual(null, rolled(&player, player_look.sprite_at(&player, 1)));
}

test "the draw's star: a dot, a plus, through the perfect window the flash or the pop, then held" {
    const window_end = full + Ebur.perfect_ticks;
    try std.testing.expectEqual(null, star_frame(0, dot_from - 1));
    for (0..2) |level| {
        const gain: u2 = @intCast(level);
        const first = @as(u32, gain) * plain_steps;
        try std.testing.expectEqual(first + @backingInt(Plain.dot), star_frame(gain, dot_from));
        try std.testing.expectEqual(first + @backingInt(Plain.plus), star_frame(gain, full - 1));
        try std.testing.expectEqual(first + @backingInt(Plain.flash), star_frame(gain, full));
        const small = first + @backingInt(Plain.flash_small);
        try std.testing.expectEqual(small, star_frame(gain, full + flash_ticks));
        try std.testing.expectEqual(first + @backingInt(Plain.plus), star_frame(gain, window_end));
    }
    const bright = struct {
        fn at(step: Bright) ?u32 {
            return bright_first + @backingInt(step);
        }
    };
    try std.testing.expectEqual(bright.at(.plus), star_frame(2, swell_from - 1));
    try std.testing.expectEqual(bright.at(.swell), star_frame(2, full - 1));
    try std.testing.expectEqual(bright.at(.pop1), star_frame(2, full));
    try std.testing.expectEqual(bright.at(.pop4), star_frame(2, window_end - 1));
    try std.testing.expectEqual(bright.at(.swell), star_frame(2, window_end));
    try std.testing.expectEqual(bright.at(.twinkle), star_frame(2, full + twinkle_ticks * 3));
    try std.testing.expect(star_frame(2, window_end - 1).? < art_fx.ebur_star.frames);
}

test "the draw's star sits a px past the arrow's head, the motes and embers in the room" {
    var player = Player.init(fixed.from_px(.{ 37, 52 }));
    player.weapon = .ebur;
    player.mode = .attack;
    player.move = .charge;
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    for (std.enums.values(SheetStrip.Dir)) |dir| for (0..3) |level| {
        player.dir = dir;
        player.gain = @intCast(level);
        for (0..full + 3 * Ebur.perfect_ticks) |tick| {
            player.mode_ticks = @intCast(tick);
            var sorted = buffers.sorted();
            const figure = player_look.sprite_at(&player, 1);
            add_star(&sorted, &player, figure, 0);
            try std.testing.expect(sorted.n < max_sprites);
            const frame = star_frame(player.gain, player.mode_ticks) orelse continue;
            const body = player_look.on_sheet(&player, figure);
            const spot = art_player.ebur.star_at.get(dir);
            const y = spot.y[player_look.frame(&player)];
            const star = for (sorted.items[0..sorted.n]) |item| {
                if (item.s.cell == art_fx.ebur_star.cell(frame)) break item.s;
            } else return error.NoStar;
            const middle: f32 = art_fx.ebur_star_middle;
            try std.testing.expectEqual(body.x + @as(f32, @floatFromInt(spot.x)), star.x + middle);
            try std.testing.expectEqual(body.y + @as(f32, @floatFromInt(y)), star.y + middle);
        }
    };
    player.move = .heavy;
    var sorted = buffers.sorted();
    add_star(&sorted, &player, player_look.sprite_at(&player, 1), 0);
    try std.testing.expectEqual(0, sorted.n);
}
