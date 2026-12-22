//! the arm's state, three ways to fill it: a wheel cuts wind up, heat handed on, clinging scrap

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const form_saber = @import("../saber.zig");
const cannon = @import("../cannon.zig");
const open = @import("../cannon/open.zig");
const cannon_shot = @import("../cannon/shot.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

const float = form_fx.float;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Pose = cyborg_ideas.Pose;
const Blow = cyborg_ideas.Blow;
const since = cyborg_ideas.since;

// two cuts, a dash past the crab, the swap, a tap of the cannon: the same in all three
const start = 18;
const keys = cyborg_ideas.walk("walk", 2) ++ cyborg_ideas.cut("chop") ++
    cyborg_ideas.cut("thrust") ++
    cyborg_ideas.dash("dash", 58) ++ [_]Key{
    .{ .move = "idle", .hold = 9 },
    .{ .move = "cannon", .frame = 1, .hold = 3 },
    .{ .move = "cannon", .frame = 2, .hold = 4 },
    .{ .move = "cannon", .frame = 3, .hold = 5, .go = -2 },
    .{ .move = "cannon", .frame = 4, .hold = 5 },
    .{ .move = "cannon", .frame = 5, .hold = 5 },
    .{ .move = "cannon", .frame = 7, .hold = 4 },
} ++ cyborg_ideas.stand("idle", 4);

const chop_hit = cyborg_ideas.start_of(&keys, 2) + cyborg_ideas.strike;
const stab_hit = cyborg_ideas.start_of(&keys, 6) + cyborg_ideas.strike + 2;
const swap_at = cyborg_ideas.start_of(&keys, 14);
const fire_at = cyborg_ideas.start_of(&keys, 16);
const near_x = 60;
const far_x = 152;

const cuts = [_]Blow{ .{ .at = chop_hit, .push = 2 }, .{ .at = stab_hit, .push = 5 } };

fn beam_grown(t: usize) f64 {
    if (t < 2) return 0;
    if (t < swap_at) return 1;
    return @max(0, 1 - float(t - swap_at + 1) / 4);
}

fn muzzle(cast: Cast, poses: []const Pose) [2]f64 {
    const at = cast.mark("fist", poses[fire_at]);
    return .{ at[0] + 4, at[1] - 1 };
}

const hub_rows = Canvas.rows(&.{ ".kkk.", "ksssk", "kswsk", "ksssk", ".kkk." });
const notch_path = [8][2]f64{
    .{ 0, -1 }, .{ 1, -1 }, .{ 1, 0 },  .{ 1, 1 },
    .{ 0, 1 },  .{ -1, 1 }, .{ -1, 0 }, .{ -1, -1 },
};
// strip frames a step of the notch takes, by level
const step_frames = [_]f64{ 0, 4, 3, 2, 1.5, 1 };

/// the hub in the shoulder plate, a notch stepping round it, and the fins it opens
pub fn hub(c: Canvas, at: [2]f64, level: usize, turned: f64) void {
    const x = at[0] - 1;
    const y = at[1];
    const ramp = cannon.ramps[@max(level, 1) - 1];
    // fins behind the shoulder, one more a level, each over its lit gap
    for (0..level) |p| {
        const high = y - 5 + float(p) * 3;
        const long = 3 + float(level) - @abs(float(p) - 1);
        const tip = x - 4 - long;
        c.line(tip - 1, high - 2, x - 3, high, &.{.ink});
        c.line(tip, high - 1, x - 3, high + 1, &.{.pink});
        c.put(tip, high - 1, .sand);
        c.line(tip + 1, high, x - 3, high + 2, &.{ramp[2]});
    }
    form_fx.stamp(c, hub_rows, x + 0.5, y + 0.5, 1);
    const step: usize = @intFromFloat(@mod(@floor(turned), 8));
    const notch = notch_path[step];
    if (level > 0) {
        for (notch_path) |ring| c.put(x + ring[0], y + ring[1], ramp[1]);
        c.put(x, y, ramp[2]);
        const tail = notch_path[(step + 7) % 8];
        c.put(x + tail[0], y + tail[1], ramp[2]);
    }
    c.put(x + notch[0], y + notch[1], if (level > 0) .snow else .rust);
}

pub fn turning(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const from = muzzle(cast, &poses);
    var turned: f64 = 0;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const level: usize = switch (t) {
            chop_hit...stab_hit - 1 => 2,
            stab_hit...fire_at - 1 => 3,
            else => 0,
        };
        if (level > 0) turned += 1 / step_frames[level];
        // thrown out whole, the wheel runs down in slower and slower clacks
        if (since(t, fire_at)) |age| if (age < 24) {
            turned += 0.5 * (1 - float(age) / 24);
        };
        _ = try cyborg_ideas.crab(c, cast, t, near_x, &cuts);
        const hit = hit_frame(3, far_x - 10 - from[0]);
        _ = try cyborg_ideas.crab(c, cast, t, far_x, &.{.{ .at = hit, .push = 12 }});
        cyborg_ideas.trail(c, cast, &poses, t);
        cyborg_ideas.body(c, cast, pose, null);
        hub(c, cast.mark("paul", pose), level, turned);
        try blade(c, cast, pose, t);
        sparks(c, cast, &poses, t);
        shoot(c, 3, t, from, hit);
    }
}

fn blade(c: Canvas, cast: Cast, pose: Pose, t: usize) !void {
    if (beam_grown(t) > 0) try cyborg_ideas.saber(c, cast, pose, beam_grown(t), .{ .level = 0 });
}

fn sparks(c: Canvas, cast: Cast, poses: []const Pose, t: usize) void {
    for (cuts) |blow| if (since(t, blow.at)) |age| {
        const at = cyborg_ideas.tip(cast, poses[blow.at], .{ .level = 0 });
        if (age < 8) form_saber.spark(c, 0, age / 2, at[0], at[1] - 2);
    };
}

const open_frames = 4;

// the settled shot was judged at 50 ms a frame, these strips run at 33
pub fn flown(level: usize, age: usize) f64 {
    return cannon.travel(level - 1, float(age) * 2 / 3);
}

/// the frame a tap fired at `fire_at` has flown `far`
fn hit_frame(level: usize, far: f64) usize {
    return fire_at + open_frames + frames_to(level, far);
}

pub fn frames_to(level: usize, far: f64) usize {
    var age: usize = 0;
    while (flown(level, age) < far and age < 60) age += 1;
    return age;
}

fn shoot(c: Canvas, level: usize, t: usize, from: [2]f64, hit: usize) void {
    const age = since(t, fire_at) orelse return;
    if (age < open_frames) return open.frame(c, level, age * 2 / 3, from[0], from[1], t);
    if (t >= hit) return cannon_shot.end(c, level, (t - hit) * 2 / 3, far_x - 8, from[1]);
    const flying = age - open_frames;
    const x = from[0] + flown(level, flying);
    const v = if (flying > 0) flown(level, flying) - flown(level, flying - 1) else 0;
    cannon_shot.fly(c, level, flying, x, from[1], v * 1.5);
}

// the blue beam's colours once the arm runs hot
const hot = [2][3]palette.Color{ .{ .red, .orange, .sand }, .{ .wine, .red, .orange } };

/// each weapon leaves the arm hot: the blade glows, the next weapon takes the heat, it vents
pub fn heat(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const from = muzzle(cast, &poses);
    const hit = hit_frame(1, far_x - 10 - from[0]);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const warm = @as(usize, @intFromBool(t >= chop_hit)) + @intFromBool(t >= stab_hit);
        const gone = since(t, fire_at + 6);
        _ = try cyborg_ideas.crab(c, cast, t, near_x, &cuts);
        _ = try cyborg_ideas.crab(c, cast, t, far_x, &.{.{ .at = hit, .push = 7 }});
        cyborg_ideas.trail(c, cast, &poses, t);
        const fist = cast.mark("fist", pose);
        const glows = warm > 0 and gone == null;
        cyborg_ideas.body(c, cast, pose, if (glows) .{
            .ramp = &.{ .wine, .red, .orange, .sand },
            .shift = warm - 1,
            .x = fist[0],
            .y = fist[1],
            .radius = 3 + 2 * float(warm),
        } else null);
        const before = try cast.env.arena.dupe(u8, c.px);
        try blade(c, cast, pose, t);
        if (warm > 0) recolor(c, before, hot[2 - warm]);
        sparks(c, cast, &poses, t);
        if (glows) vent(c, fist, t, warm);
        if (since(t, fire_at)) |age| vent(c, .{ fist[0] - 4, fist[1] - 2 }, age, 3 -| age / 8);
        burning(c, t, from, hit);
    }
}

fn recolor(c: Canvas, before: []const u8, colors: [3]palette.Color) void {
    for (c.px, before) |*index, was| {
        if (index.* == was) continue;
        const color: palette.Color = @fromBackingInt(@as(u4, @intCast(index.*)));
        const now: palette.Color = switch (color) {
            .blue, .navy => colors[0],
            .sky => colors[1],
            .snow => colors[2],
            .clear, .ink, .wine, .rust, .red, .orange, .sand, .peach => color,
            .pink, .purple, .green, .lime => color,
        };
        index.* = @backingInt(now);
    }
}

/// steam off the arm, rising and lying back
fn vent(c: Canvas, at: [2]f64, t: usize, thick: usize) void {
    for (0..thick * 2) |k| {
        const life = (t + k * 4) % 13;
        const up = float(life);
        const x = at[0] - 11 - up * 0.7 + form_fx.noise(k, t / 13) * 4;
        const r = 0.8 + 0.12 * up;
        const color: palette.Color = if (life < 6) .snow else .sky;
        form_fx.ragged(c, x, at[1] - 3 - up * 1.1, r, 0.4, color, k + t / 3, 1 - up / 16);
    }
}

fn burning(c: Canvas, t: usize, from: [2]f64, hit: usize) void {
    const age = since(t, fire_at) orelse return;
    if (age < open_frames) return open.frame(c, 1, age / 2, from[0], from[1], t);
    if (since(t, hit)) |gone| {
        cannon_shot.end(c, 1, gone / 2, far_x - 8, from[1]);
        if (gone < 26) flames(c, far_x + 6, t, 1 - float(gone) / 30);
        return;
    }
    const flying = age - open_frames;
    open.comet(c, from[0] + flown(1, flying), from[1], flying, 0.8, @min(16, 4 + float(flying)));
}

fn flames(c: Canvas, x: f64, t: usize, strength: f64) void {
    for (0..9) |k| {
        const high = @round(8 * strength * form_fx.noise(k, t / 2));
        const at = x - 9 + float(k) * 2;
        var up: f64 = 0;
        while (up <= high) : (up += 1) {
            const height: usize = @intFromFloat(up);
            const color: palette.Color = switch (height) {
                0, 1 => .sand,
                2...4 => .orange,
                else => .red,
            };
            c.put(at + form_fx.noise(t / 2, k) - 0.5, form_fx.ground - 5 - up, color);
        }
    }
}

const piece_rows = [_][]const []const u8{
    Canvas.rows(&.{ ".kkkk", "kWWyk", "kWybk", "kybk.", ".kk.." }),
    Canvas.rows(&.{ "kkkkk.", "kWWyyk", "kyybbk", ".kkkk." }),
    Canvas.rows(&.{ ".kkk.", "kWWyk", "kWybk", ".kybk", "..kk." }),
};
const Piece = struct { born: usize, throw: [2]f64, seat: [2]f64 };
const pieces = [5]Piece{
    .{ .born = chop_hit, .throw = .{ 6, -16 }, .seat = .{ -4, -4 } },
    .{ .born = chop_hit, .throw = .{ -4, -20 }, .seat = .{ 1, 3 } },
    .{ .born = stab_hit, .throw = .{ 10, -18 }, .seat = .{ 4, -2 } },
    .{ .born = stab_hit, .throw = .{ 2, -24 }, .seat = .{ -1, -6 } },
    .{ .born = stab_hit, .throw = .{ -8, -14 }, .seat = .{ 5, 3 } },
};
const thrown = 7;
const drawn_in = 9;

/// scrap of the wrecked crab flies to the arm and clings; the cannon fires all of it
pub fn scrap(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(start, &keys);
    const from = muzzle(cast, &poses);
    const hits = [_]Blow{
        .{ .at = fire_at + 9, .push = 4 },
        .{ .at = fire_at + 11, .push = 4 },
        .{ .at = fire_at + 13, .push = 4 },
    };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        _ = try cyborg_ideas.crab(c, cast, t, near_x, &cuts);
        _ = try cyborg_ideas.crab(c, cast, t, far_x, &hits);
        cyborg_ideas.trail(c, cast, &poses, t);
        cyborg_ideas.body(c, cast, pose, null);
        try blade(c, cast, pose, t);
        sparks(c, cast, &poses, t);
        const fist = cast.mark("fist", pose);
        for (pieces, 0..) |piece, k| if (since(t, piece.born)) |age| {
            const rows = piece_rows[k % piece_rows.len];
            const at = piece_at(piece, age, fist);
            if (t < fire_at) form_fx.stamp(c, rows, at[0], at[1], 1);
        };
        const age = since(t, fire_at) orelse continue;
        if (age < 3) open.frame(c, 1, age / 2, from[0], from[1], t);
        shrapnel(c, from, age);
        for (hits, 0..) |blow, k| if (since(t, blow.at)) |gone| {
            const at = [2]f64{ far_x - 6 + float(k) * 4, 48 - float(k) * 4 };
            if (gone < 8) form_saber.spark(c, 1, gone / 2, at[0], at[1]);
        };
    }
}

fn piece_at(piece: Piece, age: usize, fist: [2]f64) [2]f64 {
    const seat = [2]f64{ fist[0] + piece.seat[0], fist[1] + piece.seat[1] };
    const high = [2]f64{ near_x + piece.throw[0], form_fx.ground - 8 + piece.throw[1] };
    if (age < thrown) {
        const u = 1 - std.math.pow(f64, 1 - float(age) / thrown, 2);
        return .{ near_x + piece.throw[0] * u, form_fx.ground - 8 + piece.throw[1] * u };
    }
    const u = @min(1, float(age - thrown) / drawn_in);
    const pull = u * u;
    return .{ high[0] + (seat[0] - high[0]) * pull, high[1] + (seat[1] - high[1]) * pull };
}

fn shrapnel(c: Canvas, from: [2]f64, age: usize) void {
    for (0..pieces.len) |k| {
        const spread = float(k) - 2;
        const far = float(age) * (4.4 + 0.5 * form_fx.noise(k, 3));
        const x = from[0] + far;
        const y = from[1] + spread * (1 + far * 0.09);
        if (far > 46 and k != 0 and k != 4) continue;
        if (y > form_fx.ground or far > 80) continue;
        c.line(x - 7, y - spread * 0.5, x - 3, y, &.{.sand});
        form_fx.stamp(c, piece_rows[(k + age / 2) % piece_rows.len], x, y, 1);
    }
}
