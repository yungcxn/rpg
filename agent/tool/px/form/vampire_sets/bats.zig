//! set b, the bats: flick and the sent cloud by level, the whirl ward, its hold (round 5 page)

const std = @import("std");
const palette = @import("palette");
const Env = @import("../Env.zig");
const Canvas = @import("../Canvas.zig");
const FormStrip = @import("../Strip.zig");
const form_fx = @import("../fx.zig");
const vampire_sets = @import("../vampire_sets.zig");
const vampire_drawn = @import("vampire_drawn");
const ink = vampire_drawn.ink;
const swarm = vampire_drawn.swarm;

const float = form_fx.float;
const noise = form_fx.noise;
const gy = vampire_sets.side_ground;
// the edge's sides break open over the top of the strip
const edge_band = 52;

/// the strip's stage as the shared fx ask for it: he faces right, his feet at (x, gy)
const Side = struct {
    x: f64,

    pub fn beside(side: Side, ahead: f64, aside: f64, up: f64) [2]f64 {
        return .{ side.x + ahead, gy + aside - up };
    }

    fn at(side: Side, place: swarm.Place) [2]f64 {
        return side.beside(place.ahead, place.aside, place.up);
    }
};

/// a bat drawn with its flight fx, its step taken from where its path put it a frame before
fn fly(c: Canvas, at: [2]f64, before: [2]f64, t: usize, seed: usize) void {
    vampire_sets.flyer(c, at[0], at[1], at[0] - before[0], at[1] - before[1], t, seed, gy);
}

fn edge_point(seed: usize) [2]f64 {
    return swarm.edge_point(seed, vampire_sets.side_w, edge_band);
}

fn stream_point(b: usize, salt: usize) [2]f64 {
    return swarm.stream_point(b, salt, vampire_sets.side_w, edge_band);
}

/// the tear a bat breaks in through at the screen's edge (round 7: its trail is the flyer's
/// own, the thread of motes along the whole path read sandy)
fn edge_wake(c: Canvas, path: anytype, t: usize, born: usize, seed: usize) void {
    const age = ink.since(t, born) orelse return;
    const from = path.at(born) orelse return;
    const x = std.math.clamp(from[0], 1, float(vampire_sets.side_w - 2));
    const y = std.math.clamp(from[1], 1, float(vampire_sets.side_h - 2));
    swarm.edge_tear(c, x, y, age, seed);
}

const flick_cycle = 18;
const flick_frames = [flick_cycle]u8{ 0, 0, 1, 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5 };
const flick_out = 5;
const come = swarm.flick.come;
const flight = swarm.flick.flight;
const nip_frames = swarm.flick.nip;
const home = swarm.flick.away;
const hop = swarm.flick.hop;

/// a flicked bat: in from the edge to the hand, flung on an arc at the first target, a nip at
/// each target with a hop between (one target a level), then off and away
const Flick = struct {
    start: usize,
    edge: [2]f64,
    hand: [2]f64,
    targets: []const [2]f64,
    lift: f64,

    fn nip_at(f: Flick, k: usize) usize {
        return f.start + come + flight + k * (nip_frames + hop);
    }

    fn at(f: Flick, t: usize) ?[2]f64 {
        const age = ink.since(t, f.start) orelse return null;
        if (age < come) {
            const u = ink.ease_in(float(age) / come);
            return ink.arc_at(f.edge, f.hand, swarm.flick.come_lift, u);
        }
        const out = age - come;
        if (out < flight) {
            const u = ink.ease_out(float(out) / flight);
            return ink.arc_at(f.hand, f.targets[0], f.lift, u);
        }
        const chain = out - flight;
        const k = chain / (nip_frames + hop);
        const step = chain % (nip_frames + hop);
        if (k < f.targets.len) {
            const target = f.targets[k];
            if (step < nip_frames) {
                return swarm.flick.nipping(target, float(step));
            }
            if (k + 1 < f.targets.len) {
                const u = ink.ease_out(float(step - nip_frames) / hop);
                return ink.arc_at(target, f.targets[k + 1], swarm.flick.hop_lift, u);
            }
        }
        const last = f.targets[f.targets.len - 1];
        const back = float(t -| f.nip_at(f.targets.len - 1) -| nip_frames);
        if (back > home) return null;
        const off = swarm.flick.leaving(back);
        return .{ last[0] + off[0], last[1] - off[1] };
    }
};

/// the flick by level (round 5: level 2 two bats, level 3 three, each hopping on to a mob
/// standing near): a flick sends `level` bats in from the screen's edges to the hand, each is
/// flung at its own first crab and hops through the others, `level` nips a bat; every nip's
/// drop flies home in the heal style
fn flick_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "flick");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 40;
    const crabs: []const [2]f64 = switch (level) {
        0, 1 => &.{.{ 134, gy }},
        2 => &.{ .{ 122, gy }, .{ 150, gy - 6 } },
        3 => &.{ .{ 112, gy }, .{ 140, gy - 6 }, .{ 166, gy + 2 } },
    };
    const flicks: usize = if (level == 1) 3 else 2;
    const cycle: usize = if (level == 1) flick_cycle else 28;
    const per_flick: usize = level;
    const hand_mark = cast.vampire.mark("hand", 2, cx, gy);
    const hand = [2]f64{ hand_mark.x + 2, hand_mark.y };
    const chest = [2]f64{ cx + 2, gy - 13 };
    var bats_out: [6]Flick = undefined;
    var routes: [6][3][2]f64 = undefined;
    for (0..flicks) |k| for (0..per_flick) |p| {
        const i = k * per_flick + p;
        for (0..level) |hit_k| {
            const crab_at = crabs[(p + hit_k) % crabs.len];
            const fan = (float(p) - float(per_flick - 1) / 2) * 2;
            routes[i][hit_k] = .{ crab_at[0] - 6 + fan, crab_at[1] - 14 + fan * 0.5 };
        }
        bats_out[i] = .{
            .start = k * cycle + flick_out - come + p * swarm.flick.apart,
            .edge = edge_point(k * 3 + p + level),
            .hand = hand,
            .targets = routes[i][0..level],
            .lift = swarm.flick.lift(p),
        };
    };
    const live = bats_out[0 .. flicks * per_flick];
    const nips_total = float(live.len * level);
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(21);
        const k_cycle: usize = @min(t / cycle, flicks - 1);
        const local = t - k_cycle * cycle;
        const frame: usize = if (local < flick_cycle) flick_frames[local] else 5;
        var caught: f64 = 0;
        for (live) |b| for (0..b.targets.len) |k| if (t >= b.nip_at(k) + 12) {
            caught += 3 / nips_total;
        };
        vampire_sets.shield(c.*, cx, gy, caught, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (crabs, 0..) |crab_at, ci| {
            var struck: ?usize = null;
            for (live, 0..) |b, i| for (0..b.targets.len) |k| {
                if ((i % per_flick + k) % crabs.len != ci) continue;
                const a = ink.since(t, b.nip_at(k)) orelse continue;
                if (a < nip_frames + 2) struck = a;
            };
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = crab_at[0],
                .gy = crab_at[1],
                .hurt = if (struck) |a| (if (a < 4) a / 2 else null) else null,
                .flash = struck == 0,
                .dark = @min(0.4, 0.1 * caught),
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (level == 3) {
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        }
        for (live, 0..) |b, i| {
            edge_wake(c.*, b, t, b.start, i + 3);
            if (ink.since(t, b.start + come)) |age| if (age < 5) {
                vampire_sets.coat_burst(c.*, hand[0], hand[1], age, i + 1);
            };
            const at = b.at(t) orelse continue;
            const before = b.at(t -| 1) orelse at;
            fly(c.*, at, before, t, i);
        }
        for (live, 0..) |b, i| for (b.targets, 0..) |target, k| {
            const bit = ink.since(t, b.nip_at(k)) orelse continue;
            const ground = crabs[(i % per_flick + k) % crabs.len][1];
            if (bit < 12) vampire_sets.nip(
                c.*,
                target[0] + 1,
                target[1] + 5,
                ground,
                bit,
                i * 5 + k,
            );
            ink.drop_home(
                c.*,
                .{ target[0], target[1] + 6 },
                chest,
                ink.ease_in(float(bit) / 12),
                12 + float(k) * 4,
            );
            if (ink.since(bit, 12)) |p| ink.pop(c.*, chest[0], chest[1], p);
        };
        vampire_sets.shield(c.*, cx, gy, caught, t, .front);
    }
    return out;
}

fn flick(env: Env) ![]Canvas {
    return flick_strip(env, 1);
}

fn flick2(env: Env) ![]Canvas {
    return flick_strip(env, 2);
}

fn flick3(env: Env) ![]Canvas {
    return flick_strip(env, 3);
}

const cloud_keys = vampire_sets.timeline(&.{
    .{ 0, 2 }, .{ 1, 8 }, .{ 2, 10 }, .{ 3, 2 }, .{ 4, 4 },
    .{ 5, 6 }, .{ 6, 4 }, .{ 7, 4 },  .{ 8, 1 },
});
const gather_from = 2;
const stage_two = 10;
const release = 20;
const sweep = swarm.cloud.sweep;
const gather_flight = swarm.cloud.gather_flight;

const Cloud = struct { level: u2, cx: f64 };

/// the frame bat `b` breaks in at the edge: four in the first stage, the rest in the second
fn arrival(b: usize, level: u2) usize {
    if (b < 4) return gather_from + b * 2;
    return stage_two + (b - 4) * 4 / (swarm.cloud.count(level) - 4);
}

fn front_at(t: usize, how: Cloud) f64 {
    return how.cx + swarm.cloud.front(how.level, float(t -| release));
}

/// where bat `b` of the cloud is at frame t: flying in from the edge, clinging (null: drawn
/// folded), out on the sweep, flying off (level 1) or looping home (levels 2 and 3, level 3
/// churning as a column); gone is null too
fn cloud_at(t: usize, b: usize, how: Cloud) ?[2]f64 {
    const arrive = arrival(b, how.level);
    if (t < arrive) return null;
    if (t < release) {
        const settle = ink.ease_out(float(t - arrive) / gather_flight);
        if (settle >= 1) return null;
        const perch = swarm.cloud.perch(b);
        const coat = [2]f64{ how.cx + perch[0], gy + perch[1] };
        return swarm.cloud.landing(stream_point(b, 1), coat, b, settle);
    }
    const out = float(t - release);
    const place = swarm.cloud.at(how.level, b, out, float(t), .{ 0, 0 }) orelse return null;
    return (Side{ .x = how.cx }).at(place);
}

const CloudPath = struct {
    b: usize,
    how: Cloud,

    fn at(p: CloudPath, t: usize) ?[2]f64 {
        return cloud_at(t, p.b, p.how);
    }
};

/// the sent cloud by level: the bats break in from the screen's edges and gather on the coat
/// in two stages, the coat bursts as they leave, they sweep kicking dust, nipping every crab
/// they pass; level 1 9 bats fly off, level 2 14 in a wider fan turn and dive home into the
/// coat, healing; level 3 22 churn as a column 7 tiles out, throwing the crabs back
fn cloud_strip(env: Env, comptime level: u2) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "cloud");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 34;
    const crabs = [_]f64{ 86, 118, 150 };
    const count = swarm.cloud.count(level);
    const how: Cloud = .{ .level = level, .cx = cx };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(22);
        const frame = cloud_keys[t];
        const passed = [3]?usize{
            passing(t, crabs[0], how),
            passing(t, crabs[1], how),
            passing(t, crabs[2], how),
        };
        var stacks: f64 = 0;
        for (passed) |age| if (age) |a| {
            stacks += if (a >= 12) float(level) / 3.0 else 0;
        };
        vampire_sets.shield(c.*, cx, gy, stacks, t, .back);
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        if (t >= release and t < release + sweep) {
            const flown = float(t - release);
            swarm.cloud.dust(c.*, Side{ .x = cx }, level, flown, t, .{ .lime, .green });
        }
        for (crabs, passed) |mx, age| {
            const hurt: ?usize = if (age) |a| (if (a < 6) a / 2 else null) else null;
            const thrown = if (level == 3) if (age) |a| ink.ease_out(
                float(a) / 8,
            ) * 10 else 0 else 0;
            const lift = if (level == 3) if (age) |a| (if (a < 8)
                @sin(float(a) / 8 * std.math.pi) * 5
            else
                0) else 0 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + thrown,
                .gy = gy,
                .lift = lift,
                .hurt = hurt,
                .flash = age == 0,
                .dark = if (age != null) 0.15 * float(level) else 0,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= gather_from and t < release) {
            vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        }
        if (ink.since(t, release)) |age| {
            vampire_sets.coat_burst(c.*, cx + 4, gy - 14, age, 3);
            vampire_sets.coat_burst(c.*, cx - 2, gy - 8, age -| 1, 4);
            if (level == 3) vampire_sets.coat_burst(c.*, cx + 8, gy - 10, age -| 2, 5);
        }
        for (0..count) |b| {
            edge_wake(c.*, CloudPath{ .b = b, .how = how }, t, arrival(b, level), b);
            if (cloud_at(t, b, how)) |at| {
                fly(c.*, at, cloud_at(t -| 1, b, how) orelse at, t, b);
            } else if (t < release) {
                if (t < arrival(b, level)) continue;
                const perch = swarm.cloud.perch(b);
                vampire_sets.bat_clinging(c.*, cx + perch[0] + float(t % 3 / 2), gy + perch[1]);
            } else if (level >= 2 and t < release + sweep + 14) {
                const back = t - (release + sweep + 12);
                vampire_sets.coat_burst(c.*, cx + 2 + (noise(b, 8) - 0.5) * 8, gy - 12, back, b);
            }
        }
        if (level == 3 and t >= release and t < release + sweep + 4) {
            swarm.cloud.core(c.*, Side{ .x = cx }, float(t - release), t);
        }
        for (crabs, passed, 0..) |mx, age, k| {
            const a = age orelse continue;
            if (a < 12) vampire_sets.nip(c.*, mx - 5, gy - 9, gy, a, k * 3 + 1);
            if (level == 3 and a < 12) vampire_sets.nip(c.*, mx + 1, gy - 12, gy, a, k * 3 + 2);
            ink.drop_home(
                c.*,
                .{ mx - 4, gy - 8 },
                .{ cx + 2, gy - 13 },
                ink.ease_in(float(a) / 12),
                14,
            );
            if (a >= 12) ink.pop(c.*, cx + 2, gy - 13, a - 12);
        }
        if (level >= 2 and t > release + sweep + 8) {
            swarm.cloud.healed(c.*, cx, gy, t - release - sweep - 8);
        }
        if (t >= gather_from and t < release) swarm.cloud.motes(c.*, cx, gy, t);
        vampire_sets.shield(c.*, cx, gy, stacks, t, .front);
    }
    return out;
}

fn passing(t: usize, mob_x: f64, how: Cloud) ?usize {
    var k: usize = release;
    while (k <= t) : (k += 1) {
        if (front_at(k, how) > mob_x - 4) return t - k;
    }
    return null;
}

fn cloud(env: Env) ![]Canvas {
    return cloud_strip(env, 1);
}

fn cloud2(env: Env) ![]Canvas {
    return cloud_strip(env, 2);
}

fn cloud3(env: Env) ![]Canvas {
    return cloud_strip(env, 3);
}

const ward_keys = vampire_sets.timeline(&.{
    .{ 0, 3 }, .{ 1, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 },
    .{ 2, 4 }, .{ 3, 4 }, .{ 2, 4 }, .{ 3, 4 }, .{ 5, 4 }, .{ 6, 1 },
});
const ward_out = 5;
const ward_ring = 13;
const ward_bats = swarm.ward.a_ring;
const ward_entry = swarm.ward.entry;
const ward_reach: f64 = 80;

/// where ward bat `b` is: in from the screen's edge to its slot, then whirling on the ring
fn slot_at(t: usize, b: usize, center: [2]f64) ?[2]f64 {
    const born = ward_out + b / 2;
    if (t < born) return null;
    const bob = @sin(float(t) * 0.5 + float(b)) * 1.5;
    const whirl = swarm.ward.free_ring(0);
    const a = swarm.ward.angle(b, float(t) * whirl.turn);
    const ring = swarm.ward.slot(whirl, center[0], center[1] + 12, a, bob, 1);
    const age = t - born;
    if (age >= ward_entry) return ring;
    return ink.arc_at(stream_point(b, 2), ring, 8, ink.ease_out(float(age) / ward_entry));
}

/// how a ward bat strikes and is spent (the user 2026-12-20: a bat that strikes does not come
/// back, the ring is a one time cost): darting out at a mob in reach, nipping one that walks
/// into the ring, or throwing itself on a shot
const Strike = enum { dart, contact, shot };
const WardEvent = struct { t: usize, kind: Strike, mob: usize };
// the mobs: 0 walks into the ring from the left, 1 and 2 stand in reach, 3 shoots from afar
const ward_events = [_]WardEvent{
    .{ .t = 17, .kind = .dart, .mob = 1 },
    .{ .t = 24, .kind = .shot, .mob = 3 },
    .{ .t = 27, .kind = .dart, .mob = 2 },
    .{ .t = 32, .kind = .contact, .mob = 0 },
    .{ .t = 37, .kind = .dart, .mob = 1 },
    .{ .t = 43, .kind = .dart, .mob = 2 },
};
const ward_mobs = [_]f64{ 0, 112, 142, 180 };
const shot_from = 12;

fn strike_len(kind: Strike) usize {
    return switch (kind) {
        .dart => 5,
        .contact => 3,
        .shot => 2,
    };
}

/// the walker: in toward the ring, thrown back when nipped
fn walker_x(t: usize) f64 {
    const touch = ward_events[3].t + strike_len(.contact);
    if (t < touch) return ink.lerp(10, 36, float(t) / float(touch));
    return ink.lerp(36, 18, ink.ease_out(float(t - touch) / 6));
}

fn shot_at(t: usize, center: [2]f64) ?[2]f64 {
    const caught = ward_events[1].t + strike_len(.shot);
    if (t < shot_from or t >= caught) return null;
    const u = float(t - shot_from) / float(caught - shot_from);
    const sx = ink.lerp(ward_mobs[3] - 10, center[0] + 24, u);
    return .{ sx, gy - 10 - @sin(u * std.math.pi) * 6 };
}

/// where a strike lands
fn strike_goal(e: WardEvent, center: [2]f64) [2]f64 {
    return switch (e.kind) {
        .dart => .{ ward_mobs[e.mob] - 6, gy - 12 },
        .contact => .{ walker_x(e.t + strike_len(.contact)) + 6, gy - 10 },
        .shot => .{ center[0] + 24, gy - 10 },
    };
}

const WardBat = struct {
    b: usize,
    center: [2]f64,
    event: ?WardEvent,

    /// on the ring until its strike, then out to the goal, a nip, and gone
    fn at(bat: WardBat, t: usize) ?[2]f64 {
        const e = bat.event orelse return slot_at(t, bat.b, bat.center);
        if (t < e.t) return slot_at(t, bat.b, bat.center);
        const goal = strike_goal(e, bat.center);
        const len = strike_len(e.kind);
        const age = t - e.t;
        if (age < len) {
            const from = slot_at(e.t, bat.b, bat.center) orelse goal;
            return ink.arc_at(
                from,
                goal,
                6,
                ink.ease_in(float(age) / float(len)),
            );
        }
        if (e.kind != .shot and age < len + 2) {
            return .{ goal[0] + @cos(float(age) * 2) * 2, goal[1] + 1 };
        }
        return null;
    }
};

/// the whirl ward, heavy (the user 2026-12-20: a AND b): the bats break in from the screen's
/// edges into a ring round the body; a bat darts out at a mob inside the reach (dotted), one
/// nips the mob that walks into the ring and throws it back, one throws itself on a shot; every
/// bat that strikes bursts and is gone, so the ring thins from ten to four
fn ward(env: Env) ![]Canvas {
    const cast = try vampire_sets.Cast.load(env, "ward");
    const out = try env.arena.alloc(Canvas, vampire_sets.frames);
    const cx: f64 = 64;
    const center = [2]f64{ cx, gy - 12 };
    var by_bat: [ward_bats]?WardEvent = @splat(null);
    for (ward_events) |e| {
        const goal = strike_goal(e, center);
        var best: usize = 0;
        var best_d: f64 = 1e9;
        for (0..ward_bats) |b| {
            if (by_bat[b] != null) continue;
            const at = slot_at(e.t, b, center) orelse continue;
            const d = std.math.hypot(at[0] - goal[0], at[1] - goal[1]);
            if (d < best_d) {
                best = b;
                best_d = d;
            }
        }
        by_bat[best] = e;
    }
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(23);
        const frame = ward_keys[t];
        var fed: f64 = 0;
        for (ward_events) |e| if (e.kind != .shot and t >= e.t + strike_len(e.kind) + 12) {
            fed += 0.5;
        };
        vampire_sets.shield(c.*, cx, gy, fed, t, .back);
        if (t >= ward_ring) {
            const squashed = ward_reach * swarm.ward.reach_squash;
            swarm.ward.reach(c.*, cx, gy, ward_reach, squashed, t);
        }
        var bats: [ward_bats]WardBat = undefined;
        for (&bats, by_bat, 0..) |*bat, e, b| bat.* = .{ .b = b, .center = center, .event = e };
        for (bats) |bat| {
            const at = bat.at(t) orelse continue;
            if (at[1] < center[1]) fly(c.*, at, bat.at(t -| 1) orelse at, t, bat.b);
        }
        vampire_sets.fx_shadow(c.*, cx, gy, 6);
        for (ward_mobs, 0..) |mob_x, m| {
            var struck: ?usize = null;
            for (ward_events) |e| if (e.mob == m and e.kind != .shot) {
                if (ink.since(t, e.t + strike_len(e.kind))) |a| {
                    if (a < 6) struck = a;
                }
            };
            const x = if (m == 0) walker_x(t) else mob_x;
            const shooting = m == 3 and t + 2 >= shot_from and t < shot_from + 2;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = x,
                .gy = gy,
                .flip = m != 0,
                .hurt = if (struck) |a| a / 2 else @as(?usize, if (shooting) 1 else null),
                .flash = struck == 0,
                .frame = if (m == 0 and struck == null) (t / 3) % 2 else null,
            });
        }
        try cast.vampire.put(env.arena, c.*, frame, cx, gy, .{});
        if (t >= ward_out) vampire_sets.eyes_flare(c.*, cast.vampire, frame, cx, gy);
        for (bats) |bat| {
            edge_wake(c.*, bat, t, ward_out + bat.b / 2, bat.b + 40);
            const at = bat.at(t) orelse continue;
            if (at[1] >= center[1]) fly(c.*, at, bat.at(t -| 1) orelse at, t, bat.b);
        }
        if (t >= ward_ring) {
            swarm.ward.wind(c.*, cx, gy, t);
        }
        if (shot_at(t, center)) |s| {
            c.disc(s[0], s[1], 1.5, .orange, 1);
            c.put(s[0], s[1], .sand);
            c.put(s[0] + 2, s[1], .rust);
            c.put(s[0] + 4, s[1] + 1, .rust);
        }
        for (ward_events, 0..) |e, i| {
            const age = ink.since(t, e.t + strike_len(e.kind)) orelse continue;
            const goal = strike_goal(e, center);
            switch (e.kind) {
                .shot => {
                    swarm.ward.spent(c.*, goal, gy, age, i);
                    swarm.ward.quenched(c.*, goal, age);
                },
                .dart, .contact => {
                    if (age >= 2) swarm.ward.spent(c.*, goal, gy, age - 2, i);
                    if (age < 12) vampire_sets.nip(c.*, goal[0], goal[1] + 3, gy, age, i * 7 + 2);
                    ink.drop_home(
                        c.*,
                        .{ goal[0], goal[1] + 3 },
                        .{ cx + 2, gy - 13 },
                        ink.ease_in(float(age) / 12),
                        10,
                    );
                    if (ink.since(age, 12)) |p| ink.pop(c.*, cx + 2, gy - 13, p);
                },
            }
        }
        vampire_sets.shield(c.*, cx, gy, fed, t, .front);
    }
    return out;
}

const hold_frames = 92;
const hold_start = 3;
const charge_full = 46;
const gather_in = 49;
const burst_at = 50;
const hold_bats = swarm.rush.bats;
const hold_cx: f64 = 30;
const hold_entry = 8;
const hold_side: Side = .{ .x = hold_cx };

/// the rush by level (round 6: quicker, longer and faster each level): where the colony lands
/// and in how many frames it gets there
const Rush = struct {
    land: f64,
    frames: usize,

    fn of(level: u2) Rush {
        return switch (level) {
            0, 1 => .{ .land = 112, .frames = 6 },
            2 => .{ .land = 136, .frames = 6 },
            3 => .{ .land = 190, .frames = 6 },
        };
    }

    fn end(r: Rush) usize {
        return burst_at + r.frames;
    }

    fn reform(r: Rush) usize {
        return r.end() + 2;
    }
};

/// the frame ward bat `b` is born out of the coat while the heavy is held
fn hold_born(b: usize) usize {
    return hold_start + 2 + b * (charge_full - hold_start - 10) / hold_bats;
}

/// the colony's front while it rushes: out at full speed at once, a short brake at the end
fn hold_front(t: usize, rush: Rush) f64 {
    const u = std.math.clamp(float(t -| burst_at) / float(rush.frames), 0, 1);
    const eased = 1 - (1 - u) * (1 - u) * (1 - u);
    return ink.lerp(hold_cx + 6, rush.land + 8, eased);
}

/// where held bat `b` is: born out of the coat into its ring (inner rings first, each ring
/// wider, higher, turning the other way), drawn in tight at full charge, the arrowhead of the
/// rush, then the spiral it reforms the body in
fn hold_at(t: usize, b: usize, rush: Rush) ?[2]f64 {
    const born = hold_born(b);
    if (t < born) return null;
    const ring = swarm.ward.held_ring(b / 10);
    const a = swarm.ward.angle(b, float(t) * ring.turn) + float(b / 10);
    if (t < gather_in) {
        var tight: f64 = 1;
        if (t >= charge_full) {
            const drawn = float(t - charge_full) / float(gather_in - charge_full);
            tight = 1 - ink.ease_in(drawn);
        }
        const bob = @sin(float(t) * 0.5 + float(b)) * 1.2;
        const slot = swarm.ward.slot(ring, hold_cx, gy, a, bob, tight);
        const age = t - born;
        if (age >= hold_entry) return slot;
        return ink.arc_at(stream_point(b, 4), slot, 10, ink.ease_out(float(age) / hold_entry));
    }
    if (t < burst_at) return null;
    if (t < rush.reform()) {
        const tip = hold_front(t, rush) - hold_cx;
        return hold_side.at(swarm.rush.at(b, tip, float(t), 0));
    }
    return swarm.rush.reforming(b, rush.land, gy, float(t - rush.reform()), float(t));
}

const HoldPath = struct {
    b: usize,
    rush: Rush,

    fn at(p: HoldPath, t: usize) ?[2]f64 {
        return hold_at(t, p.b, p.rush);
    }
};

/// the dark focus while the heavy is held: in from the screen's edges as the charge passes its
/// half, closed at full, riding with the colony, gone after the reform
fn hold_focus(t: usize, rush: Rush) f64 {
    const half = (hold_start + charge_full) / 2;
    if (t < half) return 0;
    if (t < charge_full) return ink.ease_in(float(t - half) / float(charge_full - half));
    if (t < rush.reform() + 4) return 1;
    return 1 - std.math.clamp(float(t - rush.reform() - 4) / 8, 0, 1);
}

fn hold_focus_center(t: usize, rush: Rush) [2]f64 {
    if (t < burst_at) return .{ hold_cx, gy - 12 };
    return .{ std.math.clamp(hold_front(t, rush) - 8, hold_cx, rush.land), gy - 12 };
}

/// the heavy held (the bats' heavy hold, the user 2026-12-20): the ward grows while held, a
/// bat born out of the coat every few frames (each one costs), the ring thickening into three;
/// no bat leaves the ring while charging; charge particles drawn in, grass swirling; full: a
/// flash, every bat drawn in tight into the body, the body bursts into the colony in an
/// arrowhead that tears through the crowd (wing streaks, a ribbon of night, shed motes, blood)
/// and reforms at the far end in a spiral, the body growing out of a silhouette
fn ward_hold_strip(env: Env, comptime level: u2) ![]Canvas {
    const rush = Rush.of(level);
    const cast = try vampire_sets.Cast.load(env, "ward");
    const rush_rig = try env.rig("set_rush", Env.vampire_spec);
    const out = try env.arena.alloc(Canvas, hold_frames);
    const crabs = [_]f64{ 100, 126, 152 };
    for (out, 0..) |*c, t| {
        c.* = try env.canvas(27);
        const charging = t >= hold_start and t < charge_full;
        const charge = std.math.clamp(
            float(t -| hold_start) / float(charge_full - hold_start),
            0,
            1,
        );
        var fed: f64 = 0;
        const front = hold_front(t, rush);
        var hit_at: [3]?usize = .{ null, null, null };
        for (crabs, 0..) |mx, k| {
            if (t < burst_at or front < mx - 4) continue;
            var at: usize = burst_at;
            while (hold_front(at, rush) < mx - 4) at += 1;
            hit_at[k] = t - at;
            if (t - at > 16) fed += 1;
        }
        const here = if (t < burst_at) hold_cx else rush.land;
        vampire_sets.shield(c.*, here, gy, fed, t, .back);

        // the charge: grass swirling round the feet, the glow under them, the rings' wind lines
        if (charging) {
            swarm.charge.ground(c.*, hold_cx, gy, t, charge, .{ .lime, .green });
        }
        for (0..hold_bats) |b| {
            const at = hold_at(t, b, rush) orelse continue;
            if (t < gather_in and at[1] < gy - 12 - 2.5 * float(b / 10)) fly(
                c.*,
                at,
                hold_at(t -| 1, b, rush) orelse at,
                t,
                b,
            );
        }
        if (t >= hold_start + 6 and t < charge_full) {
            swarm.charge.wind(c.*, hold_cx, gy, t, charge);
        }

        // the crabs wait outside; the rush tears through them
        for (crabs, hit_at, 0..) |mx, struck, k| {
            const knock = if (struck) |a| ink.ease_out(float(a) / 6) * 8 else 0;
            const tossed = if (struck) |a| a < 8 else false;
            const lift = if (tossed) @sin(float(struck.?) / 8 * std.math.pi) * 6 else 0;
            try vampire_sets.crab(c.*, env.arena, cast, t, .{
                .x = mx + knock,
                .gy = gy,
                .lift = lift,
                .hurt = if (struck) |a| (if (a < 9) a / 3 else null) else null,
                .flash = struck == 0,
                .dark = if (struck != null) 0.25 else 0,
            });
            if (struck) |a| {
                if (a < 14) ink.spray(
                    c.*,
                    mx + knock - 2,
                    gy - 10 - lift,
                    gy,
                    a,
                    k * 9 + 5,
                    9,
                    -2.2,
                    1.9,
                );
                if (a < 3) ink.hit(c.*, mx - 3, gy - 11, a, true);
                ink.drop_home(
                    c.*,
                    .{ mx + knock - 3, gy - 9 },
                    .{ rush.land - 2, gy - 13 },
                    ink.ease_in(float(a -| 8) / 12),
                    12,
                );
            }
        }

        vampire_sets.focus(
            c.*,
            hold_focus_center(t, rush),
            vampire_sets.focus_pad,
            hold_focus(t, rush),
            .dusk,
            t,
        );

        // the body: the ward pose trembling as it fills, crouched and darkening at full,
        // gone in the burst, then grown back out of a silhouette in the spiral
        if (t < gather_in) {
            const frame: usize = switch (t) {
                0...1 => 0,
                2...hold_start - 1 => 1,
                hold_start...charge_full - 1 => 2 + (t / 4) % 2,
                else => 1,
            };
            const trembling = t > charge_full - 12 and t < charge_full and t % 2 == 0;
            const shake: f64 = if (trembling) 1 else 0;
            vampire_sets.fx_shadow(c.*, hold_cx, gy, 6);
            if (t < charge_full) {
                try cast.vampire.put(env.arena, c.*, frame, hold_cx + shake, gy, .{});
                if (t >= hold_start) {
                    vampire_sets.eyes_flare(c.*, cast.vampire, frame, hold_cx + shake, gy);
                }
            } else {
                try rush_rig.put(env.arena, c.*, 1, hold_cx, gy, .{});
                form_fx.ghost(c.*, rush_rig, 1, hold_cx, gy, .navy, float(t - charge_full) / 6);
                vampire_sets.eyes_flare(c.*, rush_rig, 1, hold_cx, gy);
            }
        } else if (t < burst_at + 3) {
            const age = t - gather_in;
            form_fx.ghost(c.*, rush_rig, 2, hold_cx, gy, .ink, 0.8 - float(age) * 0.25);
            vampire_sets.coat_burst(c.*, hold_cx, gy - 12, age, 11);
            vampire_sets.coat_burst(c.*, hold_cx + 4, gy - 6, age, 12);
        } else if (ink.since(t, rush.reform() + 2)) |age| {
            vampire_sets.fx_shadow(c.*, rush.land, gy, @min(6, 2 + float(age) * 0.6));
            const frame: usize = switch (age) {
                0...3 => 3,
                4...8 => 4,
                else => 5,
            };
            if (age < 4) {
                vampire_sets.body_above(c.*, rush_rig, 3, rush.land, gy, gy + 2, .navy, true);
                try rush_rig.put(
                    env.arena,
                    c.*,
                    3,
                    rush.land,
                    gy,
                    .{ .flip = true, .keep = float(age) / 4 },
                );
            } else try rush_rig.put(env.arena, c.*, frame, rush.land, gy, .{ .flip = true });
            if (age < 9) vampire_sets.coat_burst(c.*, rush.land, gy - 12, age, 14);
            swarm.rush.whole(c.*, rush.land, gy, age, t);
            const face = rush_rig.mark("face", frame, rush.land, gy);
            const eye_x = rush.land - (face.x - rush.land);
            if (age < 10 and age % 3 != 2) {
                c.put(eye_x - 1, face.y, .red);
                c.put(eye_x - 2, face.y - 1, .pink);
            }
        }

        // the full charge flash: a ring of light out of the body and a star
        if (ink.since(t, charge_full)) |age| swarm.charge.flash(c.*, hold_cx, gy, age);

        const scarred = @min(front, rush.land) - hold_cx - 4;
        if (t >= burst_at and t < rush.reform() + 24) {
            const dried = float(t -| rush.end()) / swarm.rush.scar_frames;
            swarm.rush.scar(c.*, hold_side, scarred, 1 - std.math.clamp(dried, 0, 1));
        }
        if (t >= burst_at and t < rush.end() + 2) {
            swarm.rush.streaks(c.*, hold_side, front - hold_cx, t);
        }

        // the rush trail: a ribbon of night along the path, its ground shadow, motes shed
        if (t >= burst_at and t < rush.reform() + 16) {
            const fade = 1 - std.math.clamp(float(t -| rush.end()) / 14, 0, 1);
            const to = @min(front - 6, rush.land) - hold_cx;
            swarm.rush.ribbon(c.*, hold_side, front - hold_cx, to, t, fade);
        }
        for (0..hold_bats) |b| {
            const at = hold_at(t, b, rush) orelse continue;
            if (t >= gather_in or at[1] >= gy - 12 - 2.5 * float(b / 10)) {
                const before = hold_at(t -| 1, b, rush) orelse .{ at[0] - 5, at[1] };
                fly(c.*, at, before, t, b);
            }
        }
        for (0..hold_bats) |b| edge_wake(
            c.*,
            HoldPath{ .b = b, .rush = rush },
            t,
            hold_born(b),
            b + 60,
        );

        // charge motes drawn in from far out, more and faster as it fills
        if (charging) {
            swarm.charge.motes(c.*, hold_cx, gy, t, charge);
        }
        if (ink.since(t, rush.reform() + 4)) |age| {
            var p: usize = 10;
            while (p < 40) : (p += 8) if (ink.since(age, p)) |pa| ink.pop(
                c.*,
                rush.land - 2,
                gy - 13,
                pa,
            );
        }
        vampire_sets.shield(c.*, here, gy, fed, t, .front);
    }
    return out;
}

fn rush1(env: Env) ![]Canvas {
    return ward_hold_strip(env, 1);
}

fn rush2(env: Env) ![]Canvas {
    return ward_hold_strip(env, 2);
}

fn rush3(env: Env) ![]Canvas {
    return ward_hold_strip(env, 3);
}

const w = vampire_sets.side_w;
const h = vampire_sets.side_h;
const n = vampire_sets.frames;

pub const strips = [_]FormStrip{
    .{ .name = "set_flick", .frames = n, .make = flick, .w = w, .h = h },
    .{ .name = "set_flick2", .frames = n, .make = flick2, .w = w, .h = h },
    .{ .name = "set_flick3", .frames = n, .make = flick3, .w = w, .h = h },
    .{ .name = "set_cloud", .frames = n, .make = cloud, .w = w, .h = h },
    .{ .name = "set_cloud2", .frames = n, .make = cloud2, .w = w, .h = h },
    .{ .name = "set_cloud3", .frames = n, .make = cloud3, .w = w, .h = h },
    .{ .name = "set_ward", .frames = n, .make = ward, .w = w, .h = h },
    .{ .name = "set_rush1", .frames = hold_frames, .make = rush1, .w = w, .h = h },
    .{ .name = "set_rush2", .frames = hold_frames, .make = rush2, .w = w, .h = h },
    .{ .name = "set_rush3", .frames = hold_frames, .make = rush3, .w = w, .h = h },
};
