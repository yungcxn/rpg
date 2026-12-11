//! a mob's state machine: each tick its state acts on where the target is (patrol, chase,
// wind up, lunge, recover and the kind's own), and the movement it steps with

const std = @import("std");
const grid = @import("../../world/overworld/grid.zig");
const vec = @import("engine").vec;
const Vec2 = @import("engine").vec.Vec2;
const Mobs = @import("Mobs.zig").Mobs;
const mobs = @import("Mobs.zig");
const Moves = @import("Specials.zig");
const Decoy = @import("Decoy.zig");
const types = @import("types.zig");
const rows = @import("kinds.zig");
const bend = @import("collie_drive.zig");
const KindRow = rows.KindRow;
const Event = types.Event;
const toward = vec.toward;
const tile_index = mobs.tile_index;
const stale_px = 1.5 * mobs.tile_px;
const push_fade = mobs.push_fade;
pub const patrol_radius = 36.0;
const tile_xy = mobs.tile_xy;
const placed_px = Herd.placed_px;
const circle_steer = 2;
const angle_steps_per_radian = mobs.angle_steps_per_radian;
const tile_mid = mobs.tile_mid;
const circle_ticks = Herd.circle_ticks;
const circle_loose = 1.5;
const angle_steps = mobs.angle_steps;
const wander_ticks = 150;
const scale = vec.scale;
const pick_for = rows.pick_for;
const circle_px = Herd.circle_px;
const alert_ticks = mobs.alert_ticks;
const Herd = @import("Herd.zig");
const unit = vec.unit;
const patrol_speed = 0.35;
const no_bump = mobs.no_bump;
const mix = vec.mix;
const distance = vec.distance;
const Blast = rows.Blast;
const Beam = rows.Beam;

/// what a mob's turn sees: its attack, where it is, the target, the tick and the walls
const Turn = struct {
    r: *Mobs,
    i: usize,
    a: *const rows.Attack,
    mid: Vec2,
    to: Vec2,
    dist: f32,
    target: Vec2,
    tick: u32,
    solid: *const grid.Solid,
};

// the mob acts by its state; the big states have a fn each over the turn's view
pub fn act(
    r: *Mobs,
    comptime c: KindRow,
    i: usize,
    target: Vec2,
    tick: u32,
    solid: *const grid.Solid,
) ?Event {
    const a = c.attack(r.pick[i]);
    const mid = r.middle(i);
    const to = target - mid;
    const dist = vec.len(to);
    r.walked[i] = false;
    r.bump[i] = no_bump;
    const before = r.timer[i];
    r.timer[i] -|= 1;
    if (c.footing != null) Moves.tick_legs(r, i);
    if (c.lawn != null) Moves.homecoming(r, i);
    if (c.winding) _ = r.reels[i].tick();
    r.fatigue[i].tick();
    if (c.herd == .member) r.herd.tick_call(i);
    if (r.poise_rest[i] > 0) {
        r.poise_rest[i] -= 1;
        if (r.poise_rest[i] == 0) r.poise[i] = c.poise;
    }
    if (c.shed) |d| switch (r.state[i]) {
        .patrol, .alert, .chase => if (r.herd.nearest_stray(r, i)) |s| {
            return Moves.fetch_start(r, i, d, s);
        },
        .fetch => return Moves.fetching(r, i, d, solid),
        else => {},
    };
    if (c.blast) |b| switch (r.state[i]) {
        .patrol, .alert, .chase => {
            if (distance(r.pos[i], r.home[i]) > patrol_speed) {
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
        .windup => if (Decoy.flying_in(r, i, d)) |_| return Decoy.jam(r, i, d),
        .file => return Decoy.filing(r, i),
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
            r.face[i] = unit(to);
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
        .blind => if (c.lawn) |l| Moves.blind(r, i, l, solid),
        .roll => if (c.freewheel) |f| {
            const recover = c.guard.?.then.recover;
            return Moves.rolling(r, i, f, recover, solid);
        },
        .guard => if (c.guard) |g| if (r.timer[i] == 0) {
            r.pick[i] = c.attacks.len;
            r.state[i] = .windup;
            r.timer[i] = g.then.windup;
            r.aim[i] = unit(to);
            return .windup;
        },
        .brace, .hiss, .bang, .vent, .turn, .plant, .count, .burst, .cool, .fold => {},
        .fetch, .file => {},
    }
    return null;
}

pub fn wander(r: *Mobs, i: usize, center: Vec2, tick: u32, solid: *const grid.Solid) void {
    const v = mix(tick / wander_ticks, @intCast(i));
    const angle = @as(f32, @floatFromInt(v % angle_steps)) / angle_steps_per_radian;
    const goal = Vec2{
        center[0] + @cos(angle) * patrol_radius,
        center[1] + @sin(angle) * patrol_radius,
    };
    step_toward(r, i, goal, patrol_speed, solid);
}

pub fn stalk(
    r: *Mobs,
    comptime c: KindRow,
    b: Beam,
    i: usize,
    target: Vec2,
    tick: u32,
    solid: *const grid.Solid,
) ?Event {
    const f = r.feet(i);
    const to = target - f;
    const dist = vec.len(to);
    const done = r.timer[i] == 0;
    switch (r.state[i]) {
        .fold => if (!r.quiet) {
            r.state[i] = .patrol;
            return .wake;
        } else if (dist <= b.wake) {
            r.state[i] = .alert;
            r.timer[i] = alert_ticks;
            r.face[i] = unit(to);
            return .wake;
        },
        .patrol => {
            if (r.quiet) return go_fold(r, i, solid);
            wander(r, i, r.home[i], tick, solid);
            if (dist < r.spot_px(i) and r.sees(i, target)) return r.spots(i, target);
        },
        .alert => {
            r.face[i] = unit(to);
            if (done) return plant(r, i, b, to);
        },
        .chase => {
            if (r.tripods.of(i).count > 0) {
                r.state[i] = .count;
                return null;
            }
            r.face[i] = unit(to);
            if (dist > c.senses.give_up) {
                r.state[i] = .patrol;
                return null;
            }
            if (pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
            const seen = r.sees(i, target);
            if (seen and dist >= b.near) return plant(r, i, b, to);
            const stale = distance(f, tile_mid(tile_xy(r.tripods.of(i).step))) > stale_px;
            if (stale or (tick +% @as(u32, @intCast(i))) % b.plan == 0) {
                const p = r.plan(i, target, solid, null);
                r.tripods.at(i).goal = tile_index(p.goal);
                r.tripods.at(i).step = tile_index(p.first);
            }
            const s = tile_mid(tile_xy(r.tripods.of(i).step));
            const way = s - f;
            if (vec.len2(way) > c.run * c.run) {
                r.move(i, scale(unit(way), c.run), solid);
                if (!seen) r.face[i] = unit(way);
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
            if (pick_for(c, dist)) |k| {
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
            r.face[i] = unit(to);
            const lock = r.lock_on(i, target, tick);
            r.tripods.at(i).beam = toward(r.tripods.of(i).beam, lock, b.follow);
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

pub fn plant(r: *Mobs, i: usize, b: Beam, to: Vec2) Event {
    r.state[i] = .plant;
    r.timer[i] = b.plant;
    r.face[i] = unit(to);
    return .plant;
}

pub fn go_fold(r: *Mobs, i: usize, solid: *const grid.Solid) ?Event {
    if (distance(r.pos[i], r.home[i]) > patrol_speed) {
        step_toward(r, i, r.home[i], patrol_speed, solid);
        return null;
    }
    r.pos[i] = r.home[i];
    r.state[i] = .fold;
    return .fold;
}

pub fn brace(r: *Mobs, i: usize, b: Blast, tick: u32) void {
    r.blasters.spun[r.blasters.slot[i]] = false;
    r.state[i] = .brace;
    r.timer[i] = b.wait + @as(u16, @intCast(mix(tick, @intCast(i)) % (@as(u32, b.jitter) + 1)));
    r.face[i] = r.blasters.cone(i);
}

pub fn braced(
    r: *Mobs,
    comptime c: KindRow,
    b: Blast,
    i: usize,
    to: Vec2,
    dist: f32,
    tick: u32,
) ?Event {
    const done = r.timer[i] == 0;
    switch (r.state[i]) {
        .brace => if (pick_for(c, dist)) |k| {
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
    target: Vec2,
    spot: Vec2,
    speed: f32,
    solid: *const grid.Solid,
) void {
    const mid = r.middle(i);
    const left = distance(mid, spot);
    if (left <= speed) return;
    const d = distance(mid, target);
    if (d > circle_px * circle_loose) {
        r.move(i, scale(unit(spot - mid), speed), solid);
        return;
    }
    const u = unit(mid - target);
    const s = unit(spot - target);
    const turn: f32 = if (u[0] * s[1] - u[1] * s[0] >= 0) 1 else -1;
    const out = (circle_px - d) / circle_px * circle_steer;
    const v = unit(.{ -u[1] * turn + u[0] * out, u[0] * turn + u[1] * out });
    r.move(i, scale(v, @min(speed, left)), solid);
}

pub fn lie(r: *Mobs, i: usize, bed: Vec2, solid: *const grid.Solid) void {
    step_toward(r, i, bed, patrol_speed, solid);
    if (!r.walked[i] and r.row(i).herd == .leader) r.face[i] = Herd.watch;
}

pub fn step_toward(
    r: *Mobs,
    i: usize,
    goal: Vec2,
    speed: f32,
    solid: *const grid.Solid,
) void {
    const d = goal - r.pos[i];
    if (vec.len2(d) < speed * speed) return;
    r.face[i] = unit(d);
    r.move(i, scale(r.face[i], speed), solid);
}

pub fn stride(
    r: *Mobs,
    comptime c: KindRow,
    i: usize,
    v: Vec2,
    solid: *const grid.Solid,
) void {
    if (c.lawn != null and Moves.lawn_blocks(r, i, v)) return;
    r.move(i, v, solid);
}

fn patrol(t: Turn, comptime c: KindRow) ?Event {
    const r = t.r;
    const i = t.i;
    const to = t.to;
    const dist = t.dist;
    const target = t.target;
    const tick = t.tick;
    const solid = t.solid;
    if (c.herd == .member and r.herd.scatter_of(i) > 0) {
        r.herd.tick_scatter(i);
        r.move(i, scale(r.aim[i], c.run), solid);
        return null;
    }
    const herd = if (c.herd == .member) r.herd.leader(r, i) else null;
    if (herd != null and r.herd.call_of(i) > 0) {
        r.face[i] = unit(to);
        if (r.herd.call_of(i) == 1) r.state[i] = .chase;
        return null;
    }
    const center = if (herd) |l| Vec2{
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

fn chase(t: Turn, comptime c: KindRow) ?Event {
    const r = t.r;
    const i = t.i;
    const mid = t.mid;
    const to = t.to;
    const dist = t.dist;
    const target = t.target;
    const solid = t.solid;
    r.face[i] = unit(to);
    if (c.herd == .member and r.herd.leader(r, i) != null and r.herd.call_of(i) != 1) {
        r.state[i] = .patrol;
    } else if (dist > c.senses.give_up and !r.tracked(i)) {
        r.state[i] = .patrol;
        if (c.herd == .member) r.herd.set_call(i, 0);
    } else if (c.herd != .leader) {
        if (pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
        stride(r, c, i, scale(unit(to), c.run), solid);
    } else if (r.herd.spot(r, i, target)) |s| {
        const busy = r.herd.busy(r, i);
        if (busy) r.timer[i] = circle_ticks;
        const k = pick_for(c, dist);
        if (!busy and k != null and distance(mid, s) < placed_px)
            return r.wind_up(c, i, k.?, to);
        if (!busy and r.timer[i] == 0 and r.herd.whistle(r, i, target)) {
            return .alert;
        }
        const was_at = r.pos[i];
        circle(r, i, target, s, c.run, solid);
        const stuck = std.meta.eql(was_at, r.pos[i]);
        if (!busy and stuck and k != null) return r.wind_up(c, i, k.?, to);
    } else {
        if (pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
        r.move(i, scale(unit(to), c.run), solid);
    }
    return null;
}

fn windup(t: Turn) ?Event {
    const r = t.r;
    const i = t.i;
    const a = t.a;
    const to = t.to;
    if (r.timer[i] > a.windup - a.lock) {
        r.aim[i] = unit(to);
        r.face[i] = r.aim[i];
    }
    if (r.timer[i] == 0) {
        r.state[i] = .lunge;
        r.timer[i] = a.active;
        if (a.curve > 0) bend.start(r, i, a.curve, a.active);
        return .lunge;
    }
    return null;
}

fn lunging(t: Turn, comptime c: KindRow) ?Event {
    const r = t.r;
    const i = t.i;
    const a = t.a;
    const solid = t.solid;
    if (a.curve > 0) bend.step(r, i);
    const v = scale(r.aim[i], a.speed);
    if (c.lawn) |l| if (Moves.lawn_blocks(r, i, v)) return Moves.brake(r, i, l);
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

fn recovering(t: Turn, comptime c: KindRow) ?Event {
    const r = t.r;
    const i = t.i;
    const target = t.target;
    const solid = t.solid;
    r.move(i, r.aim[i], solid);
    r.aim[i] = scale(r.aim[i], push_fade);
    if (c.lawn) |l| if (r.state[i] != .recover) {
        if (Moves.knocked_out(r, i, l)) |e| return e;
    };
    if (r.timer[i] == 0) {
        r.state[i] = .chase;
        if (c.herd == .leader and !r.herd.busy(r, i) and r.herd.whistle(r, i, target)) {
            return .alert;
        }
    }
    return null;
}
