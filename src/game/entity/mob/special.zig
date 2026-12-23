//! the mobs' specialties over the mob table: lawn, roll, fetch, turn and tripod legs

const world_grid = @import("../../world/grid.zig");
const entity_mob = @import("../mob.zig");
const mob_kind = @import("kind.zig");
const Roll = @import("Roll.zig");
const fixed = @import("engine:fixed.zig");
const Mobs = @import("../Mobs.zig");

// hundredths of a push (a stagger, a knock, a blind run) kept from one tick to the next
pub const push_keep = 82;
const home_margin = fixed.sub(6);
const topple_push = fixed.sub(1.8);
pub const stray_dot_ticks = 3;

pub const Ring = struct { center: @Vector(2, i32), radius: i32 };

pub fn lawn(mobs: *const Mobs, i: usize) Ring {
    const lawn_rules = mobs.row(i).lawn.?;
    const lead = mobs.herd.leader(mobs, i) orelse return .{
        .center = mobs.home_middle(i),
        .radius = lawn_rules.lone,
    };
    return .{ .center = mobs.home_middle(lead), .radius = lawn_rules.herd };
}

pub fn outside(mobs: *const Mobs, i: usize) bool {
    const ring = lawn(mobs, i);
    return !fixed.within(mobs.middle(i), ring.center, ring.radius);
}

pub fn lawn_blocks(mobs: *const Mobs, i: usize, step: @Vector(2, i32)) bool {
    const ring = lawn(mobs, i);
    const mid = mobs.middle(i);
    const next = fixed.squared(mid + step - ring.center);
    const radius_squared = @as(i64, ring.radius) * ring.radius;
    return next > radius_squared and next > fixed.squared(mid - ring.center);
}

pub fn brake(mobs: *Mobs, i: usize, lawn_rules: mob_kind.Lawn) entity_mob.Event {
    mobs.state[i] = .open;
    mobs.timer[i] = lawn_rules.brake;
    mobs.aim[i] = .{ 0, 0 };
    // the grazer's own way: its charge led over the lawn's edge
    mobs.shield[i].crack();
    return .brake;
}

pub fn knocked_out(mobs: *Mobs, i: usize, lawn_rules: mob_kind.Lawn) ?entity_mob.Event {
    if (!outside(mobs, i)) return null;
    mobs.state[i] = .blind;
    mobs.timer[i] = lawn_rules.blind;
    if (mobs.herd.leader(mobs, i) != null) mobs.herd.set_stray(i, true);
    return .blind;
}

pub fn blind(
    mobs: *Mobs,
    i: usize,
    lawn_rules: mob_kind.Lawn,
    solid: *const world_grid.Tiles.Solid,
) void {
    mobs.move(i, mobs.aim[i], solid);
    mobs.aim[i] = fixed.hundredths(mobs.aim[i], push_keep);
    if (mobs.timer[i] % lawn_rules.turn_ticks == 0) {
        mobs.face[i] = .{ -mobs.face[i][1], mobs.face[i][0] };
    }
    if (mobs.timer[i] == 0) mobs.state[i] = .patrol;
}

pub fn homecoming(mobs: *Mobs, i: usize) void {
    if (mobs.herd.is_stray(i) and !outside(mobs, i)) mobs.herd.set_stray(i, false);
}

pub fn fetch_start(mobs: *Mobs, i: usize, shed: mob_kind.Shed, stray: usize) entity_mob.Event {
    mobs.herd.release_others(i, stray);
    mobs.state[i] = .fetch;
    mobs.timer[i] = shed.ticks;
    mobs.aim[i] = .{ 0, 0 };
    return .fetch;
}

pub fn fetching(
    mobs: *Mobs,
    i: usize,
    shed: mob_kind.Shed,
    solid: *const world_grid.Tiles.Solid,
) ?entity_mob.Event {
    const stray = mobs.herd.nearest_stray(mobs, i) orelse {
        mobs.state[i] = .chase;
        return null;
    };
    const mid = mobs.middle(i);
    const stray_mid = mobs.middle(stray);
    mobs.face[i] = fixed.unit(stray_mid - mid);
    if (!fixed.within(mid, stray_mid, shed.reach)) {
        if (mobs.timer[i] == 0) {
            mobs.herd.release(stray);
            mobs.state[i] = .chase;
            return null;
        }
        mobs.move(i, fixed.scale(mobs.face[i], shed.speed), solid);
        return null;
    }
    const ring = lawn(mobs, stray);
    mobs.bump[i] = @intCast(stray);
    _ = mobs.hit(stray, mid, shed.stray_harm, 0);
    if (mobs.alive(stray)) {
        mobs.herd.set_stray(stray, false);
        const over = fixed.distance(stray_mid, ring.center) - ring.radius + home_margin;
        const run = mobs.row(stray).run;
        mobs.state[stray] = .patrol;
        mobs.timer[stray] = 0;
        mobs.aim[stray] = fixed.unit(ring.center - stray_mid);
        const drive_ticks = @divFloor(@max(over, 0) + run - 1, run);
        mobs.herd.drive(stray, @intCast(@min(255, drive_ticks)));
    }
    if (mobs.hit(i, stray_mid, shed.self_harm, 0) != .down) {
        mobs.state[i] = .recover;
        mobs.timer[i] = shed.recover;
        mobs.aim[i] = .{ 0, 0 };
        // the collie's own way: a stray it had to run into; after the harm, else the third ends it
        mobs.shield[i].crack();
    }
    return .bump;
}

fn gap_ahead(
    mobs: *const Mobs,
    i: usize,
    axis: usize,
    sign: i32,
    speed: i32,
    solid: *const world_grid.Tiles.Solid,
) i32 {
    const base = mobs.base_of(i);
    var reach = speed;
    while (reach > 0) : (reach -= 1) {
        var moved = base;
        moved[axis] += sign * reach;
        if (world_grid.Tiles.first_solid_in(solid, moved) == null) return reach;
    }
    return 0;
}

pub fn roll_start(
    mobs: *Mobs,
    i: usize,
    freewheel: mob_kind.Freewheel,
    away: @Vector(2, i32),
) void {
    const across = @abs(away[0]) >= @abs(away[1]);
    const along = if (across) away[0] else away[1];
    const speed = if (along >= 0) freewheel.speed else -freewheel.speed;
    mobs.state[i] = .roll;
    mobs.timer[i] = freewheel.ticks;
    mobs.aim[i] = fixed.from_px(if (across) .{ speed, 0 } else .{ 0, speed });
}

pub fn rolling(
    mobs: *Mobs,
    i: usize,
    freewheel: mob_kind.Freewheel,
    recover: u16,
    solid: *const world_grid.Tiles.Solid,
) ?entity_mob.Event {
    const aim = mobs.aim[i];
    const axis: usize = if (aim[0] != 0) 0 else 1;
    const sign: i32 = if ((if (axis == 0) aim[0] else aim[1]) > 0) 1 else -1;
    const speed = freewheel.speed;
    const roll_step = Roll.step(speed, gap_ahead(mobs, i, axis, sign, speed, solid));
    const moved = sign * roll_step.moved * fixed.one;
    mobs.pos[i] += if (axis == 0) @Vector(2, i32){ moved, 0 } else .{ 0, moved };
    mobs.walked[i] = roll_step.moved > 0;
    const mid = mobs.middle(i);
    for (0..mobs.n) |j| {
        if (j == i or !mobs.alive(j)) continue;
        if (!fixed.overlaps(mobs.body_of(i), mobs.body_of(j))) continue;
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
    freewheel: mob_kind.Freewheel,
    mid: @Vector(2, i32),
    ticks: u16,
    event: entity_mob.Event,
) entity_mob.Event {
    mobs.state[i] = .open;
    if (mobs.hit(i, mid, freewheel.slam_harm, 0) != .down) {
        mobs.state[i] = .open;
        mobs.timer[i] = ticks;
        mobs.aim[i] = .{ 0, 0 };
        // the crab's own way: its roll slammed; after the harm, else the third crack ends it
        mobs.shield[i].crack();
    }
    return event;
}

pub fn rolled_into(mobs: *Mobs, i: usize, recover: u16) void {
    mobs.state[i] = .recover;
    mobs.timer[i] = recover;
    mobs.aim[i] = .{ 0, 0 };
}

/// ways `one` long whose dot (a share of `one` squared) is within `limit` (a cos times `one`) of
/// square
pub fn side_of(away: @Vector(2, i32), face: @Vector(2, i32), limit: i32) bool {
    return @abs(fixed.dot(away, face)) <= @as(i64, limit) * fixed.one;
}

pub fn turnabout(
    mobs: *Mobs,
    i: usize,
    turn_rules: mob_kind.Turnabout,
    blast: mob_kind.Blast,
    away: @Vector(2, i32),
) bool {
    if (mobs.state[i] != .brace and mobs.state[i] != .hiss) return false;
    const cone = mobs.blasters.cone(i);
    if (!side_of(away, cone, turn_rules.side)) return false;
    const turn_left = @Vector(2, i32){ -cone[1], cone[0] };
    const to = if (fixed.dot(turn_left, -away) < 0)
        turn_left
    else
        @Vector(2, i32){ cone[1], -cone[0] };
    mobs.blasters.face_toward(i, to);
    mobs.face[i] = to;
    mobs.state[i] = .turn;
    mobs.timer[i] = blast.turn;
    return true;
}

pub fn footing(
    mobs: *Mobs,
    i: usize,
    foot_rules: mob_kind.Footing,
    kind_row: *const mob_kind.KindRow,
    away: @Vector(2, i32),
) ?entity_mob.Hit {
    if (!mobs.walked[i]) return null;
    const row = mobs.tripods.at(i);
    row.legs += 1;
    row.leg_clock = foot_rules.window;
    if (row.legs < foot_rules.legs) return .slipped;
    row.legs = 0;
    row.leg_clock = 0;
    mobs.state[i] = .flipped;
    mobs.timer[i] = kind_row.flip;
    mobs.poise[i] = kind_row.poise;
    mobs.poise_rest[i] = 0;
    mobs.aim[i] = fixed.scale(away, topple_push);
    mobs.drop_count(i);
    return .toppled;
}

pub fn tick_legs(mobs: *Mobs, i: usize) void {
    const row = mobs.tripods.at(i);
    if (row.leg_clock == 0) return;
    row.leg_clock -= 1;
    if (row.leg_clock == 0) row.legs = 0;
}
