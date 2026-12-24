//! a mob's state machine: each tick its state (patrol, chase, lunge, the kind's own) acts and steps

const world_grid = @import("../../world/grid.zig");
const Mobs = @import("../Mobs.zig");
const entity_mob_special = @import("special.zig");
const decoy = @import("decoy.zig");
const entity_mob_kite = @import("kite.zig");
const entity_mob = @import("../mob.zig");
const mob_kind = @import("kind.zig");
const collie_drive = @import("collie_drive.zig");
const Herd = @import("Herd.zig");
const Rng = @import("engine:Rng.zig");
const fixed = @import("engine:fixed.zig");

// lengths and speeds in subpixels (engine/fixed.zig)
const stale = fixed.sub(1.5 * Mobs.tile_px);
pub const patrol_radius = fixed.sub(36);
const patrol_speed = fixed.sub(0.35);
const circle_steer = 2;
// a leader farther than this from the target heads straight for its spot
const circle_loose = @divTrunc(Herd.circle * 3, 2);
const wander_ticks = 150;

/// what a mob's turn sees: its attack, where it is, the target, the tick and the walls
pub const Turn = struct {
    mobs: *Mobs,
    i: usize,
    attack: *const mob_kind.Attack,
    mid: @Vector(2, i32),
    to: @Vector(2, i32),
    dist: i32,
    target: @Vector(2, i32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
};

// the mob acts by its state; the big states have a fn each over the turn's view
pub fn by_state(
    mobs: *Mobs,
    comptime kind: entity_mob.Kind,
    i: usize,
    target: @Vector(2, i32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
) ?entity_mob.Event {
    const row = comptime mob_kind.table.get(kind);
    const attack = row.attack(mobs.pick[i]);
    const mid = if (row.steep > 1) mobs.feet(i) else mobs.middle(i);
    const to = target - mid;
    const dist = fixed.len(to);

    mobs.walked[i] = false;
    mobs.bump[i] = Mobs.no_bump;
    const before = mobs.timer[i];
    mobs.timer[i] -|= 1;
    if (row.footing != null) entity_mob_special.tick_legs(mobs, i);
    if (row.lawn != null) entity_mob_special.homecoming(mobs, i);
    if (row.winding) {
        _ = mobs.reels[i].tick();
        entity_mob_kite.wound_round(mobs, i, to);
    }
    // a collie left without a herd has nothing to be led astray with
    if (row.shed != null and !mobs.herd.any(mobs, i)) mobs.shield[i].heat();
    if (comptime row.rests()) mobs.own.at(i).rest -|= 1;
    if (row.herd == .member) mobs.herd.tick_call(i);
    if (mobs.poise_rest[i] > 0) {
        mobs.poise_rest[i] -= 1;
        if (mobs.poise_rest[i] == 0) mobs.poise[i] = row.poise;
    }

    if (row.shed) |shed| switch (mobs.state[i]) {
        .patrol, .alert, .chase => if (mobs.herd.nearest_stray(mobs, i)) |stray| {
            return entity_mob_special.fetch_start(mobs, i, shed, stray);
        },
        .fetch => return entity_mob_special.fetching(mobs, i, shed, solid),
        else => {},
    };
    if (row.blast) |blast| switch (mobs.state[i]) {
        .patrol, .alert, .chase => {
            if (!fixed.within(mobs.pos[i], mobs.home[i], patrol_speed)) {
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
            mobs.face[i] = fixed.unit(to);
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
        .blind => if (row.lawn) |lawn| entity_mob_special.blind(mobs, i, lawn, solid),
        .roll => if (row.freewheel) |freewheel| {
            const recover = row.guard.?.then.recover;
            return entity_mob_special.rolling(mobs, i, freewheel, recover, solid);
        },
        .guard => if (row.guard) |guard| if (mobs.timer[i] == 0) {
            mobs.pick[i] = row.attacks.len;
            mobs.state[i] = .windup;
            mobs.timer[i] = guard.then.windup;
            mobs.aim[i] = fixed.unit(to);
            return .windup;
        },
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => {},
        .fetch, .file => {},
        .own => {
            const file = entity_mob.kind_file(kind);
            if (@hasDecl(file, "step")) return file.step(turn);
        },
    }
    return null;
}

pub fn wander(
    mobs: *Mobs,
    i: usize,
    center: @Vector(2, i32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const way = Mobs.way_of(Rng.mix(tick / wander_ticks, @intCast(i)));
    const goal = center + fixed.scale(way, patrol_radius);
    step_toward(mobs, i, goal, patrol_speed, solid);
}

fn stalk(
    mobs: *Mobs,
    comptime row: mob_kind.KindRow,
    beam: mob_kind.Beam,
    i: usize,
    target: @Vector(2, i32),
    tick: u32,
    solid: *const world_grid.Tiles.Solid,
    cover: *const world_grid.Tiles.Solid,
) ?entity_mob.Event {
    const feet = mobs.feet(i);
    const to = target - feet;
    const dist = fixed.len(to);
    const done = mobs.timer[i] == 0;
    switch (mobs.state[i]) {
        .fold => if (!mobs.quiet) {
            mobs.state[i] = .patrol;
            return .wake;
        } else if (dist <= beam.wake) {
            mobs.state[i] = .alert;
            mobs.timer[i] = Mobs.alert_ticks;
            mobs.face[i] = fixed.unit(to);
            return .wake;
        },
        .patrol => {
            if (mobs.quiet) return go_fold(mobs, i, solid);
            wander(mobs, i, mobs.home[i], tick, solid);
            if (dist < mobs.spot_reach(i) and mobs.sees(
                i,
                target,
                cover,
            )) return mobs.spots(i, target);
        },
        .alert => {
            mobs.face[i] = fixed.unit(to);
            if (done) return plant(mobs, i, beam, to);
        },
        .chase => {
            if (mobs.tripods.of(i).count > 0) {
                mobs.state[i] = .count;
                return null;
            }
            mobs.face[i] = fixed.unit(to);
            if (dist > row.senses.give_up) {
                mobs.state[i] = .patrol;
                return null;
            }
            if (mob_kind.pick_for(row, dist)) |pick| return mobs.wind_up(row, i, pick, to);
            const seen = mobs.sees(i, target, cover);
            if (seen and dist >= beam.near) return plant(mobs, i, beam, to);
            const planned = Mobs.tile_mid(Mobs.tile_xy(mobs.tripods.of(i).step));
            const drifted = !fixed.within(feet, planned, stale);
            const replan = drifted or (tick +% @as(u32, @intCast(i))) % beam.plan == 0;
            if (replan) {
                const route = mobs.plan(i, target, solid, cover, null);
                mobs.tripods.at(i).goal = Mobs.tile_index(route.goal);
                mobs.tripods.at(i).step = Mobs.tile_index(route.first);
            }
            const step_spot = Mobs.tile_mid(Mobs.tile_xy(mobs.tripods.of(i).step));
            const way = step_spot - feet;
            if (!fixed.within(step_spot, feet, row.run)) {
                mobs.move(i, fixed.scale(fixed.unit(way), row.run), solid);
                if (!seen) mobs.face[i] = fixed.unit(way);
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
            if (mob_kind.pick_for(row, dist)) |pick| {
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
            mobs.face[i] = fixed.unit(to);
            const lock = mobs.lock_on(i, target, tick);
            const aimed = mobs.tripods.of(i).beam;
            mobs.tripods.at(i).beam = fixed.toward(aimed, lock, beam.follow);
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
            // the tripod's own way: a burst that found nobody
            if (!mobs.tripods.of(i).spent) mobs.shield[i].crack();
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

pub fn plant(mobs: *Mobs, i: usize, beam: mob_kind.Beam, to: @Vector(2, i32)) entity_mob.Event {
    mobs.state[i] = .plant;
    mobs.timer[i] = beam.plant;
    mobs.face[i] = fixed.unit(to);
    return .plant;
}

fn go_fold(mobs: *Mobs, i: usize, solid: *const world_grid.Tiles.Solid) ?entity_mob.Event {
    if (!fixed.within(mobs.pos[i], mobs.home[i], patrol_speed)) {
        step_toward(mobs, i, mobs.home[i], patrol_speed, solid);
        return null;
    }
    mobs.pos[i] = mobs.home[i];
    mobs.state[i] = .fold;
    return .fold;
}

pub fn brace(mobs: *Mobs, i: usize, blast: mob_kind.Blast, tick: u32) void {
    mobs.blasters.spun[mobs.blasters.slot[i]] = false;
    mobs.state[i] = .brace;
    mobs.timer[i] = blast.wait + @as(
        u16,
        @intCast(Rng.mix(tick, @intCast(i)) % (@as(u32, blast.jitter) + 1)),
    );
    mobs.face[i] = mobs.blasters.cone(i);
}

pub fn braced(
    mobs: *Mobs,
    comptime row: mob_kind.KindRow,
    blast: mob_kind.Blast,
    i: usize,
    to: @Vector(2, i32),
    dist: i32,
    tick: u32,
) ?entity_mob.Event {
    const done = mobs.timer[i] == 0;
    switch (mobs.state[i]) {
        .brace => if (mob_kind.pick_for(row, dist)) |pick| {
            return mobs.wind_up(row, i, pick, to);
        } else if (done and (!mobs.quiet or mobs.hp[i] < row.hp)) {
            mobs.state[i] = .hiss;
            mobs.timer[i] = blast.hiss;
            return .hiss;
        },
        .hiss => if (done) {
            mobs.state[i] = .bang;
            mobs.timer[i] = blast.active;
            mobs.blasters.spent[mobs.blasters.slot[i]] = false;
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
    target: @Vector(2, i32),
    spot: @Vector(2, i32),
    speed: i32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const mid = mobs.middle(i);
    const left = fixed.distance(mid, spot);
    if (left <= speed) return;
    const distance = fixed.distance(mid, target);
    if (distance > circle_loose) {
        mobs.move(i, fixed.scale(fixed.unit(spot - mid), speed), solid);
        return;
    }
    // round the target toward the spot's side, steered back to the ring: the blend times the
    // ring, as only its way counts
    const away = fixed.unit(mid - target);
    const to_spot = fixed.unit(spot - target);
    const turn: i32 = if (fixed.cross(away, to_spot) >= 0) 1 else -1;
    const round_by: @Vector(2, i32) = @splat(turn * Herd.circle);
    const inward_by: @Vector(2, i32) = @splat((Herd.circle - distance) * circle_steer);
    const round = @Vector(2, i32){ -away[1], away[0] } * round_by;
    const inward = away * inward_by;
    const heading = fixed.unit(round + inward);
    mobs.move(i, fixed.scale(heading, @min(speed, left)), solid);
}

fn lie(
    mobs: *Mobs,
    i: usize,
    bed: @Vector(2, i32),
    solid: *const world_grid.Tiles.Solid,
) void {
    step_toward(mobs, i, bed, patrol_speed, solid);
    if (!mobs.walked[i] and mobs.row(i).herd == .leader) mobs.face[i] = Herd.watch;
}

fn step_toward(
    mobs: *Mobs,
    i: usize,
    goal: @Vector(2, i32),
    speed: i32,
    solid: *const world_grid.Tiles.Solid,
) void {
    const offset = goal - mobs.pos[i];
    if (fixed.squared(offset) < @as(i64, speed) * speed) return;
    mobs.face[i] = fixed.unit(offset);
    mobs.move(i, fixed.scale(mobs.face[i], speed), solid);
}

pub fn stride(
    mobs: *Mobs,
    comptime row: mob_kind.KindRow,
    i: usize,
    step: @Vector(2, i32),
    to: @Vector(2, i32),
    solid: *const world_grid.Tiles.Solid,
) void {
    if (row.lawn != null and entity_mob_special.lawn_blocks(mobs, i, step)) return;
    mobs.go_round(i, step, to, solid);
}

fn patrol(turn: Turn, comptime row: mob_kind.KindRow) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const to = turn.to;
    const dist = turn.dist;
    const target = turn.target;
    const tick = turn.tick;
    const solid = turn.solid;
    if (row.herd == .member and mobs.herd.scatter_of(i) > 0) {
        mobs.herd.tick_scatter(i);
        mobs.move(i, fixed.scale(mobs.aim[i], row.run), solid);
        return null;
    }
    const herd = if (row.herd == .member) mobs.herd.leader(mobs, i) else null;
    if (herd != null and mobs.herd.call_of(i) > 0) {
        mobs.face[i] = fixed.unit(to);
        if (mobs.herd.call_of(i) == 1) mobs.state[i] = .chase;
        return null;
    }
    const half_size: @Vector(2, i32) = @splat(row.size * fixed.one / 2);
    const center = if (herd) |leader| mobs.middle(leader) - half_size else mobs.home[i];
    const bed = if (mobs.quiet) mobs.herd.bed(mobs, i) else null;
    if (bed) |spot| {
        lie(mobs, i, spot, solid);
    } else wander(mobs, i, center, tick, solid);
    if (herd == null and dist < mobs.spot_reach(i)) return mobs.spots(i, target);
    if (herd == null and mobs.tracked(i)) return mobs.smelled(i, target);
    return null;
}

fn chase(turn: Turn, comptime row: mob_kind.KindRow) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const mid = turn.mid;
    const to = turn.to;
    const dist = turn.dist;
    const target = turn.target;
    const solid = turn.solid;
    mobs.face[i] = fixed.unit(to);
    const waits_for_call = row.herd == .member and mobs.herd.leader(mobs, i) != null and
        mobs.herd.call_of(i) != 1;
    if (waits_for_call) {
        mobs.state[i] = .patrol;
    } else if (dist > row.senses.give_up and !mobs.tracked(i)) {
        mobs.state[i] = .patrol;
        if (row.herd == .member) mobs.herd.set_call(i, 0);
    } else if (row.herd != .leader) {
        const steep_to = to * @Vector(2, i32){ 1, row.steep };
        const reached = if (row.steep > 1) fixed.len(steep_to) else dist;
        if (mob_kind.pick_for(row, reached)) |pick| if (ready(mobs, row, i, pick, reached)) {
            return mobs.wind_up(row, i, pick, to);
        };
        stride(mobs, row, i, fixed.scale(fixed.unit(to), row.run), to, solid);
    } else if (mobs.herd.spot(mobs, i, target)) |spot| {
        const busy = mobs.herd.busy(mobs, i);
        if (busy) mobs.timer[i] = Herd.circle_ticks;
        const pick = mob_kind.pick_for(row, dist);
        const placed = !busy and pick != null and
            fixed.squared(mid - spot) < @as(i64, Herd.placed) * Herd.placed;
        if (placed) return mobs.wind_up(row, i, pick.?, to);
        const whistled = !busy and mobs.timer[i] == 0 and mobs.herd.whistle(mobs, i, target);
        if (whistled) return .alert;
        const was_at = mobs.pos[i];
        circle(mobs, i, target, spot, row.run, solid);
        const stuck = @reduce(.And, was_at == mobs.pos[i]);
        if (!busy and stuck and pick != null) return mobs.wind_up(row, i, pick.?, to);
    } else {
        if (mob_kind.pick_for(row, dist)) |pick| return mobs.wind_up(row, i, pick, to);
        mobs.move(i, fixed.scale(fixed.unit(to), row.run), solid);
    }
    return null;
}

// its attack `pick` neither rests nor is meant for farther off, and has what it spends
fn ready(
    mobs: *const Mobs,
    comptime row: mob_kind.KindRow,
    i: usize,
    pick: u8,
    dist: i32,
) bool {
    const attack = &row.attacks[pick];
    const own = mobs.own.of(i);
    if (attack.spends and own.count == 0) return false;
    return dist >= attack.from and (attack.rest == 0 or own.rest == 0);
}

fn windup(turn: Turn) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const attack = turn.attack;
    const to = turn.to;
    if (mobs.timer[i] > attack.windup - attack.lock) {
        mobs.aim[i] = fixed.unit(to);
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

fn lunging(turn: Turn, comptime row: mob_kind.KindRow) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const attack = turn.attack;
    const solid = turn.solid;
    if (attack.curve > 0) collie_drive.step(mobs, i);
    const step = fixed.scale(mobs.aim[i], attack.speed);
    if (row.lawn) |lawn| {
        if (entity_mob_special.lawn_blocks(mobs, i, step))
            return entity_mob_special.brake(mobs, i, lawn);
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

fn recovering(turn: Turn, comptime row: mob_kind.KindRow) ?entity_mob.Event {
    const mobs = turn.mobs;
    const i = turn.i;
    const target = turn.target;
    const solid = turn.solid;
    mobs.move(i, mobs.aim[i], solid);
    mobs.aim[i] = fixed.hundredths(mobs.aim[i], entity_mob_special.push_keep);
    if (row.lawn) |lawn| if (mobs.state[i] != .recover) {
        if (entity_mob_special.knocked_out(mobs, i, lawn)) |event| return event;
    };
    if (mobs.timer[i] == 0) {
        mobs.state[i] = .chase;
        const free_leader = row.herd == .leader and !mobs.herd.busy(mobs, i);
        if (free_leader and mobs.herd.whistle(mobs, i, target)) return .alert;
    }
    return null;
}
