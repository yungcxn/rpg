//! the mobs' specialties over the mob table: lawn, roll, fetch, turn and tripod legs

const grid = @import("../../world/overworld/grid.zig");
const types = @import("types.zig");
const kinds = @import("kinds.zig");
const Knock = @import("Roll.zig");
const engine = @import("engine");

pub const push_fade = 0.82;
pub const home_margin = 6;
pub const stray_dot_ticks = 3;

pub const Ring = struct { center: @Vector(2, f32), radius: f32 };

pub fn lawn(r: anytype, i: usize) Ring {
    const l = r.row(i).lawn.?;
    const lead = r.herd.leader(r, i) orelse return .{
        .center = home_middle(r, i),
        .radius = l.lone_px,
    };
    return .{ .center = home_middle(r, lead), .radius = l.herd_px };
}

pub fn home_middle(r: anytype, i: usize) @Vector(2, f32) {
    const half = r.row(i).size / 2;
    return .{ r.home[i][0] + half, r.home[i][1] + half };
}

pub fn outside(r: anytype, i: usize) bool {
    const ring = lawn(r, i);
    return engine.vecmath.distance(r.middle(i), ring.center) > ring.radius;
}

pub fn lawn_blocks(r: anytype, i: usize, v: @Vector(2, f32)) bool {
    const ring = lawn(r, i);
    const m = r.middle(i);
    const next = engine.vecmath.distance(m + v, ring.center);
    return next > ring.radius and next > engine.vecmath.distance(m, ring.center);
}

pub fn brake(r: anytype, i: usize, l: kinds.Lawn) types.Event {
    r.state[i] = .open;
    r.timer[i] = l.brake;
    r.aim[i] = .{ 0, 0 };
    return .brake;
}

pub fn knocked_out(r: anytype, i: usize, l: kinds.Lawn) ?types.Event {
    if (!outside(r, i)) return null;
    r.state[i] = .blind;
    r.timer[i] = l.blind;
    if (r.herd.leader(r, i) != null) r.herd.set_stray(i, true);
    return .blind;
}

pub fn blind(r: anytype, i: usize, l: kinds.Lawn, solid: *const grid.Tiles.Solid) void {
    r.move(i, r.aim[i], solid);
    r.aim[i] = engine.vecmath.scale(r.aim[i], push_fade);
    if (r.timer[i] % l.turn_ticks == 0) r.face[i] = .{ -r.face[i][1], r.face[i][0] };
    if (r.timer[i] == 0) r.state[i] = .patrol;
}

pub fn homecoming(r: anytype, i: usize) void {
    if (r.herd.is_stray(i) and !outside(r, i)) r.herd.set_stray(i, false);
}

pub fn fetch_start(r: anytype, i: usize, d: kinds.Shed, stray: usize) types.Event {
    r.herd.release_others(i, stray);
    r.state[i] = .fetch;
    r.timer[i] = d.ticks;
    r.aim[i] = .{ 0, 0 };
    return .fetch;
}

pub fn fetching(
    r: anytype,
    i: usize,
    d: kinds.Shed,
    solid: *const grid.Tiles.Solid,
) ?types.Event {
    const stray = r.herd.nearest_stray(r, i) orelse {
        r.state[i] = .chase;
        return null;
    };
    const m = r.middle(i);
    const sm = r.middle(stray);
    r.face[i] = engine.vecmath.unit(sm - m);
    if (engine.vecmath.distance(m, sm) > d.reach) {
        if (r.timer[i] == 0) {
            r.herd.release(stray);
            r.state[i] = .chase;
            return null;
        }
        r.move(i, engine.vecmath.scale(r.face[i], d.speed), solid);
        return null;
    }
    const ring = lawn(r, stray);
    r.bump[i] = @intCast(stray);
    _ = r.hit(stray, m, d.stray_harm, 0);
    if (r.alive(stray)) {
        r.herd.set_stray(stray, false);
        const over = engine.vecmath.distance(sm, ring.center) - ring.radius + home_margin;
        const run = r.row(stray).run;
        r.state[stray] = .patrol;
        r.timer[stray] = 0;
        r.aim[stray] = engine.vecmath.unit(ring.center - sm);
        r.herd.drive(stray, @intFromFloat(@min(255, @ceil(@max(over, 0) / run))));
    }
    if (r.hit(i, sm, d.self_harm, 0) != .down) {
        r.state[i] = .recover;
        r.timer[i] = d.recover;
        r.aim[i] = .{ 0, 0 };
    }
    return .bump;
}

pub fn gap_ahead(
    r: anytype,
    i: usize,
    axis: usize,
    sign: f32,
    speed: i32,
    solid: *const grid.Tiles.Solid,
) i32 {
    const base = r.base_of(i);
    var reach = speed;
    while (reach > 0) : (reach -= 1) {
        var b = base;
        b[axis] += sign * @as(f32, @floatFromInt(reach));
        if (grid.Tiles.first_solid_in(solid, b) == null) return reach;
    }
    return 0;
}

pub fn roll_start(r: anytype, i: usize, f: kinds.Freewheel, away: @Vector(2, f32)) void {
    const axis: usize = if (@abs(away[0]) >= @abs(away[1])) 0 else 1;
    const ahead: [2]f32 = away;
    var dir = [2]f32{ 0, 0 };
    dir[axis] = if (ahead[axis] >= 0) f.speed else -f.speed;
    r.state[i] = .roll;
    r.timer[i] = f.ticks;
    r.aim[i] = dir;
}

pub fn rolling(
    r: anytype,
    i: usize,
    f: kinds.Freewheel,
    recover: u16,
    solid: *const grid.Tiles.Solid,
) ?types.Event {
    const aim: [2]f32 = r.aim[i];
    const axis: usize = if (aim[0] != 0) 0 else 1;
    const sign: f32 = if (aim[axis] > 0) 1 else -1;
    const speed: i32 = @intFromFloat(f.speed);
    const s = Knock.step(speed, gap_ahead(r, i, axis, sign, speed, solid));
    const moved = sign * @as(f32, @floatFromInt(s.moved));
    if (axis == 0) r.pos[i][0] += moved else r.pos[i][1] += moved;
    r.walked[i] = s.moved > 0;
    const m = r.middle(i);
    for (0..r.n) |j| {
        if (j == i or !r.alive(j) or !engine.vecmath.overlaps(r.body_of(i), r.body_of(j))) continue;
        r.bump[i] = @intCast(j);
        _ = r.hit(j, m, f.slam_harm, f.slam_poise);
        return stop(r, i, f, m, f.stun, .bump);
    }
    if (s.stopped) return stop(r, i, f, m, f.stun, .slam);
    if (r.timer[i] == 0) {
        r.state[i] = .recover;
        r.timer[i] = recover;
        r.aim[i] = .{ 0, 0 };
    }
    return null;
}

fn stop(
    r: anytype,
    i: usize,
    f: kinds.Freewheel,
    m: @Vector(2, f32),
    ticks: u16,
    e: types.Event,
) types.Event {
    r.state[i] = .open;
    if (r.hit(i, m, f.slam_harm, 0) != .down) {
        r.state[i] = .open;
        r.timer[i] = ticks;
        r.aim[i] = .{ 0, 0 };
    }
    return e;
}

pub fn rolled_into(r: anytype, i: usize, recover: u16) void {
    r.state[i] = .recover;
    r.timer[i] = recover;
    r.aim[i] = .{ 0, 0 };
}

pub fn side_of(away: @Vector(2, f32), face: @Vector(2, f32), limit: f32) bool {
    return @abs(@reduce(.Add, away * face)) <= limit;
}

pub fn turnabout(
    r: anytype,
    i: usize,
    t: kinds.Turnabout,
    b: kinds.Blast,
    away: @Vector(2, f32),
) bool {
    if (r.state[i] != .brace and r.state[i] != .hiss) return false;
    const cone = r.blasters.cone(i);
    if (!side_of(away, cone, t.side)) return false;
    const from = @Vector(2, f32){ -away[0], -away[1] };
    const turn_left = @Vector(2, f32){ -cone[1], cone[0] };
    const dot = @reduce(.Add, turn_left * from);
    const to = if (dot < 0) turn_left else @Vector(2, f32){ cone[1], -cone[0] };
    r.blasters.face_toward(i, to);
    r.face[i] = to;
    r.state[i] = .turn;
    r.timer[i] = b.turn;
    return true;
}

pub fn footing(
    r: anytype,
    i: usize,
    f: kinds.Footing,
    c: *const kinds.KindRow,
    away: @Vector(2, f32),
) ?types.Hit {
    if (!r.walked[i]) return null;
    const row = r.tripods.at(i);
    row.legs += 1;
    row.leg_clock = f.window;
    if (row.legs < f.legs) return .slipped;
    row.legs = 0;
    row.leg_clock = 0;
    r.state[i] = .flipped;
    r.timer[i] = c.flip;
    r.poise[i] = c.poise;
    r.poise_rest[i] = 0;
    r.aim[i] = engine.vecmath.scale(away, 1.8);
    r.drop_count(i);
    return .toppled;
}

pub fn tick_legs(r: anytype, i: usize) void {
    const row = r.tripods.at(i);
    if (row.leg_clock == 0) return;
    row.leg_clock -= 1;
    if (row.leg_clock == 0) row.legs = 0;
}
