//! a mob's state machine: each tick its state (patrol, chase, lunge, the kind's own) acts and steps

const std = @import("std");
const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const special = @import("special.zig");
const decoy = @import("decoy.zig");
const mob = @import("../mob.zig");
const kind = @import("kind.zig");
const collie_drive = @import("collie_drive.zig");
const stale_px = 1.5 * Mobs.tile_px;
pub const patrol_radius = 36.0;
const circle_steer = 2;
const circle_loose = 1.5;
const wander_ticks = 150;
const Herd = @import("Herd.zig");
const EngineRng = @import("engine:Rng.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const patrol_speed = 0.35;

/// what a mob's turn sees: its attack, where it is, the target, the tick and the walls
const Turn = struct {
    mobs: *Mobs,
    i: usize,
    attack: *const kind.Attack,
    mid: @Vector(2, f32),
    to: @Vector(2, f32),
    dist: f32,
    target: @Vector(2, f32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
};

// the mob acts by its state; the big states have a fn each over the turn's view
pub fn act(
    mobs: *Mobs,
    comptime row: kind.KindRow,
    i: usize,
    target: @Vector(2, f32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
) ?mob.Event {
    const attack = row.attack(mobs.pick[i]);
    const mid = mobs.middle(i);
    const to = target - mid;
    const dist = engine_vecmath.len(to);

    mobs.walked[i] = false;
    mobs.bump[i] = Mobs.no_bump;
    const before = mobs.timer[i];
    mobs.timer[i] -|= 1;
    if (row.footing != null) special.tick_legs(mobs, i);
    if (row.lawn != null) special.homecoming(mobs, i);
    if (row.winding) _ = mobs.reels[i].tick();
    mobs.fatigue[i].tick();
    if (row.herd == .member) mobs.herd.tick_call(i);
    if (mobs.poise_rest[i] > 0) {
        mobs.poise_rest[i] -= 1;
        if (mobs.poise_rest[i] == 0) mobs.poise[i] = row.poise;
    }

    if (row.shed) |shed| switch (mobs.state[i]) {
        .patrol, .alert, .chase => if (mobs.herd.nearest_stray(mobs, i)) |stray| {
            return special.fetch_start(mobs, i, shed, stray);
        },
        .fetch => return special.fetching(mobs, i, shed, solid),
        else => {},
    };
    if (row.blast) |blast| switch (mobs.state[i]) {
        .patrol, .alert, .chase => {
            if (engine_vecmath.distance(mobs.pos[i], mobs.home[i]) > patrol_speed) {
                step_toward(mobs, i, mobs.home[i], patrol_speed, solid);
                return null;
            }
            mobs.pos[i] = mobs.home[i];
            brace(mobs, i, blast, tick);
            return null;
        },
        .brace, .hiss, .bang, .vent, .turn => return braced(mobs, row, blast, i, to, dist, tick),
        .down => return if (blast.ring_harm > 0 and before == 1) .ring else null,
        else => {},
    };
    if (row.decoy) |lure| switch (mobs.state[i]) {
        .windup => if (decoy.flying_in(mobs, i, lure)) |_| return decoy.jam(mobs, i, lure),
        .file => return decoy.filing(mobs, i),
        else => {},
    };
    if (row.beam) |beam| switch (mobs.state[i]) {
        .patrol, .alert, .chase, .plant, .count, .burst, .cool, .fold => {
            return stalk(mobs, row, beam, i, target, tick, solid, cover);
        },
        else => {},
    };

    const turn: Turn = .{
        .mobs = mobs,
        .i = i,
        .attack = attack,
        .mid = mid,
        .to = to,
        .dist = dist,
        .target = target,
        .tick = tick,
        .solid = solid,
    };
    switch (mobs.state[i]) {
        .down => {},
        .patrol => return patrol(turn, row),
        .alert => {
            mobs.face[i] = engine_vecmath.unit(to);
            if (mobs.timer[i] == 0) mobs.state[i] = .chase;
        },
        .chase => return chase(turn, row),
        .windup => return windup(turn),
        .lunge, .again => return lunging(turn, row),
        .gap => if (mobs.timer[i] == 0) {
            mobs.state[i] = .again;
            mobs.timer[i] = attack.again;
            return .lunge;
        },
        .recover, .stagger, .open, .flipped => return recovering(turn, row),
        .blind => if (row.lawn) |lawn| special.blind(mobs, i, lawn, solid),
        .roll => if (row.freewheel) |freewheel| {
            const recover = row.guard.?.then.recover;
            return special.rolling(mobs, i, freewheel, recover, solid);
        },
        .guard => if (row.guard) |guard| if (mobs.timer[i] == 0) {
            mobs.pick[i] = row.attacks.len;
            mobs.state[i] = .windup;
            mobs.timer[i] = guard.then.windup;
            mobs.aim[i] = engine_vecmath.unit(to);
            return .windup;
        },
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => {},
        .fetch, .file => {},
    }
    return null;
}

pub fn wander(
    mobs: *Mobs,
    i: usize,
    center: @Vector(2, f32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const hash = EngineRng.mix(tick / wander_ticks, @intCast(i));
    const angle = @as(f32, @floatFromInt(hash % Mobs.angle_steps)) / Mobs.angle_steps_per_radian;
    const goal = @Vector(2, f32){
        // FIXME perf: a compiler_rt sincosf per patrolling mob per tick (5 sites in Mobs.update)
        //   for an angle of `hash % 628 / 100`: only 628 values, changing every wander_ticks; the
        //   same set in Mobs.zig lock_on; and trig of values fixed per event elsewhere:
        //   mob/collie_drive.zig (bend fixed for the lunge), mob_turn.zig 12 stray dots,
        //   mob/Herd.zig bed (per member per night tick), Shots.zig hop (10 phases a frame) and
        //   lob, system/weapon/Fire.zig flames (FIXME there), system/form/cyborg.zig ring (28
        //   sin/cos a dash landing), world/air.zig stream motes (per stream start)
        //   fix: one comptime [628]@Vector(2, f32) (cos, sin) table in Mobs for wander and lock_on
        //   (bit equal to runtime @cos/@sin on all 1256 values:
        //   probe/micro-fight/entity/trig_table.zig); collie_drive stores its pair at the lunge
        //   start; comptime tables for the dots, hop, cyborg's ring and the motes, each with a test
        //   that they equal the runtime values
        //   gain: 7.3 -> 4.1 ns release, 14.8 -> 2.3 debug a call (measured): ~30-50 ns a tick
        //   release, more in fights; simpler code
        center[0] + @cos(angle) * patrol_radius,
        center[1] + @sin(angle) * patrol_radius,
    };
    step_toward(mobs, i, goal, patrol_speed, solid);
}

fn stalk(
    mobs: *Mobs,
    comptime row: kind.KindRow,
    beam: kind.Beam,
    i: usize,
    target: @Vector(2, f32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
) ?mob.Event {
    const feet = mobs.feet(i);
    const to = target - feet;
    const dist = engine_vecmath.len(to);
    const done = mobs.timer[i] == 0;
    switch (mobs.state[i]) {
        .fold => if (!mobs.quiet) {
            mobs.state[i] = .patrol;
            return .wake;
        } else if (dist <= beam.wake) {
            mobs.state[i] = .alert;
            mobs.timer[i] = Mobs.alert_ticks;
            mobs.face[i] = engine_vecmath.unit(to);
            return .wake;
        },
        .patrol => {
            if (mobs.quiet) return go_fold(mobs, i, solid);
            wander(mobs, i, mobs.home[i], tick, solid);
            if (dist < mobs.spot_px(i) and mobs.sees(
                i,
                target,
                cover,
            )) return mobs.spots(i, target);
        },
        .alert => {
            mobs.face[i] = engine_vecmath.unit(to);
            if (done) return plant(mobs, i, beam, to);
        },
        .chase => {
            if (mobs.tripods.of(i).count > 0) {
                mobs.state[i] = .count;
                return null;
            }
            mobs.face[i] = engine_vecmath.unit(to);
            if (dist > row.senses.give_up) {
                mobs.state[i] = .patrol;
                return null;
            }
            if (kind.pick_for(row, dist)) |pick| return mobs.wind_up(row, i, pick, to);
            const seen = mobs.sees(i, target, cover);
            if (seen and dist >= beam.near) return plant(mobs, i, beam, to);
            const planned = Mobs.tile_mid(Mobs.tile_xy(mobs.tripods.of(i).step));
            const stale = engine_vecmath.distance(feet, planned) > stale_px;
            const replan = stale or (tick +% @as(u32, @intCast(i))) % beam.plan == 0;
            if (replan) {
                const route = mobs.plan(i, target, solid, cover, null);
                mobs.tripods.at(i).goal = Mobs.tile_index(route.goal);
                mobs.tripods.at(i).step = Mobs.tile_index(route.first);
            }
            const step_spot = Mobs.tile_mid(Mobs.tile_xy(mobs.tripods.of(i).step));
            const way = step_spot - feet;
            if (@reduce(.Add, way * way) > row.run * row.run) {
                mobs.move(i, engine_vecmath.scale(engine_vecmath.unit(way), row.run), solid);
                if (!seen) mobs.face[i] = engine_vecmath.unit(way);
            }
        },
        .plant => if (done) {
            if (!mobs.sees(i, target, cover)) {
                mobs.state[i] = .chase;
                return null;
            }
            mobs.state[i] = .count;
            mobs.drop_count(i);
            mobs.tripods.at(i).beam = target;
        },
        .count => {
            if (kind.pick_for(row, dist)) |pick| {
                mobs.tripods.at(i).lost = 0;
                return mobs.wind_up(row, i, pick, to);
            }
            if (!mobs.sees(i, target, cover)) {
                mobs.tripods.at(i).lost += 1;
                mobs.tripods.at(i).count = @min(mobs.tripods.of(i).count, beam.snow);
                if (mobs.tripods.of(i).lost <= beam.grace) return null;
                mobs.state[i] = .chase;
                mobs.drop_count(i);
                return .lost;
            }
            mobs.tripods.at(i).lost = 0;
            mobs.face[i] = engine_vecmath.unit(to);
            const lock = mobs.lock_on(i, target, tick);
            const aimed = mobs.tripods.of(i).beam;
            mobs.tripods.at(i).beam = engine_vecmath.toward(aimed, lock, beam.follow);
            if (mobs.beam_held(i)) return null;
            mobs.tripods.at(i).count += 1;
            if (mobs.tripods.of(i).count < beam.count) return null;
            mobs.state[i] = .burst;
            mobs.timer[i] = beam.active;
            mobs.tripods.at(i).spent = false;
            return .burst;
        },
        .burst => if (done) {
            mobs.state[i] = .cool;
            mobs.timer[i] = beam.cool;
            mobs.tripods.at(i).count = 0;
            return .cool;
        },
        .cool => if (done) {
            if (mobs.sees(i, target, cover)) return plant(mobs, i, beam, to);
            mobs.state[i] = .chase;
        },
        else => unreachable,
    }
    return null;
}

pub fn plant(mobs: *Mobs, i: usize, beam: kind.Beam, to: @Vector(2, f32)) mob.Event {
    mobs.state[i] = .plant;
    mobs.timer[i] = beam.plant;
    mobs.face[i] = engine_vecmath.unit(to);
    return .plant;
}

fn go_fold(mobs: *Mobs, i: usize, solid: *const world_grid.Tiles.Solid) ?mob.Event {
    if (engine_vecmath.distance(mobs.pos[i], mobs.home[i]) > patrol_speed) {
        step_toward(mobs, i, mobs.home[i], patrol_speed, solid);
        return null;
    }
    mobs.pos[i] = mobs.home[i];
    mobs.state[i] = .fold;
    return .fold;
}

pub fn brace(mobs: *Mobs, i: usize, blast: kind.Blast, tick: u32) void {
    mobs.blasters.spun[mobs.blasters.slot[i]] = false;
    mobs.state[i] = .brace;
    mobs.timer[i] = blast.wait + @as(
        u16,
        @intCast(EngineRng.mix(tick, @intCast(i)) % (@as(u32, blast.jitter) + 1)),
    );
    mobs.face[i] = mobs.blasters.cone(i);
}

pub fn braced(
    mobs: *Mobs,
    comptime row: kind.KindRow,
    blast: kind.Blast,
    i: usize,
    to: @Vector(2, f32),
    dist: f32,
    tick: u32,
) ?mob.Event {
    const done = mobs.timer[i] == 0;
    switch (mobs.state[i]) {
        .brace => if (kind.pick_for(row, dist)) |pick| {
            return mobs.wind_up(row, i, pick, to);
        } else if (done and !mobs.quiet) {
            mobs.state[i] = .hiss;
            mobs.timer[i] = blast.hiss;
            return .hiss;
        },
        .hiss => if (done) {
            mobs.state[i] = .bang;
            mobs.timer[i] = blast.active;
            return .bang;
        },
        .bang => if (done) {
            mobs.state[i] = .vent;
            mobs.timer[i] = blast.vent;
            return .vent;
        },
        .vent => if (done) {
            mobs.state[i] = .turn;
            mobs.timer[i] = blast.turn;
        },
        .turn => if (done) {
            if (!mobs.blasters.spun[mobs.blasters.slot[i]]) mobs.blasters.turn(i);
            brace(mobs, i, blast, tick);
        },
        else => unreachable,
    }
    return null;
}

pub fn circle(
    mobs: *Mobs,
    i: usize,
    target: @Vector(2, f32),
    spot: @Vector(2, f32),
    speed: f32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const mid = mobs.middle(i);
    const left = engine_vecmath.distance(mid, spot);
    if (left <= speed) return;
    const distance = engine_vecmath.distance(mid, target);
    if (distance > Herd.circle_px * circle_loose) {
        mobs.move(i, engine_vecmath.scale(engine_vecmath.unit(spot - mid), speed), solid);
        return;
    }
    const away = engine_vecmath.unit(mid - target);
    const to_spot = engine_vecmath.unit(spot - target);
    const turn: f32 = if (away[0] * to_spot[1] - away[1] * to_spot[0] >= 0) 1 else -1;
    const inward = (Herd.circle_px - distance) / Herd.circle_px * circle_steer;
    const heading = engine_vecmath.unit(.{
        -away[1] * turn + away[0] * inward,
        away[0] * turn + away[1] * inward,
    });
    mobs.move(i, engine_vecmath.scale(heading, @min(speed, left)), solid);
}

fn lie(
    mobs: *Mobs,
    i: usize,
    bed: @Vector(2, f32),
    solid: *const world_grid.Tiles.Solid,
) void {
    step_toward(mobs, i, bed, patrol_speed, solid);
    if (!mobs.walked[i] and mobs.row(i).herd == .leader) mobs.face[i] = Herd.watch;
}

fn step_toward(
    mobs: *Mobs,
    i: usize,
    goal: @Vector(2, f32),
    speed: f32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const offset = goal - mobs.pos[i];
    if (@reduce(.Add, offset * offset) < speed * speed) return;
    mobs.face[i] = engine_vecmath.unit(offset);
    mobs.move(i, engine_vecmath.scale(mobs.face[i], speed), solid);
}

pub fn stride(
    mobs: *Mobs,
    comptime row: kind.KindRow,
    i: usize,
    step: @Vector(2, f32),
    solid: *const world_grid.Tiles.Solid,
) void {
    if (row.lawn != null and special.lawn_blocks(mobs, i, step)) return;
    mobs.move(i, step, solid);
}

fn patrol(turn: Turn, comptime row: kind.KindRow) ?mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const to = turn.to;
    const dist = turn.dist;
    const target = turn.target;
    const tick = turn.tick;
    const solid = turn.solid;
    if (row.herd == .member and mobs.herd.scatter_of(i) > 0) {
        mobs.herd.tick_scatter(i);
        mobs.move(i, engine_vecmath.scale(mobs.aim[i], row.run), solid);
        return null;
    }
    const herd = if (row.herd == .member) mobs.herd.leader(mobs, i) else null;
    if (herd != null and mobs.herd.call_of(i) > 0) {
        mobs.face[i] = engine_vecmath.unit(to);
        if (mobs.herd.call_of(i) == 1) mobs.state[i] = .chase;
        return null;
    }
    const center = if (herd) |leader| @Vector(2, f32){
        mobs.middle(leader)[0] - row.size / 2,
        mobs.middle(leader)[1] - row.size / 2,
    } else mobs.home[i];
    const bed = if (mobs.quiet) mobs.herd.bed(mobs, i) else null;
    if (bed) |spot| {
        lie(mobs, i, spot, solid);
    } else wander(mobs, i, center, tick, solid);
    if (herd == null and dist < mobs.spot_px(i)) return mobs.spots(i, target);
    if (herd == null and mobs.tracked(i)) return mobs.smelled(i, target);
    return null;
}

fn chase(turn: Turn, comptime row: kind.KindRow) ?mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const mid = turn.mid;
    const to = turn.to;
    const dist = turn.dist;
    const target = turn.target;
    const solid = turn.solid;
    mobs.face[i] = engine_vecmath.unit(to);
    const waits_for_call = row.herd == .member and mobs.herd.leader(mobs, i) != null and
        mobs.herd.call_of(i) != 1;
    if (waits_for_call) {
        mobs.state[i] = .patrol;
    } else if (dist > row.senses.give_up and !mobs.tracked(i)) {
        mobs.state[i] = .patrol;
        if (row.herd == .member) mobs.herd.set_call(i, 0);
    } else if (row.herd != .leader) {
        if (kind.pick_for(row, dist)) |pick| return mobs.wind_up(row, i, pick, to);
        stride(mobs, row, i, engine_vecmath.scale(engine_vecmath.unit(to), row.run), solid);
    } else if (mobs.herd.spot(mobs, i, target)) |spot| {
        const busy = mobs.herd.busy(mobs, i);
        if (busy) mobs.timer[i] = Herd.circle_ticks;
        const pick = kind.pick_for(row, dist);
        const placed = !busy and pick != null and
            engine_vecmath.distance(mid, spot) < Herd.placed_px;
        if (placed) return mobs.wind_up(row, i, pick.?, to);
        const whistled = !busy and mobs.timer[i] == 0 and mobs.herd.whistle(mobs, i, target);
        if (whistled) return .alert;
        const was_at = mobs.pos[i];
        circle(mobs, i, target, spot, row.run, solid);
        const stuck = std.meta.eql(was_at, mobs.pos[i]);
        if (!busy and stuck and pick != null) return mobs.wind_up(row, i, pick.?, to);
    } else {
        if (kind.pick_for(row, dist)) |pick| return mobs.wind_up(row, i, pick, to);
        mobs.move(i, engine_vecmath.scale(engine_vecmath.unit(to), row.run), solid);
    }
    return null;
}

fn windup(turn: Turn) ?mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const attack = turn.attack;
    const to = turn.to;
    if (mobs.timer[i] > attack.windup - attack.lock) {
        mobs.aim[i] = engine_vecmath.unit(to);
        mobs.face[i] = mobs.aim[i];
    }
    if (mobs.timer[i] == 0) {
        mobs.state[i] = .lunge;
        mobs.timer[i] = attack.active;
        if (attack.curve > 0) collie_drive.start(mobs, i, attack.curve, attack.active);
        return .lunge;
    }
    return null;
}

fn lunging(turn: Turn, comptime row: kind.KindRow) ?mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const attack = turn.attack;
    const solid = turn.solid;
    if (attack.curve > 0) collie_drive.step(mobs, i);
    const step = engine_vecmath.scale(mobs.aim[i], attack.speed);
    if (row.lawn) |lawn| {
        if (special.lawn_blocks(mobs, i, step)) return special.brake(mobs, i, lawn);
    }
    mobs.move(i, step, solid);
    if (mobs.timer[i] == 0) {
        if (mobs.state[i] == .lunge and attack.gap > 0) {
            mobs.state[i] = .gap;
            mobs.timer[i] = attack.gap;
        } else {
            mobs.state[i] = .recover;
            mobs.timer[i] = attack.recover;
            mobs.aim[i] = .{ 0, 0 };
        }
    }
    return null;
}

fn recovering(turn: Turn, comptime row: kind.KindRow) ?mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const target = turn.target;
    const solid = turn.solid;
    mobs.move(i, mobs.aim[i], solid);
    mobs.aim[i] = engine_vecmath.scale(mobs.aim[i], special.push_fade);
    if (row.lawn) |lawn| if (mobs.state[i] != .recover) {
        if (special.knocked_out(mobs, i, lawn)) |event| return event;
    };
    if (mobs.timer[i] == 0) {
        mobs.state[i] = .chase;
        const free_leader = row.herd == .leader and !mobs.herd.busy(mobs, i);
        if (free_leader and mobs.herd.whistle(mobs, i, target)) return .alert;
    }
    return null;
}
