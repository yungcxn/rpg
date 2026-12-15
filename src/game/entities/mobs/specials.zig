//! the mobs' specialties over the mob table: lawn, roll, fetch, turn and tripod legs

const world_grid = @import("../../world/grid.zig");
const types = @import("types.zig");
const kinds = @import("kinds.zig");
const Roll = @import("Roll.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const Mobs = @import("../Mobs.zig");

pub const push_fade = 0.82;
pub const home_margin = 6;
pub const stray_dot_ticks = 3;

pub const Ring = struct { center: @Vector(2, f32), radius: f32 };

pub fn lawn(mobs: *const Mobs, i: usize) Ring {
    const lawn_rules = mobs.row(i).lawn.?;
    const lead = mobs.herd.leader(mobs, i) orelse return .{
        .center = home_middle(mobs, i),
        .radius = lawn_rules.lone_px,
    };
    return .{ .center = home_middle(mobs, lead), .radius = lawn_rules.herd_px };
}

pub fn home_middle(mobs: *const Mobs, i: usize) @Vector(2, f32) {
    const half = mobs.row(i).size / 2;
    return .{ mobs.home[i][0] + half, mobs.home[i][1] + half };
}

pub fn outside(mobs: *const Mobs, i: usize) bool {
    const ring = lawn(mobs, i);
    return engine_vecmath.distance(mobs.middle(i), ring.center) > ring.radius;
}

pub fn lawn_blocks(mobs: *const Mobs, i: usize, step: @Vector(2, f32)) bool {
    const ring = lawn(mobs, i);
    const mid = mobs.middle(i);
    const next = engine_vecmath.distance(mid + step, ring.center);
    return next > ring.radius and next > engine_vecmath.distance(mid, ring.center);
}

pub fn brake(mobs: *Mobs, i: usize, lawn_rules: kinds.Lawn) types.Event {
    mobs.state[i] = .open;
    mobs.timer[i] = lawn_rules.brake;
    mobs.aim[i] = .{ 0, 0 };
    return .brake;
}

pub fn knocked_out(mobs: *Mobs, i: usize, lawn_rules: kinds.Lawn) ?types.Event {
    if (!outside(mobs, i)) return null;
    mobs.state[i] = .blind;
    mobs.timer[i] = lawn_rules.blind;
    if (mobs.herd.leader(mobs, i) != null) mobs.herd.set_stray(i, true);
    return .blind;
}

pub fn blind(
    mobs: *Mobs,
    i: usize,
    lawn_rules: kinds.Lawn,
    solid: *const world_grid.Tiles.Solid,
) void {
    mobs.move(i, mobs.aim[i], solid);
    mobs.aim[i] = engine_vecmath.scale(mobs.aim[i], push_fade);
    if (mobs.timer[i] % lawn_rules.turn_ticks == 0) {
        mobs.face[i] = .{ -mobs.face[i][1], mobs.face[i][0] };
    }
    if (mobs.timer[i] == 0) mobs.state[i] = .patrol;
}

pub fn homecoming(mobs: *Mobs, i: usize) void {
    if (mobs.herd.is_stray(i) and !outside(mobs, i)) mobs.herd.set_stray(i, false);
}

pub fn fetch_start(mobs: *Mobs, i: usize, shed: kinds.Shed, stray: usize) types.Event {
    mobs.herd.release_others(i, stray);
    mobs.state[i] = .fetch;
    mobs.timer[i] = shed.ticks;
    mobs.aim[i] = .{ 0, 0 };
    return .fetch;
}

pub fn fetching(
    mobs: *Mobs,
    i: usize,
    shed: kinds.Shed,
    solid: *const world_grid.Tiles.Solid,
) ?types.Event {
    const stray = mobs.herd.nearest_stray(mobs, i) orelse {
        mobs.state[i] = .chase;
        return null;
    };
    const mid = mobs.middle(i);
    const stray_mid = mobs.middle(stray);
    mobs.face[i] = engine_vecmath.unit(stray_mid - mid);
    if (engine_vecmath.distance(mid, stray_mid) > shed.reach) {
        if (mobs.timer[i] == 0) {
            mobs.herd.release(stray);
            mobs.state[i] = .chase;
            return null;
        }
        mobs.move(i, engine_vecmath.scale(mobs.face[i], shed.speed), solid);
        return null;
    }
    const ring = lawn(mobs, stray);
    mobs.bump[i] = @intCast(stray);
    _ = mobs.hit(stray, mid, shed.stray_harm, 0);
    if (mobs.alive(stray)) {
        mobs.herd.set_stray(stray, false);
        const over = engine_vecmath.distance(stray_mid, ring.center) - ring.radius + home_margin;
        const run = mobs.row(stray).run;
        mobs.state[stray] = .patrol;
        mobs.timer[stray] = 0;
        mobs.aim[stray] = engine_vecmath.unit(ring.center - stray_mid);
        const drive_ticks = @ceil(@max(over, 0) / run);
        mobs.herd.drive(stray, @intFromFloat(@min(255, drive_ticks)));
    }
    if (mobs.hit(i, stray_mid, shed.self_harm, 0) != .down) {
        mobs.state[i] = .recover;
        mobs.timer[i] = shed.recover;
        mobs.aim[i] = .{ 0, 0 };
    }
    return .bump;
}

pub fn gap_ahead(
    mobs: *const Mobs,
    i: usize,
    axis: usize,
    sign: f32,
    speed: i32,
    solid: *const world_grid.Tiles.Solid,
) i32 {
    const base = mobs.base_of(i);
    var reach = speed;
    while (reach > 0) : (reach -= 1) {
        var moved = base;
        moved[axis] += sign * @as(f32, @floatFromInt(reach));
        if (world_grid.Tiles.first_solid_in(solid, moved) == null) return reach;
    }
    return 0;
}

pub fn roll_start(mobs: *Mobs, i: usize, freewheel: kinds.Freewheel, away: @Vector(2, f32)) void {
    const axis: usize = if (@abs(away[0]) >= @abs(away[1])) 0 else 1;
    const ahead: [2]f32 = away;
    var dir = [2]f32{ 0, 0 };
    dir[axis] = if (ahead[axis] >= 0) freewheel.speed else -freewheel.speed;
    mobs.state[i] = .roll;
    mobs.timer[i] = freewheel.ticks;
    mobs.aim[i] = dir;
}

pub fn rolling(
    mobs: *Mobs,
    i: usize,
    freewheel: kinds.Freewheel,
    recover: u16,
    solid: *const world_grid.Tiles.Solid,
) ?types.Event {
    const aim: [2]f32 = mobs.aim[i];
    const axis: usize = if (aim[0] != 0) 0 else 1;
    const sign: f32 = if (aim[axis] > 0) 1 else -1;
    const speed: i32 = @intFromFloat(freewheel.speed);
    const roll_step = Roll.step(speed, gap_ahead(mobs, i, axis, sign, speed, solid));
    const moved = sign * @as(f32, @floatFromInt(roll_step.moved));
    if (axis == 0) mobs.pos[i][0] += moved else mobs.pos[i][1] += moved;
    mobs.walked[i] = roll_step.moved > 0;
    const mid = mobs.middle(i);
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        if (!engine_vecmath.overlaps(mobs.body_of(i), mobs.body_of(j))) continue;
        mobs.bump[i] = @intCast(j);
        _ = mobs.hit(j, mid, freewheel.slam_harm, freewheel.slam_poise);
        return stop(mobs, i, freewheel, mid, freewheel.stun, .bump);
    }
    if (roll_step.stopped) return stop(mobs, i, freewheel, mid, freewheel.stun, .slam);
    if (mobs.timer[i] == 0) {
        mobs.state[i] = .recover;
        mobs.timer[i] = recover;
        mobs.aim[i] = .{ 0, 0 };
    }
    return null;
}

fn stop(
    mobs: *Mobs,
    i: usize,
    freewheel: kinds.Freewheel,
    mid: @Vector(2, f32),
    ticks: u16,
    event: types.Event,
) types.Event {
    mobs.state[i] = .open;
    if (mobs.hit(i, mid, freewheel.slam_harm, 0) != .down) {
        mobs.state[i] = .open;
        mobs.timer[i] = ticks;
        mobs.aim[i] = .{ 0, 0 };
    }
    return event;
}

pub fn rolled_into(mobs: *Mobs, i: usize, recover: u16) void {
    mobs.state[i] = .recover;
    mobs.timer[i] = recover;
    mobs.aim[i] = .{ 0, 0 };
}

pub fn side_of(away: @Vector(2, f32), face: @Vector(2, f32), limit: f32) bool {
    return @abs(@reduce(.Add, away * face)) <= limit;
}

pub fn turnabout(
    mobs: *Mobs,
    i: usize,
    turn_rules: kinds.Turnabout,
    blast: kinds.Blast,
    away: @Vector(2, f32),
) bool {
    if (mobs.state[i] != .brace and mobs.state[i] != .hiss) return false;
    const cone = mobs.blasters.cone(i);
    if (!side_of(away, cone, turn_rules.side)) return false;
    const from = @Vector(2, f32){ -away[0], -away[1] };
    const turn_left = @Vector(2, f32){ -cone[1], cone[0] };
    const dot = @reduce(.Add, turn_left * from);
    const to = if (dot < 0) turn_left else @Vector(2, f32){ cone[1], -cone[0] };
    mobs.blasters.face_toward(i, to);
    mobs.face[i] = to;
    mobs.state[i] = .turn;
    mobs.timer[i] = blast.turn;
    return true;
}

pub fn footing(
    mobs: *Mobs,
    i: usize,
    foot_rules: kinds.Footing,
    kind: *const kinds.KindRow,
    away: @Vector(2, f32),
) ?types.Hit {
    if (!mobs.walked[i]) return null;
    const row = mobs.tripods.at(i);
    row.legs += 1;
    row.leg_clock = foot_rules.window;
    if (row.legs < foot_rules.legs) return .slipped;
    row.legs = 0;
    row.leg_clock = 0;
    mobs.state[i] = .flipped;
    mobs.timer[i] = kind.flip;
    mobs.poise[i] = kind.poise;
    mobs.poise_rest[i] = 0;
    mobs.aim[i] = engine_vecmath.scale(away, 1.8);
    mobs.drop_count(i);
    return .toppled;
}

pub fn tick_legs(mobs: *Mobs, i: usize) void {
    const row = mobs.tripods.at(i);
    if (row.leg_clock == 0) return;
    row.leg_clock -= 1;
    if (row.leg_clock == 0) row.legs = 0;
}
