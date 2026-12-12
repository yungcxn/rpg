//! a mob's state machine: each tick its state acts on where the target is (patrol, chase,
// wind up, lunge, recover and the kind's own), and the movement it steps with

const std = @import("std");
const grid = @import("../../world/overworld/grid.zig");
const Mobs = @import("../Mobs.zig");
const specials = @import("specials.zig");
const decoy = @import("decoy.zig");
const types = @import("types.zig");
const kinds = @import("kinds.zig");
const collie_drive = @import("collie_drive.zig");
const stale_px = 1.5 * Mobs.tile_px;
pub const patrol_radius = 36.0;
const circle_steer = 2;
const circle_loose = 1.5;
const wander_ticks = 150;
const Herd = @import("Herd.zig");
const engine = @import("engine");
const patrol_speed = 0.35;

/// what a mob's turn sees: its attack, where it is, the target, the tick and the walls
const Turn = struct {
    r: *Mobs,
    i: usize,
    a: *const kinds.Attack,
    mid: @Vector(2, f32),
    to: @Vector(2, f32),
    dist: f32,
    target: @Vector(2, f32),
    tick: u32,
    solid: *const grid.Tiles.Solid,
};

// the mob acts by its state; the big states have a fn each over the turn's view
pub fn act(
    r: *Mobs,
    comptime c: kinds.KindRow,
    i: usize,
    target: @Vector(2, f32),
    tick: u32,
    solid: *const grid.Tiles.Solid,
) ?types.Event {
    const a = c.attack(r.pick[i]);
    const mid = r.middle(i);
    const to = target - mid;
    const dist = engine.vecmath.len(to);
    r.walked[i] = false;
    r.bump[i] = Mobs.no_bump;
    const before = r.timer[i];
    r.timer[i] -|= 1;
    if (c.footing != null) specials.tick_legs(r, i);
    if (c.lawn != null) specials.homecoming(r, i);
    if (c.winding) _ = r.reels[i].tick();
    r.fatigue[i].tick();
    if (c.herd == .member) r.herd.tick_call(i);
    if (r.poise_rest[i] > 0) {
        r.poise_rest[i] -= 1;
        if (r.poise_rest[i] == 0) r.poise[i] = c.poise;
    }
    if (c.shed) |d| switch (r.state[i]) {
        .patrol, .alert, .chase => if (r.herd.nearest_stray(r, i)) |s| {
            return specials.fetch_start(r, i, d, s);
        },
        .fetch => return specials.fetching(r, i, d, solid),
        else => {},
    };
    if (c.blast) |b| switch (r.state[i]) {
        .patrol, .alert, .chase => {
            if (engine.vecmath.distance(r.pos[i], r.home[i]) > patrol_speed) {
                step_toward(r, i, r.home[i], patrol_speed, solid);
                return null;
            }
            r.pos[i] = r.home[i];
            brace(r, i, b, tick);
            return null;
        },
        .brace, .hiss, .bang, .vent, .turn => return braced(r, c, b, i, to, dist, tick),
        .down => return if (b.ring_harm > 0 and before == 1) .ring else null,
        else => {},
    };
    if (c.decoy) |d| switch (r.state[i]) {
        .windup => if (decoy.flying_in(r, i, d)) |_| return decoy.jam(r, i, d),
        .file => return decoy.filing(r, i),
        else => {},
    };
    if (c.beam) |b| switch (r.state[i]) {
        .patrol, .alert, .chase, .plant, .count, .burst, .cool, .fold => {
            return stalk(r, c, b, i, target, tick, solid);
        },
        else => {},
    };
    const turn: Turn = .{
        .r = r,
        .i = i,
        .a = a,
        .mid = mid,
        .to = to,
        .dist = dist,
        .target = target,
        .tick = tick,
        .solid = solid,
    };
    switch (r.state[i]) {
        .down => {},
        .patrol => return patrol(turn, c),
        .alert => {
            r.face[i] = engine.vecmath.unit(to);
            if (r.timer[i] == 0) r.state[i] = .chase;
        },
        .chase => return chase(turn, c),
        .windup => return windup(turn),
        .lunge, .again => return lunging(turn, c),
        .gap => if (r.timer[i] == 0) {
            r.state[i] = .again;
            r.timer[i] = a.again;
            return .lunge;
        },
        .recover, .stagger, .open, .flipped => return recovering(turn, c),
        .blind => if (c.lawn) |l| specials.blind(r, i, l, solid),
        .roll => if (c.freewheel) |f| {
            const recover = c.guard.?.then.recover;
            return specials.rolling(r, i, f, recover, solid);
        },
        .guard => if (c.guard) |g| if (r.timer[i] == 0) {
            r.pick[i] = c.attacks.len;
            r.state[i] = .windup;
            r.timer[i] = g.then.windup;
            r.aim[i] = engine.vecmath.unit(to);
            return .windup;
        },
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => {},
        .fetch, .file => {},
    }
    return null;
}

pub fn wander(
    r: *Mobs,
    i: usize,
    center: @Vector(2, f32),
    tick: u32,
    solid: *const grid.Tiles.Solid,
) void {
    const v = engine.Rng.mix(tick / wander_ticks, @intCast(i));
    const angle = @as(f32, @floatFromInt(v % Mobs.angle_steps)) / Mobs.angle_steps_per_radian;
    const goal = @Vector(2, f32){
        center[0] + @cos(angle) * patrol_radius,
        center[1] + @sin(angle) * patrol_radius,
    };
    step_toward(r, i, goal, patrol_speed, solid);
}

pub fn stalk(
    r: *Mobs,
    comptime c: kinds.KindRow,
    b: kinds.Beam,
    i: usize,
    target: @Vector(2, f32),
    tick: u32,
    solid: *const grid.Tiles.Solid,
) ?types.Event {
    const f = r.feet(i);
    const to = target - f;
    const dist = engine.vecmath.len(to);
    const done = r.timer[i] == 0;
    switch (r.state[i]) {
        .fold => if (!r.quiet) {
            r.state[i] = .patrol;
            return .wake;
        } else if (dist <= b.wake) {
            r.state[i] = .alert;
            r.timer[i] = Mobs.alert_ticks;
            r.face[i] = engine.vecmath.unit(to);
            return .wake;
        },
        .patrol => {
            if (r.quiet) return go_fold(r, i, solid);
            wander(r, i, r.home[i], tick, solid);
            if (dist < r.spot_px(i) and r.sees(i, target)) return r.spots(i, target);
        },
        .alert => {
            r.face[i] = engine.vecmath.unit(to);
            if (done) return plant(r, i, b, to);
        },
        .chase => {
            if (r.tripods.of(i).count > 0) {
                r.state[i] = .count;
                return null;
            }
            r.face[i] = engine.vecmath.unit(to);
            if (dist > c.senses.give_up) {
                r.state[i] = .patrol;
                return null;
            }
            if (kinds.pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
            const seen = r.sees(i, target);
            if (seen and dist >= b.near) return plant(r, i, b, to);
            const stale = engine.vecmath.distance(
                f,
                Mobs.tile_mid(Mobs.tile_xy(r.tripods.of(i).step)),
            ) > stale_px;
            if (stale or (tick +% @as(u32, @intCast(i))) % b.plan == 0) {
                const p = r.plan(i, target, solid, null);
                r.tripods.at(i).goal = Mobs.tile_index(p.goal);
                r.tripods.at(i).step = Mobs.tile_index(p.first);
            }
            const s = Mobs.tile_mid(Mobs.tile_xy(r.tripods.of(i).step));
            const way = s - f;
            if (@reduce(.Add, way * way) > c.run * c.run) {
                r.move(i, engine.vecmath.scale(engine.vecmath.unit(way), c.run), solid);
                if (!seen) r.face[i] = engine.vecmath.unit(way);
            }
        },
        .plant => if (done) {
            if (!r.sees(i, target)) {
                r.state[i] = .chase;
                return null;
            }
            r.state[i] = .count;
            r.drop_count(i);
            r.tripods.at(i).beam = target;
        },
        .count => {
            if (kinds.pick_for(c, dist)) |k| {
                r.tripods.at(i).lost = 0;
                return r.wind_up(c, i, k, to);
            }
            if (!r.sees(i, target)) {
                r.tripods.at(i).lost += 1;
                r.tripods.at(i).count = @min(r.tripods.of(i).count, b.snow);
                if (r.tripods.of(i).lost <= b.grace) return null;
                r.state[i] = .chase;
                r.drop_count(i);
                return .lost;
            }
            r.tripods.at(i).lost = 0;
            r.face[i] = engine.vecmath.unit(to);
            const lock = r.lock_on(i, target, tick);
            r.tripods.at(i).beam = engine.vecmath.toward(r.tripods.of(i).beam, lock, b.follow);
            if (r.beam_held(i)) return null;
            r.tripods.at(i).count += 1;
            if (r.tripods.of(i).count < b.count) return null;
            r.state[i] = .burst;
            r.timer[i] = b.active;
            r.tripods.at(i).spent = false;
            return .burst;
        },
        .burst => if (done) {
            r.state[i] = .cool;
            r.timer[i] = b.cool;
            r.tripods.at(i).count = 0;
            return .cool;
        },
        .cool => if (done) {
            if (r.sees(i, target)) return plant(r, i, b, to);
            r.state[i] = .chase;
        },
        else => unreachable,
    }
    return null;
}

pub fn plant(r: *Mobs, i: usize, b: kinds.Beam, to: @Vector(2, f32)) types.Event {
    r.state[i] = .plant;
    r.timer[i] = b.plant;
    r.face[i] = engine.vecmath.unit(to);
    return .plant;
}

pub fn go_fold(r: *Mobs, i: usize, solid: *const grid.Tiles.Solid) ?types.Event {
    if (engine.vecmath.distance(r.pos[i], r.home[i]) > patrol_speed) {
        step_toward(r, i, r.home[i], patrol_speed, solid);
        return null;
    }
    r.pos[i] = r.home[i];
    r.state[i] = .fold;
    return .fold;
}

pub fn brace(r: *Mobs, i: usize, b: kinds.Blast, tick: u32) void {
    r.blasters.spun[r.blasters.slot[i]] = false;
    r.state[i] = .brace;
    r.timer[i] = b.wait + @as(
        u16,
        @intCast(engine.Rng.mix(tick, @intCast(i)) % (@as(u32, b.jitter) + 1)),
    );
    r.face[i] = r.blasters.cone(i);
}

pub fn braced(
    r: *Mobs,
    comptime c: kinds.KindRow,
    b: kinds.Blast,
    i: usize,
    to: @Vector(2, f32),
    dist: f32,
    tick: u32,
) ?types.Event {
    const done = r.timer[i] == 0;
    switch (r.state[i]) {
        .brace => if (kinds.pick_for(c, dist)) |k| {
            return r.wind_up(c, i, k, to);
        } else if (done and !r.quiet) {
            r.state[i] = .hiss;
            r.timer[i] = b.hiss;
            return .hiss;
        },
        .hiss => if (done) {
            r.state[i] = .bang;
            r.timer[i] = b.active;
            return .bang;
        },
        .bang => if (done) {
            r.state[i] = .vent;
            r.timer[i] = b.vent;
            return .vent;
        },
        .vent => if (done) {
            r.state[i] = .turn;
            r.timer[i] = b.turn;
        },
        .turn => if (done) {
            if (!r.blasters.spun[r.blasters.slot[i]]) r.blasters.turn(i);
            brace(r, i, b, tick);
        },
        else => unreachable,
    }
    return null;
}

pub fn circle(
    r: *Mobs,
    i: usize,
    target: @Vector(2, f32),
    spot: @Vector(2, f32),
    speed: f32,
    solid: *const grid.Tiles.Solid,
) void {
    const mid = r.middle(i);
    const left = engine.vecmath.distance(mid, spot);
    if (left <= speed) return;
    const d = engine.vecmath.distance(mid, target);
    if (d > Herd.circle_px * circle_loose) {
        r.move(i, engine.vecmath.scale(engine.vecmath.unit(spot - mid), speed), solid);
        return;
    }
    const u = engine.vecmath.unit(mid - target);
    const s = engine.vecmath.unit(spot - target);
    const turn: f32 = if (u[0] * s[1] - u[1] * s[0] >= 0) 1 else -1;
    const out = (Herd.circle_px - d) / Herd.circle_px * circle_steer;
    const v = engine.vecmath.unit(.{ -u[1] * turn + u[0] * out, u[0] * turn + u[1] * out });
    r.move(i, engine.vecmath.scale(v, @min(speed, left)), solid);
}

pub fn lie(r: *Mobs, i: usize, bed: @Vector(2, f32), solid: *const grid.Tiles.Solid) void {
    step_toward(r, i, bed, patrol_speed, solid);
    if (!r.walked[i] and r.row(i).herd == .leader) r.face[i] = Herd.watch;
}

pub fn step_toward(
    r: *Mobs,
    i: usize,
    goal: @Vector(2, f32),
    speed: f32,
    solid: *const grid.Tiles.Solid,
) void {
    const d = goal - r.pos[i];
    if (@reduce(.Add, d * d) < speed * speed) return;
    r.face[i] = engine.vecmath.unit(d);
    r.move(i, engine.vecmath.scale(r.face[i], speed), solid);
}

pub fn stride(
    r: *Mobs,
    comptime c: kinds.KindRow,
    i: usize,
    v: @Vector(2, f32),
    solid: *const grid.Tiles.Solid,
) void {
    if (c.lawn != null and specials.lawn_blocks(r, i, v)) return;
    r.move(i, v, solid);
}

fn patrol(t: Turn, comptime c: kinds.KindRow) ?types.Event {
    const r = t.r;
    const i = t.i;
    const to = t.to;
    const dist = t.dist;
    const target = t.target;
    const tick = t.tick;
    const solid = t.solid;
    if (c.herd == .member and r.herd.scatter_of(i) > 0) {
        r.herd.tick_scatter(i);
        r.move(i, engine.vecmath.scale(r.aim[i], c.run), solid);
        return null;
    }
    const herd = if (c.herd == .member) r.herd.leader(r, i) else null;
    if (herd != null and r.herd.call_of(i) > 0) {
        r.face[i] = engine.vecmath.unit(to);
        if (r.herd.call_of(i) == 1) r.state[i] = .chase;
        return null;
    }
    const center = if (herd) |l| @Vector(2, f32){
        r.middle(l)[0] - c.size / 2,
        r.middle(l)[1] - c.size / 2,
    } else r.home[i];
    if (if (r.quiet) r.herd.bed(r, i) else null) |b| {
        lie(r, i, b, solid);
    } else wander(r, i, center, tick, solid);
    if (herd == null and dist < r.spot_px(i)) return r.spots(i, target);
    if (herd == null and r.tracked(i)) return r.smelled(i, target);
    return null;
}

fn chase(t: Turn, comptime c: kinds.KindRow) ?types.Event {
    const r = t.r;
    const i = t.i;
    const mid = t.mid;
    const to = t.to;
    const dist = t.dist;
    const target = t.target;
    const solid = t.solid;
    r.face[i] = engine.vecmath.unit(to);
    if (c.herd == .member and r.herd.leader(r, i) != null and r.herd.call_of(i) != 1) {
        r.state[i] = .patrol;
    } else if (dist > c.senses.give_up and !r.tracked(i)) {
        r.state[i] = .patrol;
        if (c.herd == .member) r.herd.set_call(i, 0);
    } else if (c.herd != .leader) {
        if (kinds.pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
        stride(r, c, i, engine.vecmath.scale(engine.vecmath.unit(to), c.run), solid);
    } else if (r.herd.spot(r, i, target)) |s| {
        const busy = r.herd.busy(r, i);
        if (busy) r.timer[i] = Herd.circle_ticks;
        const k = kinds.pick_for(c, dist);
        if (!busy and k != null and engine.vecmath.distance(mid, s) < Herd.placed_px)
            return r.wind_up(c, i, k.?, to);
        if (!busy and r.timer[i] == 0 and r.herd.whistle(r, i, target)) {
            return .alert;
        }
        const was_at = r.pos[i];
        circle(r, i, target, s, c.run, solid);
        const stuck = std.meta.eql(was_at, r.pos[i]);
        if (!busy and stuck and k != null) return r.wind_up(c, i, k.?, to);
    } else {
        if (kinds.pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
        r.move(i, engine.vecmath.scale(engine.vecmath.unit(to), c.run), solid);
    }
    return null;
}

fn windup(t: Turn) ?types.Event {
    const r = t.r;
    const i = t.i;
    const a = t.a;
    const to = t.to;
    if (r.timer[i] > a.windup - a.lock) {
        r.aim[i] = engine.vecmath.unit(to);
        r.face[i] = r.aim[i];
    }
    if (r.timer[i] == 0) {
        r.state[i] = .lunge;
        r.timer[i] = a.active;
        if (a.curve > 0) collie_drive.start(r, i, a.curve, a.active);
        return .lunge;
    }
    return null;
}

fn lunging(t: Turn, comptime c: kinds.KindRow) ?types.Event {
    const r = t.r;
    const i = t.i;
    const a = t.a;
    const solid = t.solid;
    if (a.curve > 0) collie_drive.step(r, i);
    const v = engine.vecmath.scale(r.aim[i], a.speed);
    if (c.lawn) |l| if (specials.lawn_blocks(r, i, v)) return specials.brake(r, i, l);
    r.move(i, v, solid);
    if (r.timer[i] == 0) {
        if (r.state[i] == .lunge and a.gap > 0) {
            r.state[i] = .gap;
            r.timer[i] = a.gap;
        } else {
            r.state[i] = .recover;
            r.timer[i] = a.recover;
            r.aim[i] = .{ 0, 0 };
        }
    }
    return null;
}

fn recovering(t: Turn, comptime c: kinds.KindRow) ?types.Event {
    const r = t.r;
    const i = t.i;
    const target = t.target;
    const solid = t.solid;
    r.move(i, r.aim[i], solid);
    r.aim[i] = engine.vecmath.scale(r.aim[i], specials.push_fade);
    if (c.lawn) |l| if (r.state[i] != .recover) {
        if (specials.knocked_out(r, i, l)) |e| return e;
    };
    if (r.timer[i] == 0) {
        r.state[i] = .chase;
        if (c.herd == .leader and !r.herd.busy(r, i) and r.herd.whistle(r, i, target)) {
            return .alert;
        }
    }
    return null;
}
