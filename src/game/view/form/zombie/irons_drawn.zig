//! the zombie's irons on the view: links, iron, its smear and light, the furrow and the holes

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../../Player.zig");
const Irons = @import("../../../system/weapon/Irons.zig");
const number = @import("../../../art/base/number.zig");
const stored = @import("../../../art/base/stored.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_irons = @import("../../../player/form/zombie/irons.zig");
const Layer = @import("../../fight/Layer.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const iron_smear = @import("iron_smear.zig");
const dug = @import("dug.zig");
const laid = @import("laid.zig");
const TellySeen = @import("TellySeen.zig");

const Tables = zombie_pack.Tables;
const Iron = Tables.Of(.iron);
const Links = Irons.Hung.Links;

pub const max_sprites = 1100;
pub const max_ground = 2 * Irons.marks_most;

/// where they meet somebody and what they leave: it stays when he holds something else
pub fn add_marks(sorted: *Sorted, run: *const Irons) void {
    for (&run.marks) |*mark| {
        const frame = mark.at_frame() orelse continue;
        const at = [2]f32{ @floatFromInt(mark.at[0]), @floatFromInt(mark.at[1]) };
        const up: f32 = @floatFromInt(mark.up);
        for (Tables.pieces(frame)) |piece| {
            if (mark.lies()) {
                const drawn = player_form_zombie.placed_piece(dug.piece(piece, at), at, mark.flip);
                sorted.add_ground(cell.flat(drawn));
                continue;
            }
            const raised = [2]f32{ at[0], at[1] - up };
            const drawn = player_form_zombie.placed_piece(piece, raised, mark.flip);
            sorted.add_keyed(cell.unlit(stored.aloft(drawn, mark.up)), at[1] + over_foe);
        }
    }
}

const over_foe = 3;

/// `feet`: where his picture stands on this frame, `key` its row
pub const Seen = struct {
    player: *const Player,
    run: *const Irons,
    feet: [2]f32,
    key: f32,
    cam: [2]f32,
    tick: u64,

    fn frame(self: *const Seen) u32 {
        return @truncate(self.tick / 2);
    }
};

pub fn add_furrow(sorted: *Sorted, run: *const Irons, cam: [2]f32) void {
    const level = run.hung.load.level;
    var layer: Layer = undefined;
    layer.begin(cam);
    var any = false;
    for ([_]bool{ true, false }) |lip| for (&run.furrow.cuts) |*cut| {
        if (!cut.live()) continue;
        any = true;
        const at = [2]f64{ cut.at[0], cut.at[1] };
        const pen = bare_ground.on(layer.lit_pen(), at);
        if (cut.wide < 0) {
            if (!lip) draw_clod(pen, at, cut);
            continue;
        }
        if (lip) draw_lip(pen, at, cut) else draw_cut(pen, at, cut, level);
    };
    if (any) layer.put(sorted, TellySeen.on_ground);
}

const Cut = Irons.Furrow.Cut;

fn age_of(cut: *const Cut) f64 {
    return @floatFromInt(cut.age / 2);
}

// the grass closes it from its thin places
fn closed(at: [2]f64, cut: *const Cut) bool {
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    const grown = number.soft_noise_at(x * 1.6, y * 1.6, 5) * 0.75 +
        number.noise(@intFromFloat(x), @intFromFloat(y), 5) * 0.25;
    return grown < (age_of(cut) - 13) / 29;
}

fn draw_clod(pen: Layer.Pen, at: [2]f64, cut: *const Cut) void {
    const age = age_of(cut);
    if (age >= @as(f64, @floatFromInt(26 + cut.seed % 9))) return;
    const Px = struct { f64, f64, palette.Color };
    const px = [_]Px{
        .{ 0, 0, .rust },  .{ 1, 0, if (cut.seed % 2 == 1) .rust else .wine },
        .{ 0, 1, .wine },  .{ 1, 1, .wine },
        .{ -1, 1, .navy }, .{ 2, 1, .navy },
    };
    const count: usize = if (cut.seed % 3 != 0 and age < 20) px.len else 3;
    for (px[0..count]) |own| {
        pen.put(number.half_even(at[0]) + own[0], number.half_even(at[1]) + own[1], own[2]);
    }
}

// turned earth on its lower lip
fn draw_lip(pen: Layer.Pen, at: [2]f64, cut: *const Cut) void {
    if (closed(at, cut)) return;
    const thin = 0.3;
    if (number.noise(@intFromFloat(number.half_even(at[0])), cut.seed, 3) <= thin) return;
    const down = number.half_even(at[1] + cut.side[1] * cut.wide / 2 + 0.5) + 1;
    pen.put(at[0], down, .rust);
}

fn draw_cut(pen: Layer.Pen, at: [2]f64, cut: *const Cut, level: u2) void {
    if (closed(at, cut)) return;
    const age = age_of(cut);
    const half: i32 = @intFromFloat(number.half_even(cut.wide / 2));
    var across = -half;
    while (across <= half) : (across += 1) {
        const x = number.half_even(at[0] + cut.side[0] * @as(f64, @floatFromInt(across)));
        const y = number.half_even(at[1] + cut.side[1] * @as(f64, @floatFromInt(across)));
        const spots = number.noise(@intFromFloat(x), @intFromFloat(y), 2) > 0.45;
        const glows = cut.hot and across == 0;
        const earth: palette.Color = if (level == 1 and cut.wide < 1.4) .navy else .wine;
        pen.put(x, y, if (glows) glow(level, age, spots) orelse earth else earth);
    }
}

// what a hot iron leaves in it, null: it has gone out
fn glow(level: u2, age: f64, spots: bool) ?palette.Color {
    if (level == 3) {
        if (age >= 13 or !spots) return null;
        return if (age < 7) .snow else .sky;
    }
    if (age >= 12) return null;
    if (age < 4) return .sand;
    return if (age < 8) .orange else .red;
}

/// px his picture is off where he stands between two ticks
fn lag_of(seen: Seen) [2]f64 {
    const sim = fixed.to_float(seen.player.feet_middle());
    return .{ seen.feet[0] - sim[0], seen.feet[1] - sim[1] };
}

pub fn add_irons(sorted: *Sorted, seen: Seen) void {
    if (!seen.run.hung.laid) return;
    const load = &seen.run.hung.load;
    const lag = lag_of(seen);
    // rows of the world against his own
    const row = seen.key - seen.feet[1];
    var ground: Layer = undefined;
    ground.begin(seen.cam);
    // shades: at night the ground is as dark
    const dark = ground.lit_pen();
    for (seen.run.hung.of()) |*chain| add_links(sorted, chain, load.level, lag, row, dark);
    shade_iron(dark, load);
    if (load.level == 3) shine(ground.pen(), load, seen.frame());
    ground.put(sorted, TellySeen.on_ground);
    add_iron(sorted, seen, row);
}

/// where they close on him: the first body wears no irons of its own
pub fn add_cuffs(sorted: *Sorted, seen: Seen) void {
    if (!seen.run.hung.laid or player_form_zombie.body_level(seen.player) > 1) return;
    const feet = [2]f64{ seen.feet[0], seen.feet[1] };
    const held = player_form_zombie_irons.held(seen.player, feet);
    const places = [_][3]f64{ held.wrist, held.ankle };
    for (places[0..Irons.Hung.count(seen.run.hung.load.level)]) |at| {
        const over_him = 0.13;
        add_piece(sorted, .cuff, 1, 0, at, seen.key + over_him);
    }
}

// a picture of the irons laid by its middle, `at` px as seen and up
fn add_piece(
    sorted: *Sorted,
    move: Iron.Move,
    level: u2,
    nth: usize,
    at: [3]f64,
    key: f64,
) void {
    const strip = Iron.strip(move, level, .right);
    const up: f32 = @floatCast(number.half_even(at[2]));
    const spot = [2]f32{
        @floatCast(number.half_even(at[0])),
        @as(f32, @floatCast(number.half_even(at[1]))) - up,
    };
    for (Tables.pieces(&Tables.frames[strip.first + nth])) |piece| {
        const drawn = player_form_zombie.placed_piece(piece, spot, false);
        const high: u8 = @intFromFloat(std.math.clamp(up, 0, 120));
        sorted.add_keyed(stored.aloft(drawn, high), @floatCast(key));
    }
}

fn add_links(
    sorted: *Sorted,
    chain: *const Links,
    level: u2,
    lag: [2]f64,
    row: f64,
    pen: Layer.Pen,
) void {
    const count: usize = chain.links;
    for (chain.points[0..count], chain.points[1 .. count + 1], 0..) |a, b, i| {
        const down = (b[1] - a[1]) * Links.slant - (b[2] - a[2]);
        const degrees = trig.atan2(down, b[0] - a[0]) * 180.0 / std.math.pi;
        const turned: usize = @intFromFloat(number.past(number.half_even(degrees / 15), 24));
        // its first end is in his hand, the last one is not
        const share = 1 - (@as(f64, @floatFromInt(i)) + 0.5) / @as(f64, @floatFromInt(count));
        const at = [3]f64{
            (a[0] + b[0]) / 2 + lag[0] * share,
            (a[1] + b[1]) / 2 * Links.slant + lag[1] * share,
            (a[2] + b[2]) / 2,
        };
        const flat = i % 2 == 1;
        const over: f64 = if (flat) 0.2 else 0;
        add_piece(sorted, if (flat) .flat else .edge, level, turned, at, at[1] + row + over);
        if (!flat and level == 3) continue;
        for (0..2) |j| for (0..4) |k| {
            const x = number.half_even(at[0]) + @as(f64, @floatFromInt(k)) - 2;
            pen.put(x, number.half_even(at[1]) + 1 + @as(f64, @floatFromInt(j)), .navy);
        };
    }
}

const half_high = [3]f64{ 5, 8, 9 };

fn shade_iron(pen: Layer.Pen, load: *const Irons.Hung.Load) void {
    const wides = [3]f64{ 6, 9, 15 };
    const wide = wides[load.level - 1] * (1 - @min(0.45, load.at[2] / 70));
    const middle = [2]f64{ number.half_even(load.at[0]), number.half_even(load.seen_y()) };
    var y: f64 = -4;
    while (y < 6) : (y += 1) {
        var x: f64 = -17;
        while (x < 18) : (x += 1) {
            const across = x / wide;
            const down = (y - 1) / (wide * 0.3 + 1);
            if (across * across + down * down > 1) continue;
            pen.put(middle[0] + x, middle[1] + y, .navy);
        }
    }
}

const passes_every = 88;

// where a dark something is that walks past behind the bars, null: nobody
fn passer(load: *const Irons.Hung.Load, frame: u32, most: f64) ?f64 {
    const at: f64 = @floatFromInt(frame % passes_every);
    if (at <= 30 or at >= 60 or load.heat >= most) return null;
    return (at - 30) * 0.5 - 7;
}

// the light falls out through the bars on the grass, the bars' shadows in it
fn shine(pen: Layer.Pen, load: *const Irons.Hung.Load, frame: u32) void {
    const long = 11 + 2.5 * load.heat + trig.sin(@as(f64, @floatFromInt(frame % 6283)) * 0.1);
    const who = passer(load, frame, 0.7) orelse 99;
    const middle = [2]f64{ number.half_even(load.at[0]), number.half_even(load.seen_y()) };
    var y: f64 = 0;
    while (y < number.half_even(long)) : (y += 1) {
        var x: f64 = -9;
        while (x < 10) : (x += 1) {
            const u = x / (1 + y * 0.07);
            const barred = @min(@abs(u + 4), @abs(u + 1), @abs(u - 2)) < 0.5;
            if (@abs(u) > 5.5 or barred or @abs(u - who) < 2.4) continue;
            const at = [2]f64{ middle[0] + x, middle[1] + y };
            if (y >= long * 0.55 and !pen.kept(@abs(at[0]), @abs(at[1]), 1.3 - y / long)) continue;
            pen.put(at[0], at[1] + 1, if (y < 4 + load.heat * 2) .snow else .sky);
        }
    }
}

const Picture = struct { move: Iron.Move, nth: usize };

fn picture(load: *const Irons.Hung.Load, hand_x: f64, frame: u32) Picture {
    const heats = [_]Iron.Move{ .iron0, .iron1, .iron2, .iron3 };
    const hot: u2 = @trunc(@min(3, load.heat + 0.3));
    switch (load.level) {
        0, 1 => {
            const turned: usize = @intFromFloat(number.past(number.half_even(load.leans / 15), 24));
            // now and then its shackle springs open
            const at = frame % 46;
            const opens = at >= 30 and at < 37 and hot == 0;
            return .{ .move = if (opens) .open else heats[hot], .nth = turned };
        },
        2 => {
            const rocks = 14 * trig.sin(@as(f64, @floatFromInt(frame % 6283)) * 0.07);
            const rolled = number.past(number.half_even((load.roll + rocks) / 10), 36);
            const left: usize = if (hand_x < load.at[0]) 36 else 0;
            return .{ .move = heats[hot], .nth = @as(usize, @intFromFloat(rolled)) + left };
        },
        3 => {
            const leans = std.math.clamp(number.half_even(load.leans / 5), -5, 5);
            const lamp = trig.sin(@as(f64, @floatFromInt(frame % 6283)) * 0.1) > -0.4;
            if (passer(load, frame, 0.7)) |who| if (leans == 0) {
                const at: usize = @intFromFloat(@min(15, number.half_even(who) + 8));
                return .{ .move = .who, .nth = at + if (lamp) @as(usize, 0) else 16 };
            };
            const lit = hot > 0 or lamp;
            return .{
                .move = if (lit) heats[hot] else .dim,
                .nth = @intFromFloat(leans + 5),
            };
        },
    }
}

fn add_iron(sorted: *Sorted, seen: Seen, row: f64) void {
    const load = &seen.run.hung.load;
    const at = [3]f64{ load.at[0], load.seen_y(), load.at[2] };
    const feet = [2]f64{ seen.feet[0], seen.feet[1] };
    // over him the wall goes behind his head
    const beside = 34;
    const goes_behind = load.level == 3 and load.at[2] > 0 and load.behind and
        @abs(at[0] - feet[0]) < beside;
    const y = if (goes_behind) @min(at[1], feet[1] - 1) else at[1];
    const key = y + row;
    if (load.smears) {
        var shape: ZombieShape = undefined;
        shape.clear();
        iron_smear.draw(&shape, &seen.run.trail, .{ at[0], at[1] }, load);
        var layer: Layer = undefined;
        layer.begin(seen.cam);
        laid.lay(&shape, layer.pen(), .{
            @floatCast(number.half_even(at[0])),
            @floatCast(number.half_even(at[1])),
        }, false);
        layer.put(sorted, @floatCast(key - 0.6));
    }
    const hand_x = player_form_zombie_irons.held(seen.player, feet).wrist[0];
    const own = picture(load, hand_x, seen.frame());
    const up = at[2] + half_high[load.level - 1] - 1;
    add_piece(sorted, own.move, load.level, own.nth, .{ at[0], at[1], up }, key - 0.3);
}

test "irons drawn: every frame of every sheet keeps to its pieces, each picture is there" {
    const t = std.testing;
    for (std.enums.values(Irons.Fx.Move)) |move| for (1..zombie_pack.levels + 1) |level| {
        const strip = Irons.Fx.strip(move, @intCast(level), .right);
        for (0..strip.count) |nth| {
            try t.expect(Tables.pieces(&Tables.frames[strip.first + nth]).len <= 2);
        }
    };
    var load: Irons.Hung.Load = .{};
    for (1..zombie_pack.levels + 1) |level| for (0..4) |hot| for (0..200) |frame| {
        load.level = @intCast(level);
        load.heat = @floatFromInt(hot);
        load.leans = @as(f64, @floatFromInt(frame)) * 3.7 - 300;
        load.roll = load.leans * 2;
        const own = picture(&load, if (frame % 2 == 0) -5 else 5, @intCast(frame));
        try t.expect(own.nth < Iron.strip(own.move, load.level, .right).count);
    };
}
