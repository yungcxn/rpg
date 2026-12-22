//! the saber's heavy, three ways: ghosts of his dashes cut along, the charged lance, the drag

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const form_saber = @import("../saber.zig");
const slash = @import("../slash.zig");
const charge = @import("../cannon/charge.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

const float = form_fx.float;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Pose = cyborg_ideas.Pose;
const Blow = cyborg_ideas.Blow;
const since = cyborg_ideas.since;

const red: cyborg_ideas.Smear = .{ .level = 1 };

const ghost_keys = cyborg_ideas.stand("idle", 1) ++ cyborg_ideas.dash("dash", 46) ++
    [_]Key{.{ .move = "idle", .hold = 6 }} ++ cyborg_ideas.dash("dash", 46) ++
    [_]Key{.{ .move = "chop", .frame = 0, .hold = 12 }} ++ cyborg_ideas.cut("chop") ++
    cyborg_ideas.stand("idle", 4);
const ghost_from = 24;
const ghost_seats = [2]f64{ 70, 24 };
const heavy_at = cyborg_ideas.start_of(&ghost_keys, 11) + cyborg_ideas.strike;
// the ghosts strike after him one by one, the nearest first
const ghost_gap = 5;

pub fn ghosts(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(ghost_from, &ghost_keys);
    const left = [2]usize{
        cyborg_ideas.start_of(&ghost_keys, 7),
        cyborg_ideas.start_of(&ghost_keys, 2),
    };
    const mobs = [3]f64{ 146, 100, 54 };
    for (out, 0..) |c, t| {
        for (mobs, 0..) |x, k| _ = try cyborg_ideas.crab(c, cast, t, x, &.{
            .{ .at = heavy_at + k * ghost_gap, .push = if (k == 0) 7 else 4 },
        });
        for (ghost_seats, left, 1..) |x, born, k| if (since(t, born)) |age| {
            ghost(c, cast, x, age, t, heavy_at + k * ghost_gap);
        };
        const pose = poses[t];
        cyborg_ideas.trail(c, cast, &poses, t);
        cyborg_ideas.body(c, cast, pose, null);
        try cyborg_ideas.saber(c, cast, pose, 1, red);
        for (mobs, 0..) |x, k| if (since(t, heavy_at + k * ghost_gap)) |age| {
            if (age < 16) form_saber.spark(c, 1, age / 2, x - 6, form_fx.ground - 9);
        };
    }
}

/// a ghost standing blade up in two colours, dithered; its cut only the ribbon, then it is gone
fn ghost(c: Canvas, cast: Cast, x: f64, age: usize, t: usize, struck: usize) void {
    const swung = since(t, struck -| 2);
    const frame: usize = switch (swung orelse 0) {
        0, 1 => 0,
        2...5 => 1,
        else => 2,
    };
    const gone = if (swung) |s| float(s -| 6) / 10 else 0;
    if (gone >= 1) return;
    const born = @min(1, float(age + 1) / 4);
    const rig = cast.rig("chop");
    const shimmer = 0.62 + 0.08 * @sin(float(t) * 0.5);
    two_tone(c, rig.frames[frame], x - rig.spec.center, shimmer * born * (1 - gone));
    const level = form_saber.levels[1];
    const ph = form_saber.phases(rig, x);
    const full = form_saber.reach(level, level.len);
    const at = ph[([3]usize{ 0, 1, 3 })[frame]];
    const end = form_saber.tip_of(at.hand, at.deg, full * born);
    if (gone == 0) c.line(at.hand[0], at.hand[1], end[0], end[1], &.{ .red, .pink });
    const s = swung orelse return;
    if (s < 2) return;
    const old = @min(3, (s - 2) / 3);
    slash.sweep(c, .{
        .cx = ph[1].hand[0],
        .cy = ph[1].hand[1],
        .r0 = full * 0.86,
        .r1 = full * 1.07,
        .a0 = ph[0].deg - 10,
        .a1 = ([4]f64{ ph[1].deg + 12, ph[2].deg, ph[3].deg, ph[3].deg })[old],
        .thick = 4 - float(old),
        .bands = &.{ .pink, .red, .wine },
        .eat = ([4]f64{ 0, 0.4, 0.72, 0.9 })[old],
        .floor = form_fx.ground - 1,
    });
}

fn two_tone(c: Canvas, rows: []const []const u8, x: f64, keep: f64) void {
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const px = @round(x) + float(i);
        const py = form_fx.ground - 46 + float(j);
        const rim = index == @backingInt(palette.Color.ink);
        if (!Canvas.keep_at(px, py, if (rim) @min(1, keep + 0.3) else keep)) continue;
        c.put(px, py, if (rim) .wine else .pink);
    };
}

const lance_far = 41;
const lance_keys = cyborg_ideas.stand("idle", 1) ++ [_]Key{
    .{ .move = "thrust", .frame = 0, .hold = 26 },
    .{ .move = "thrust", .frame = 1, .hold = 9, .go = lance_far, .out = .quart },
    .{ .move = "thrust", .frame = 1, .hold = 5 },
    .{ .move = "thrust", .frame = 2, .hold = 4 },
    .{ .move = "thrust", .frame = 3, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 5);

/// today's heavy, half again as long: drawn back while the blade gathers light, then one dash
pub fn lance(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(58, &lance_keys);
    const go = cyborg_ideas.start_of(&lance_keys, 2);
    const hits = [2]usize{ go + 1, go + 4 };
    const level = form_saber.levels[1];
    for (out, 0..) |c, t| {
        const pose = poses[t];
        _ = try cyborg_ideas.crab(c, cast, t, 100, &.{.{ .at = hits[0], .push = 6 }});
        _ = try cyborg_ideas.crab(c, cast, t, 146, &.{.{ .at = hits[1], .push = 8 }});
        const running = since(t, go);
        if (running) |age| if (age < 12) for (1..4) |back| {
            const from = poses[@max(go, t -| back * 2)];
            if (from.x >= pose.x - 2) continue;
            const color = level.ghosts[back - 1];
            const keep = 0.75 - 0.15 * float(back);
            form_fx.ghost(c, cast.rig("thrust"), 1, from.x, form_fx.ground, color, keep);
        };
        cyborg_ideas.body(c, cast, pose, null);
        if (running != null and pose.frame == 1) {
            const hand = cast.mark("hand", pose);
            const age = @min(3, running.? / 4);
            const tip = hand[0] + form_saber.reach(level, level.len);
            const path = [3]f64{ tip - 34 - pose.x + 58, tip, hand[1] };
            form_saber.thrust_smear(c, level, 1, path, age, .behind);
            form_saber.thrust_smear(c, level, 1, path, age, .front);
            try form_saber.beam(cast.env, c, level, hand, 0, level.len);
        } else if (cyborg_ideas.is(pose.move, "thrust") and pose.frame == 0) {
            const hand = cast.mark("hand", pose);
            const grown = level.len + @min(6, t -| 12) / 2;
            try form_saber.beam(cast.env, c, level, hand, -14, grown);
            charge.wind(c, t, hand[0] + 12, hand[1] - 3, 6, 20, &.{ .pink, .snow, .red }, 5);
        } else {
            const rest = cast.mark("hand", pose);
            try form_saber.beam(cast.env, c, level, rest, form_saber.idle_angle[0], level.len);
        }
        for (hits, [2]f64{ 96, 142 }) |hit, x| if (since(t, hit)) |age| {
            if (age < 16) form_saber.spark(c, 1, age / 2, x, form_fx.ground - 9);
        };
    }
}

const drag_keys = cyborg_ideas.stand("idle", 1) ++ drag_run ++ [_]Key{
    .{ .move = "rise", .frame = 0, .hold = 4, .go = 6 },
    .{ .move = "rise", .frame = 1, .hold = 3, .go = 5 },
    .{ .move = "rise", .frame = 2, .hold = 10 },
    .{ .move = "rise", .frame = 3, .hold = 8 },
} ++ cyborg_ideas.stand("idle", 4);
const drag_run = blk: {
    var out: [13]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{ .move = "drag", .frame = i % 8, .hold = 3, .go = 6 };
    break :blk out;
};

/// the blade dragged through the ground behind his run, then torn up through what he meets
pub fn dragged(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(24, &drag_keys);
    const up = cyborg_ideas.start_of(&drag_keys, 15);
    const level = form_saber.levels[1];
    const floor = form_fx.ground - 1;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        furrow(c, &poses, t, up);
        _ = try cyborg_ideas.crab(c, cast, t, 144, &.{.{ .at = up + 1, .push = 10 }});
        cyborg_ideas.body(c, cast, pose, null);
        const hand = cast.mark("hand", pose);
        const full = form_saber.reach(level, level.len);
        if (cyborg_ideas.is(pose.move, "drag")) {
            const deg = 180 - std.math.radiansToDegrees(std.math.asin(
                std.math.clamp((floor - 1 - hand[1]) / full, 0, 0.9),
            ));
            try form_saber.beam(cast.env, c, level, hand, deg, level.len);
            const end = form_saber.tip_of(hand, deg, full);
            for (0..5) |k| {
                const life = float((t + k * 3) % 8);
                const x = end[0] - life * (1.4 + form_fx.noise(k, t / 8));
                const up_by = life * (1.6 + form_fx.noise(t / 8, k)) - 0.24 * life * life;
                const y = floor - 1 - up_by;
                c.line(x, y, x + 2, y + 1, if (life < 4) &.{.snow} else &.{.pink});
            }
        } else if (cyborg_ideas.is(pose.move, "rise")) {
            const degs = [4]f64{ 160, 10, -72, -84 };
            const hands = [2]f64{ hand[0], @min(hand[1], floor - 4) };
            if (since(t, up)) |age| if (age < 14) slash.sweep(c, .{
                .cx = poses[up].x + 6,
                .cy = form_fx.ground - 16,
                .r0 = full + 4,
                .r1 = full + 10,
                .a0 = 80,
                .a1 = if (age < 2) -20 else -104,
                .thick = @max(1, 9 - float(age) * 0.6),
                .bands = level.bands,
                .eat = @min(0.95, float(age -| 3) * 0.09),
                .feather = 3,
                .floor = floor,
            });
            try form_saber.beam(cast.env, c, level, hands, degs[pose.frame], level.len);
        } else {
            const rest = form_saber.idle_angle[0];
            try form_saber.beam(cast.env, c, level, hand, rest, level.len);
        }
        if (since(t, up + 1)) |age| if (age < 16) {
            form_saber.spark(c, 1, age / 2, 142, form_fx.ground - 10);
        };
    }
}

/// the burnt line the blade leaves, cooling
fn furrow(c: Canvas, poses: []const Pose, t: usize, up: usize) void {
    for (12..@max(12, @min(t, up))) |past| {
        const age = t - past;
        if (age > 40) continue;
        const x = poses[past].x - 18;
        const color: palette.Color = switch (age) {
            0...4 => .pink,
            5...11 => .red,
            else => .wine,
        };
        for (0..3) |k| {
            const px = x + float(k);
            if (px > 2 and Canvas.keep_at(px, form_fx.ground, 1.3 - float(age) / 36)) {
                c.put(px, form_fx.ground, color);
            }
        }
    }
}
