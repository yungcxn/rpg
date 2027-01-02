//! Ebur's high arrows as drawn: gone up, their shadows over the ground, down again, standing

const std = @import("std");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const trig = @import("engine:trig.zig");
const weapon_ebur_high = @import("../../../art/weapon/ebur/high.zig");
const world_ground = @import("../../../world/ground.zig");
const Cutout = @import("../../../art/weapon/Cutout.zig");
const Lofted = @import("../../../system/weapon/Ebur/Lofted.zig");
const FightSeen = @import("../Seen.zig");
const Layer = @import("../Layer.zig");

const film_ticks = weapon_ebur_high.film_ticks;
/// every volley that can be in the sky, in the ground and on it at once, the test below finds it
pub const max_sprites: usize = 4200;

// under whoever stands in it
const flat_key = -20;

// the colors a ground shows where an arrow tears it: no ground without its own
const turfs = std.EnumArray(world_ground.Surface, weapon_ebur_high.Turf).init(.{
    .grass = .{ .deep = .ink, .side = .wine, .lip = .rust, .tuft = .green },
    .path = .{ .deep = .ink, .side = .wine, .lip = .rust, .tuft = .wine },
    .sand = .{ .deep = .wine, .side = .rust, .lip = .peach, .tuft = .rust },
    .wood = .{ .deep = .ink, .side = .wine, .lip = .wine, .tuft = .wine },
});

// film frames the climbing arrow is seen
const climb_frames = 9;
// px it climbs a film frame
const climb_speed = 13;
// px over the ground its head is, film frame by film frame
const drops = [2][5]f64{ .{ 66, 50, 34, 18, 2 }, .{ 92, 76, 54, 28, 0 } };
const strikes_at = 3;
// px to the side a falling arrow comes from for each px up
const lean_side = 0.3;
const lean_apart = 0.42;
const stand_frames = 36;
const goes_frames = 16;
const stuck_frames = 40;

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    for (&seen.runs.ebur.lofted.volleys.items) |*volley| {
        if (volley.live()) put(sorted, seen, volley);
    }
}

// apart: its layer and canvas are on the stack only while something is up
noinline fn put(sorted: *Sorted, seen: FightSeen, volley: *const Lofted.Volley) void {
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    flat(&layer, volley);
    layer.put(sorted, @min(volley.from[1], volley.to[1]) + flat_key);

    if (volley.age < climb_frames * film_ticks) climbs(sorted, &layer, seen, volley);
    for (0..volley.arrows()) |k| {
        const frame = frame_of(volley, k) orelse continue;
        falls(sorted, &layer, seen, volley, k, frame);
    }
}

// film frames since arrow `k` came into the picture; null: not yet
fn frame_of(volley: *const Lofted.Volley, k: usize) ?u32 {
    const first = volley.lands(k) - strikes_at * film_ticks;
    return if (volley.age < first) null else (volley.age - first) / film_ticks;
}

// px aside for each px up, where arrow `k` falls from
fn lean_of(volley: *const Lofted.Volley, k: usize) f64 {
    const aside = volley.spot(k)[0] - volley.to[0];
    return switch (volley.dir) {
        .right => -lean_side,
        .left => lean_side,
        .up => lean_apart * @as(f64, std.math.sign(aside)),
        .down => if (aside > 0) lean_apart else -lean_apart,
    };
}

fn flat(layer: *Layer, volley: *const Lofted.Volley) void {
    const level = @min(volley.level, 2);
    const ahead: [2]f64 = switch (volley.dir) {
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
        .up => .{ 0, -1 },
        .down => .{ 0, 1 },
    };
    for (0..volley.arrows()) |k| {
        const spot = volley.spot(k);
        const lands = volley.lands(k);
        if (volley.age < lands) {
            const first: f64 = @floatFromInt(volley.lands(0));
            const share = @min(1, @as(f64, @floatFromInt(volley.age)) / first);
            const from = [2]f64{
                volley.from[0] + ahead[0] * 10, volley.from[1] + ahead[1] * 8,
            };
            const at = [2]f64{
                @round(from[0] + (spot[0] - from[0]) * share),
                @round(from[1] + (spot[1] - from[1]) * share),
            };
            const beat = volley.age / film_ticks;
            weapon_ebur_high.shade(layer.lit_pen(), layer.pen(), at, ahead, level, share, beat);
            continue;
        }
        if (volley.floors[k] != .turf) continue;
        const age = (volley.age - lands) / film_ticks;
        const mark_frames = Lofted.Volley.mark_ticks / film_ticks;
        if (age >= mark_frames) continue;
        const left = @as(f64, @floatFromInt(mark_frames - age)) / weapon_ebur_high.glow_frames;
        const glows = level > 0 and age < weapon_ebur_high.glow_frames;
        const pen = if (glows) layer.pen() else layer.lit_pen();
        const at = [2]f64{ @round(spot[0]), @round(spot[1]) };
        weapon_ebur_high.torn(pen, at, level, turfs.get(volley.surfaces[k]), age, left);
    }
}

fn climbs(sorted: *Sorted, layer: *Layer, seen: FightSeen, volley: *const Lofted.Volley) void {
    const level = @min(volley.level, 2);
    const sideways = volley.dir == .right or volley.dir == .left;
    const feet = [2]f64{ @round(volley.from[0]), @round(volley.from[1]) };
    const f: f64 = if (volley.dir == .left) -1 else 1;
    // off the bow; looking up it leaves over his head, behind him
    const bow: [2]f64 = switch (volley.dir) {
        .right, .left => .{ feet[0] + 14 * f, feet[1] - 30 },
        .up => .{ feet[0], feet[1] - 26 },
        .down => .{ feet[0], feet[1] - 22 },
    };
    const key = volley.from[1] + @as(f32, switch (volley.dir) {
        .right, .left => 1,
        .up => -3,
        .down => -1,
    });
    const frame: f64 = @floatFromInt(volley.age / film_ticks);
    // looking up or down they stood on his head as horns: first seen clear of it
    const first: f64 = if (sideways) 6 else 6 + climb_speed;
    const head = first + climb_speed * frame;
    layer.begin(seen.cam);
    const shines = level > 0;
    const pen = if (shines) layer.pen() else layer.lit_pen();
    const n = volley.arrows();
    for (0..n) |k| {
        const aside = @as(f64, @floatFromInt(k)) - @as(f64, @floatFromInt(n - 1)) / 2;
        const fans: f64 = if (sideways) 9 else 34;
        const up: f64 = if (sideways) -72 else -90;
        const turned = up + aside * fans;
        const way = if (volley.dir == .left) 180 - turned else turned;
        var cutout: Cutout = undefined;
        cutout.begin();
        // the head at the middle, what it drags behind it
        if (head > 16) weapon_ebur_high.climb_trail(&cutout, level, way, @max(-head, -36), -12);
        weapon_ebur_high.arrow(&cutout, level, way, false);
        const turn: Cutout.Turn = .of(way);
        cutout.stamp(pen, .{
            @round(bow[0] + turn.cos * head), @round(bow[1] + turn.sin * head),
        });
    }
    layer.put(sorted, key);
}

fn falls(
    sorted: *Sorted,
    layer: *Layer,
    seen: FightSeen,
    volley: *const Lofted.Volley,
    k: usize,
    frame: u32,
) void {
    const level = @min(volley.level, 2);
    const since = @as(i32, @intCast(frame)) - strikes_at;
    const stays: i32 = if (level == 2) stand_frames else stuck_frames;
    if (since >= stays) return;
    const spot = volley.spot(k);
    const at = [2]f64{ @round(spot[0]), @round(spot[1]) };
    const lean = lean_of(volley, k);
    const way = std.math.radiansToDegrees(trig.atan2(1, -lean));
    const table = &drops[if (level == 2) 1 else 0];
    const last = table.len - 1;
    const over = table[@min(frame, last)];
    var cutout: Cutout = undefined;

    if (frame < last + 5) {
        layer.begin(seen.cam);
        // what it drags is centred between its ends
        const landed = frame >= last;
        const n = frame -| last;
        const shrinks: f64 = @floatFromInt(5 - @min(n, 5));
        const long: f64 = ([3]f64{ 40, 52, 34 })[level];
        const from, const to = if (level == 2) tail: {
            const share: f64 = if (!landed) 1 else ([5]f64{ 0.6, 0.35, 0.15, 0, 0 })[n];
            break :tail .{ over + 24, over + 30 + long * share };
        } else .{
            over + @as(f64, if (landed) 6 else 13),
            if (landed) (over + long) * shrinks / 6 else over + long,
        };
        const seen_tail = to > from and (level < 2 or n < 3);
        if (seen_tail) {
            cutout.begin();
            const middle = @round((from + to) / 2);
            weapon_ebur_high.fall_trail(
                &cutout,
                level,
                .{ lean * (from - middle), -(from - middle) },
                .{ lean * (to - middle), -(to - middle) },
                @floatFromInt(frame),
            );
            const pen = if (level > 0) layer.pen() else layer.lit_pen();
            cutout.stamp(pen, .{ at[0] + @round(lean * middle), at[1] - middle });
        }
        if (!landed) {
            cutout.begin();
            switch (level) {
                2 => weapon_ebur_high.spear(&cutout, way, 0),
                else => weapon_ebur_high.arrow(&cutout, level, way, true),
            }
            const pen = if (level == 2) layer.pen() else layer.lit_pen();
            cutout.stamp(pen, .{ at[0] + @round(lean * over), at[1] - over });
        }
        layer.put(sorted, spot[1] + 3);
    }
    if (since < 0) return;
    if (volley.floors[k] == .turf) stands(sorted, layer, seen, volley, k, .{
        .age = @intCast(since),
        .way = way,
        .struck = frame >= last,
    });
}

const Standing = struct { age: u32, way: f64, struck: bool };

fn stands(
    sorted: *Sorted,
    layer: *Layer,
    seen: FightSeen,
    volley: *const Lofted.Volley,
    k: usize,
    now: Standing,
) void {
    const level = @min(volley.level, 2);
    const spot = volley.spot(k);
    const at = [2]f64{ @round(spot[0]), @round(spot[1]) };
    const age: f64 = @floatFromInt(now.age);
    const turf = turfs.get(volley.surfaces[k]);
    var cutout: Cutout = undefined;
    layer.begin(seen.cam);
    if (level == 1 and now.age < weapon_ebur_high.bloom_frames) {
        cutout.begin();
        weapon_ebur_high.bloom(&cutout, now.age);
        cutout.stamp(layer.pen(), .{ at[0], at[1] - 5 });
    }
    if (now.struck) {
        cutout.begin();
        const shakes = trig.sin(age * 2.3);
        if (level == 2) {
            const left: f64 = stand_frames - age;
            const gone = @max(0, goes_frames - left) / (goes_frames - 2) * 28;
            weapon_ebur_high.spear(&cutout, now.way + shakes * @max(0, 5 - age * 0.55), gone);
            stamp_above(&cutout, layer.pen(), .{ at[0], at[1] + 6 }, at[1], 1);
        } else {
            const left = (stuck_frames - age) / 7;
            weapon_ebur_high.arrow(&cutout, level, now.way + shakes * @max(0, 9 - age * 1.1), true);
            stamp_above(&cutout, layer.lit_pen(), .{ at[0], at[1] + 3 }, at[1], left);
        }
    }
    if (level == 2 and now.age < weapon_ebur_high.clod_frames) {
        cutout.begin();
        weapon_ebur_high.clods(&cutout, turf, now.age);
        cutout.stamp(layer.lit_pen(), .{ at[0], at[1] + 1 });
    }
    layer.put(sorted, spot[1] + 2);
}

// what is over the ground at row `floor`: the head is in it; px by px gone as `left` runs out
fn stamp_above(cutout: *const Cutout, pen: Layer.Pen, at: [2]f64, floor: f64, left: f64) void {
    const Above = struct {
        pen: Layer.Pen,
        floor: f64,
        left: f64,

        pub fn put(self: @This(), x: f64, y: f64, color: palette.Color) void {
            if (y > self.floor) return;
            if (self.left < 1 and !self.pen.kept(x, y, self.left)) return;
            self.pen.put(x, y, color);
        }
    };
    cutout.stamp(Above{ .pen = pen, .floor = floor, .left = left }, at);
}
