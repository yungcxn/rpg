//! rogue robots: per kind comptime rows, struct of arrays, deterministic
// FIXME: 1042 lines: the Robots table, its queries, the state machine (act 177 lines, stalk 107)
// and hit, move and circle: by the x/ rule robots.zig keeps the table and the queries, the
// state machine moves to robots/act.zig with one fn per state; the 20 re-exports below
// (types, creatures, Band from land/, Fatigue from fight/) go with the facade pattern

const std = @import("std");
const grid = @import("../land/world/grid.zig");
const sight = @import("sight.zig");
const vec = @import("robots/vec.zig");
const Herd = @import("robots/Herd.zig");
const Blasters = @import("robots/Blasters.zig");
const Tripods = @import("robots/Tripods.zig").Tripods;
pub const Reel = @import("robots/Reel.zig");
pub const Fatigue = @import("../fight/Fatigue.zig");
pub const Moves = @import("robots/Moves.zig");
const types = @import("robots/types.zig");
const cre = @import("robots/creatures.zig");
const bend = @import("robots/bend.zig");
const Drift = @import("../land/Drift.zig");

pub const max = types.max;
pub const State = types.State;
pub const Kind = types.Kind;
pub const Event = types.Event;
pub const Hit = types.Hit;
pub const Attack = cre.Attack;
pub const Senses = cre.Senses;
pub const Guard = cre.Guard;
pub const Blast = cre.Blast;
pub const Beam = cre.Beam;
pub const Creature = cre.Creature;
pub const Footing = cre.Footing;
pub const no_bump = 255;
pub const Knock = @import("robots/Knock.zig");
pub const Decoy = @import("robots/Decoy.zig");
pub const creatures = cre.creatures;
pub const Band = @import("../land/Band.zig");
const pick_for = cre.pick_for;
const grazer = cre.grazer;

pub const call_ticks = Herd.call_ticks;
// a misfired attack's extra stand on top of its recover
pub const stall_ticks = 24;
pub const scatter_ticks = Herd.scatter_ticks;
const circle_px = Herd.circle_px;
const placed_px = Herd.placed_px;
const circle_ticks = Herd.circle_ticks;
const toward = vec.toward;
const unit = vec.unit;
const scale = vec.scale;
const distance = vec.distance;
const mix = vec.mix;

pub const patrol_radius = 36.0;
const patrol_speed = 0.35;
const alert_ticks = 22;
pub const stagger_ticks = 14;
const stagger_push = 1.8;
pub const open_ticks = 60;
const parry_push = 1.2;
const push_fade = Moves.push_fade;

/// the push (px a tick, fading) that carries a staggered machine `px` before it stands again
pub fn push_for(px: f32) f32 {
    return px * (1 - push_fade) / comptime (1 - std.math.pow(f32, push_fade, stagger_ticks));
}
const bounce = 0.5;
const wander_ticks = 150;
const angle_steps = 628;
const angle_steps_per_radian = 100.0;
const circle_loose = 1.5;
const circle_steer = 2;
// a lock in chaff jumps to a new point round its target every `lock_jump_ticks`, up to
// `scatter_px` from it per step of chaff density
const lock_jump_ticks = 8;
const scatter_px = 2.0;

pub const Robots = struct {
    n: usize = 0,
    kind: [max]Kind = @splat(.grazer),
    home: [max][2]f32 = @splat(.{ 0, 0 }),
    pos: [max][2]f32 = @splat(.{ 0, 0 }),
    state: [max]State = @splat(.patrol),
    timer: [max]u16 = @splat(0),
    hp: [max]u8 = @splat(grazer.hp),
    poise: [max]u8 = @splat(grazer.poise),
    poise_rest: [max]u8 = @splat(0),
    pick: [max]u8 = @splat(0),
    aim: [max][2]f32 = @splat(.{ 0, 0 }),
    face: [max][2]f32 = @splat(.{ 0, 1 }),
    bend: [max]f32 = @splat(0),
    herd: Herd = .{},
    blasters: Blasters = .{},
    tripods: Tripods = .{},
    reels: [max]Reel = @splat(.{}),
    fatigue: [max]Fatigue = @splat(.{}),
    walked: [max]bool = @splat(false),
    bump: [max]u8 = @splat(no_bump),
    quiet: bool = false,
    band: Band = Band.everywhere,
    cover: *const grid.Solid = &no_cover,
    drift: [2]f32 = .{ 0, 0 },
    was: ?[2]f32 = null,
    // the clouds each body stands in and the target's (Game/Clouds.zig sets them each tick)
    air: [max]Drift.Air = @splat(.{}),
    target_air: Drift.Air = .{},

    pub fn init(homes: []const [2]f32, kinds: []const Kind) Robots {
        var r: Robots = .{ .n = @min(homes.len, max) };
        for (homes[0..r.n], kinds[0..r.n], 0..) |h, k, i| {
            r.home[i] = h;
            r.pos[i] = h;
            r.kind[i] = k;
            r.hp[i] = creatures.get(k).hp;
            r.poise[i] = creatures.get(k).poise;
        }
        for (0..r.n) |i| {
            if (creatures.get(r.kind[i]).herd != .member) continue;
            var near: f32 = Herd.join_px;
            var lead: ?usize = null;
            for (0..r.n) |l| {
                const d = distance(r.home[l], r.home[i]);
                if (creatures.get(r.kind[l]).herd != .leader or d >= near) continue;
                near = d;
                lead = l;
            }
            if (lead) |l| r.herd.join(i, l);
        }
        for (0..r.n) |i| r.join_tables(i);
        return r;
    }

    /// robot i takes its row in its kind's side tables (a blast face, a beam); a kind changed
    /// in place (ctl kind) takes it then
    pub fn join_tables(r: *Robots, i: usize) void {
        const kind = creatures.get(r.kind[i]);
        if (kind.blast != null and !r.blasters.has(i)) r.blasters.add(i);
        if (kind.beam != null and !r.tripods.has(i)) r.tripods.add(i);
    }

    // how near the target must come to be seen: half as near when smoke hangs round either
    pub fn spot_px(r: *const Robots, i: usize) f32 {
        const spot = r.row(i).senses.spot;
        return if (r.air[i].smoked or r.target_air.smoked) spot / 2 else spot;
    }

    // a nose downwind of the target smells where it is
    pub fn tracked(r: *const Robots, i: usize) bool {
        return r.row(i).senses.nose and r.air[i].tracked;
    }

    pub fn chaffed(r: *const Robots, i: usize) bool {
        const chaff = @max(r.air[i].chaff, r.target_air.chaff);
        return r.row(i).beam != null and chaff >= Drift.chaffed_at;
    }

    // the point a lock follows: the target, or in chaff a point scattered round it
    pub fn lock_on(r: *const Robots, i: usize, target: [2]f32, tick: u32) [2]f32 {
        if (!r.chaffed(i)) return target;
        const chaff: f32 = @floatFromInt(@max(r.air[i].chaff, r.target_air.chaff));
        const v = mix(tick / lock_jump_ticks, @intCast(i));
        const angle = @as(f32, @floatFromInt(v % angle_steps)) / angle_steps_per_radian;
        const reach = chaff * scatter_px;
        return .{ target[0] + @cos(angle) * reach, target[1] + @sin(angle) * reach };
    }

    fn smelled(r: *Robots, i: usize, target: [2]f32) Event {
        const e = r.spots(i, target);
        return if (r.row(i).herd == .leader) e else .scent;
    }

    fn spots(r: *Robots, i: usize, target: [2]f32) Event {
        const m = r.middle(i);
        r.face[i] = unit(.{ target[0] - m[0], target[1] - m[1] });
        if (r.row(i).herd == .leader and r.herd.whistle(r, i, target)) return .alert;
        r.state[i] = .alert;
        r.timer[i] = alert_ticks;
        return .alert;
    }

    fn wind_up(r: *Robots, comptime c: Creature, i: usize, k: u8, to: [2]f32) Event {
        if (c.herd == .member) r.herd.set_call(i, 0);
        r.pick[i] = k;
        r.state[i] = .windup;
        r.timer[i] = c.attacks[k].windup;
        r.aim[i] = unit(to);
        r.face[i] = r.aim[i];
        return .windup;
    }

    pub fn row(r: *const Robots, i: usize) *const Creature {
        return creatures.getPtrConst(r.kind[i]);
    }

    pub fn strike(r: *const Robots, i: usize) *const Attack {
        return r.row(i).attack(r.pick[i]);
    }

    pub fn body_of(r: *const Robots, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).body;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    pub fn base_of(r: *const Robots, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).base;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    pub fn strike_box(r: *const Robots, i: usize) [4]f32 {
        const b = r.body_of(i);
        const d = scale(r.aim[i], r.strike(i).claw);
        const x = b[0] + @min(0, d[0]);
        const y = b[1] + @min(0, d[1]);
        return .{ x, y, b[2] + @abs(d[0]), b[3] + @abs(d[1]) };
    }

    pub fn middle(r: *const Robots, i: usize) [2]f32 {
        const b = r.body_of(i);
        return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
    }

    pub fn alive(r: *const Robots, i: usize) bool {
        return r.state[i] != .down;
    }

    pub fn lunging(r: *const Robots, i: usize) bool {
        return r.state[i] == .lunge or r.state[i] == .again;
    }

    pub fn open(r: *const Robots, i: usize) bool {
        return r.state[i] == .open or r.state[i] == .flipped or r.state[i] == .blind;
    }

    pub fn in_blast(r: *const Robots, i: usize, at: [2]f32) bool {
        const b = r.row(i).blast orelse return false;
        const mid = r.middle(i);
        const d = [2]f32{ at[0] - mid[0], at[1] - mid[1] };
        const len = @sqrt(d[0] * d[0] + d[1] * d[1]);
        if (len > b.depth) return false;
        if (len < vec.min_len) return true;
        const along = (d[0] * r.blasters.cone(i)[0] + d[1] * r.blasters.cone(i)[1]) / len;
        return along >= @cos(std.math.degreesToRadians(b.cone / 2));
    }

    pub fn in_ring(r: *const Robots, i: usize, at: [2]f32) bool {
        const b = r.row(i).blast orelse return false;
        return distance(r.middle(i), at) <= b.ring;
    }

    pub fn feet(r: *const Robots, i: usize) [2]f32 {
        const b = r.base_of(i);
        return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
    }

    pub fn track(r: *Robots, target: [2]f32) void {
        const was = r.was orelse target;
        r.drift = .{ target[0] - was[0], target[1] - was[1] };
        r.was = target;
    }

    pub fn sees(r: *const Robots, i: usize, target: [2]f32) bool {
        const b = r.row(i).beam orelse return false;
        const f = r.feet(i);
        if (!r.alive(i) or distance(f, target) > b.range) return false;
        if (!in_view(b, f, target)) return false;
        return sight.clear(r.cover, f, target);
    }

    fn beam_held(r: *const Robots, i: usize) bool {
        for (0..r.n) |j| {
            if (j == i or r.row(j).beam == null) continue;
            const counting = r.state[j] == .count and r.tripods.of(j).count > 0;
            if (r.state[j] == .burst or counting) return true;
        }
        return false;
    }

    pub fn lookout(r: *const Robots, i: usize, target: [2]f32) Lookout {
        const c = r.row(i);
        const b = c.beam.?;
        const lead = scale(r.drift, b.lead);
        const len = @sqrt(lead[0] * lead[0] + lead[1] * lead[1]);
        const ahead = if (len > b.lead_most) scale(lead, b.lead_most / len) else lead;
        return .{
            .cover = r.cover,
            .beam = b,
            .kick = c.attacks[0].reach,
            .ear = target,
            .ahead = .{ target[0] + ahead[0], target[1] + ahead[1] },
            .goal = tile_xy(r.tripods.of(i).goal),
        };
    }

    pub fn plan(
        r: *const Robots,
        i: usize,
        target: [2]f32,
        walk: *const grid.Solid,
        out: ?*sight.Scores,
    ) sight.Pick {
        return sight.seek(walk, tile_at(r.feet(i)), r.lookout(i, target), out).?;
    }

    pub fn beam_line(r: *const Robots, i: usize) [2][2]f32 {
        const b = r.row(i).beam.?;
        const f = r.feet(i);
        if (r.tripods.of(i).spent) return .{ f, r.tripods.of(i).beam };
        const dir = unit(.{ r.tripods.of(i).beam[0] - f[0], r.tripods.of(i).beam[1] - f[1] });
        const far = [2]f32{ f[0] + dir[0] * b.length, f[1] + dir[1] * b.length };
        const t = sight.cast(r.cover, f, far) orelse 1;
        return .{ f, .{ f[0] + (far[0] - f[0]) * t, f[1] + (far[1] - f[1]) * t } };
    }

    pub fn update(
        r: *Robots,
        i: usize,
        target: [2]f32,
        tick: u32,
        solid: *const grid.Solid,
    ) ?Event {
        if (r.asleep(i)) {
            r.rest(i);
            return null;
        }
        switch (r.kind[i]) {
            inline else => |k| return r.act(creatures.get(k), i, target, tick, solid),
        }
    }

    pub fn asleep(r: *const Robots, i: usize) bool {
        const half = r.row(i).size / 2;
        const home = [2]f32{ r.home[i][0] + half, r.home[i][1] + half };
        return !r.band.holds(r.middle(i)) and !r.band.holds(home);
    }

    pub fn rest(r: *Robots, i: usize) void {
        const c = r.row(i);
        r.pos[i] = r.home[i];
        r.state[i] = .patrol;
        r.hp[i] = c.hp;
        r.poise[i] = c.poise;
        r.poise_rest[i] = 0;
        r.walked[i] = false;
        r.bump[i] = no_bump;
        r.fatigue[i] = .{};
        if (c.herd == .member) r.herd.reset(i);
        if (c.footing != null) {
            r.tripods.at(i).legs = 0;
            r.tripods.at(i).leg_clock = 0;
        }
        r.drop_count(i);
    }

    // FIXME: every state in one 177 line switch, the herd's leader and member branches inline
    // in patrol and chase (four nested herd tests in chase alone): a fn per state, and the
    // herd's choices asked of Herd.zig, so a new state or herd role is one place
    fn act(
        r: *Robots,
        comptime c: Creature,
        i: usize,
        target: [2]f32,
        tick: u32,
        solid: *const grid.Solid,
    ) ?Event {
        const a = c.attack(r.pick[i]);
        const mid = r.middle(i);
        const to = [2]f32{ target[0] - mid[0], target[1] - mid[1] };
        const dist = @sqrt(to[0] * to[0] + to[1] * to[1]);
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
                    r.step_toward(i, r.home[i], patrol_speed, solid);
                    return null;
                }
                r.pos[i] = r.home[i];
                r.brace(i, b, tick);
                return null;
            },
            .brace, .hiss, .bang, .vent, .turn => return r.braced(c, b, i, to, dist, tick),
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
                return r.stalk(c, b, i, target, tick, solid);
            },
            else => {},
        };
        switch (r.state[i]) {
            .down => {},
            .patrol => {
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
                const center = if (herd) |l| [2]f32{
                    r.middle(l)[0] - c.size / 2,
                    r.middle(l)[1] - c.size / 2,
                } else r.home[i];
                if (if (r.quiet) r.herd.bed(r, i) else null) |b| {
                    r.lie(i, b, solid);
                } else r.wander(i, center, tick, solid);
                if (herd == null and dist < r.spot_px(i)) return r.spots(i, target);
                if (herd == null and r.tracked(i)) return r.smelled(i, target);
            },
            .alert => {
                r.face[i] = unit(to);
                if (r.timer[i] == 0) r.state[i] = .chase;
            },
            .chase => {
                r.face[i] = unit(to);
                if (c.herd == .member and r.herd.leader(r, i) != null and r.herd.call_of(i) != 1) {
                    r.state[i] = .patrol;
                } else if (dist > c.senses.give_up and !r.tracked(i)) {
                    r.state[i] = .patrol;
                    if (c.herd == .member) r.herd.set_call(i, 0);
                } else if (c.herd != .leader) {
                    if (pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
                    r.stride(c, i, scale(unit(to), c.run), solid);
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
                    r.circle(i, target, s, c.run, solid);
                    const stuck = std.meta.eql(was_at, r.pos[i]);
                    if (!busy and stuck and k != null) return r.wind_up(c, i, k.?, to);
                } else {
                    if (pick_for(c, dist)) |k| return r.wind_up(c, i, k, to);
                    r.move(i, scale(unit(to), c.run), solid);
                }
            },
            .windup => {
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
            },
            .lunge, .again => {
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
            },
            .gap => if (r.timer[i] == 0) {
                r.state[i] = .again;
                r.timer[i] = a.again;
                return .lunge;
            },
            .recover, .stagger, .open, .flipped => {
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
            },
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

    fn wander(r: *Robots, i: usize, center: [2]f32, tick: u32, solid: *const grid.Solid) void {
        const v = mix(tick / wander_ticks, @intCast(i));
        const angle = @as(f32, @floatFromInt(v % angle_steps)) / angle_steps_per_radian;
        const goal = [2]f32{
            center[0] + @cos(angle) * patrol_radius,
            center[1] + @sin(angle) * patrol_radius,
        };
        r.step_toward(i, goal, patrol_speed, solid);
    }

    fn stalk(
        r: *Robots,
        comptime c: Creature,
        b: Beam,
        i: usize,
        target: [2]f32,
        tick: u32,
        solid: *const grid.Solid,
    ) ?Event {
        const f = r.feet(i);
        const to = [2]f32{ target[0] - f[0], target[1] - f[1] };
        const dist = @sqrt(to[0] * to[0] + to[1] * to[1]);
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
                if (r.quiet) return r.go_fold(i, solid);
                r.wander(i, r.home[i], tick, solid);
                if (dist < r.spot_px(i) and r.sees(i, target)) return r.spots(i, target);
            },
            .alert => {
                r.face[i] = unit(to);
                if (done) return r.plant(i, b, to);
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
                if (seen and dist >= b.near) return r.plant(i, b, to);
                const stale = distance(f, tile_mid(tile_xy(r.tripods.of(i).step))) > stale_px;
                if (stale or (tick +% @as(u32, @intCast(i))) % b.plan == 0) {
                    const p = r.plan(i, target, solid, null);
                    r.tripods.at(i).goal = tile_index(p.goal);
                    r.tripods.at(i).step = tile_index(p.first);
                }
                const s = tile_mid(tile_xy(r.tripods.of(i).step));
                const way = [2]f32{ s[0] - f[0], s[1] - f[1] };
                if (way[0] * way[0] + way[1] * way[1] > c.run * c.run) {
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
                if (r.sees(i, target)) return r.plant(i, b, to);
                r.state[i] = .chase;
            },
            else => unreachable,
        }
        return null;
    }

    pub fn drop_count(r: *Robots, i: usize) void {
        if (!r.tripods.has(i)) return;
        r.tripods.at(i).count = 0;
        r.tripods.at(i).lost = 0;
    }

    fn plant(r: *Robots, i: usize, b: Beam, to: [2]f32) Event {
        r.state[i] = .plant;
        r.timer[i] = b.plant;
        r.face[i] = unit(to);
        return .plant;
    }

    fn go_fold(r: *Robots, i: usize, solid: *const grid.Solid) ?Event {
        if (distance(r.pos[i], r.home[i]) > patrol_speed) {
            r.step_toward(i, r.home[i], patrol_speed, solid);
            return null;
        }
        r.pos[i] = r.home[i];
        r.state[i] = .fold;
        return .fold;
    }

    fn brace(r: *Robots, i: usize, b: Blast, tick: u32) void {
        r.blasters.spun[r.blasters.slot[i]] = false;
        r.state[i] = .brace;
        r.timer[i] = b.wait + @as(u16, @intCast(mix(tick, @intCast(i)) % (@as(u32, b.jitter) + 1)));
        r.face[i] = r.blasters.cone(i);
    }

    fn braced(
        r: *Robots,
        comptime c: Creature,
        b: Blast,
        i: usize,
        to: [2]f32,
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
                r.brace(i, b, tick);
            },
            else => unreachable,
        }
        return null;
    }

    pub fn landed(r: *Robots, i: usize) void {
        const a = r.strike(i);
        if (r.state[i] == .lunge and a.gap > 0) {
            r.state[i] = .gap;
            r.timer[i] = a.gap;
            return;
        }
        r.state[i] = .recover;
        r.timer[i] = a.recover;
        r.aim[i] = scale(r.aim[i], -a.speed * bounce);
    }

    /// held on a blade (Dreck's stuck twist, Shears' snap): a struck one stands where it is,
    /// still reeling, for `ticks` more at least
    pub fn pin(r: *Robots, i: usize, ticks: u16) void {
        switch (r.state[i]) {
            .stagger, .open, .flipped => {},
            else => return,
        }
        r.aim[i] = .{ 0, 0 };
        r.timer[i] = @max(r.timer[i], ticks);
    }

    /// its attack jams as it starts (Dreck's gunk): no blow, it stands through a long recover
    pub fn stall(r: *Robots, i: usize) void {
        r.state[i] = .recover;
        r.timer[i] = r.strike(i).recover + stall_ticks;
        r.aim[i] = .{ 0, 0 };
    }

    // knocked off balance away from `from` (Ring True's clang): only a kind with the plain
    // chase and lunge, only out of a free or attacking stance; it chases again after
    pub fn stagger(r: *Robots, i: usize, from: [2]f32) bool {
        if (!r.alive(i)) return false;
        const c = r.row(i);
        const own = c.blast != null or c.beam != null or c.decoy != null or c.winding;
        if (own) return false;
        switch (r.state[i]) {
            .patrol, .alert, .chase, .windup, .lunge, .recover => {},
            else => return false,
        }
        const mid = r.middle(i);
        r.state[i] = .stagger;
        r.drop_count(i);
        r.timer[i] = stagger_ticks;
        r.aim[i] = scale(unit(.{ mid[0] - from[0], mid[1] - from[1] }), stagger_push);
        return true;
    }

    /// thrown along `v` (px a tick, fading as a stagger push) by a move's knock (Game/Knocks.zig):
    /// a free one with the plain chase staggers for it, a staggered, opened or flipped one keeps
    /// its state; a guard, a roll or a kind's own stance holds its ground
    pub fn hurl(r: *Robots, i: usize, v: [2]f32) bool {
        if (!r.alive(i)) return false;
        const c = r.row(i);
        const own = c.blast != null or c.beam != null or c.decoy != null or c.winding;
        switch (r.state[i]) {
            .open, .flipped => {},
            .stagger => r.timer[i] = @max(r.timer[i], stagger_ticks),
            .patrol, .alert, .chase, .windup, .lunge, .recover => {
                if (own) return false;
                r.state[i] = .stagger;
                r.drop_count(i);
                r.timer[i] = stagger_ticks;
            },
            else => return false,
        }
        r.aim[i] = v;
        return true;
    }

    pub fn parried(r: *Robots, i: usize, from: [2]f32) void {
        const mid = r.middle(i);
        r.state[i] = .open;
        r.drop_count(i);
        r.timer[i] = open_ticks;
        r.aim[i] = scale(unit(.{ mid[0] - from[0], mid[1] - from[1] }), parry_push);
    }

    pub fn hit(r: *Robots, i: usize, from: [2]f32, damage: u8, poise: u8) Hit {
        return r.hit_by(i, from, damage, poise, .none);
    }

    /// a struck machine already moving (staggered, opened, flipped) dragged `px` toward `to`
    /// over the ticks it still moves (Fallow's hook); one standing its ground is not
    pub fn pull(r: *Robots, i: usize, to: [2]f32, px: f32) void {
        switch (r.state[i]) {
            .stagger, .open, .flipped => {},
            else => return,
        }
        const left: f32 = @floatFromInt(r.timer[i]);
        if (left == 0) return;
        const carried = (1 - std.math.pow(f32, push_fade, left)) / (1 - push_fade);
        const mid = r.middle(i);
        r.aim[i] = scale(unit(.{ to[0] - mid[0], to[1] - mid[1] }), px / carried);
    }

    /// a hooked machine (Well Chain's reel) drawn `px` this tick toward `to`, held staggered
    /// for `ticks` more once the reel lets go; one already reeling off balance or knocked
    /// blind stays as it is (a grazer dragged off its lawn goes blind once)
    pub fn reel(
        r: *Robots,
        i: usize,
        to: [2]f32,
        px: f32,
        ticks: u8,
        solid: *const grid.Solid,
    ) void {
        switch (r.state[i]) {
            .stagger, .open, .flipped, .blind => {},
            else => r.state[i] = .stagger,
        }
        r.timer[i] = @max(r.timer[i], ticks);
        r.aim[i] = .{ 0, 0 };
        const mid = r.middle(i);
        r.move(i, scale(unit(.{ to[0] - mid[0], to[1] - mid[1] }), px), solid);
    }

    /// hp a status drains (poison): no blow, no poise or stagger; true when it falls
    pub fn drain(r: *Robots, i: usize, hp: u8) bool {
        if (!r.alive(i) or hp == 0) return false;
        r.hp[i] -|= hp;
        if (r.hp[i] > 0) return false;
        r.fall(i);
        return true;
    }

    fn fall(r: *Robots, i: usize) void {
        const c = r.row(i);
        r.state[i] = .down;
        r.drop_count(i);
        if (c.death > 0) r.timer[i] = c.death;
        if (c.herd == .leader) r.herd.scatter_from(r, i);
    }

    pub fn hit_by(r: *Robots, i: usize, from: [2]f32, damage: u8, poise: u8, b: Fatigue.Blow) Hit {
        if (!r.alive(i)) return .none;
        const c = r.row(i);
        const mid = r.middle(i);
        const away = unit(.{ mid[0] - from[0], mid[1] - from[1] });
        const behind = away[0] * r.face[i][0] + away[1] * r.face[i][1] > 0;
        if (c.freewheel) |f| if (r.state[i] == .guard and Moves.side_of(away, r.face[i], f.side)) {
            Moves.roll_start(r, i, f, away);
            return .rolled;
        };
        if (r.state[i] == .roll) return .clink;
        if (r.state[i] == .guard and !behind and poise < c.guard.?.holds) return .clink;
        r.hp[i] -|= r.fatigue[i].land(Fatigue.face_of(away, r.face[i]), b, damage);
        if (r.hp[i] == 0) {
            r.fall(i);
            return .down;
        }
        if (r.herd.leader(r, i)) |l| if (r.state[l] == .patrol) {
            _ = r.spots(l, from);
        };
        const venting = c.blast != null and r.state[i] == .vent;
        const cooling = c.beam != null and r.state[i] == .cool;
        const filing = c.decoy != null and r.state[i] == .file;
        const soft = if (venting) c.blast.?.soft else if (cooling) c.beam.?.soft else if (filing)
            c.decoy.?.weak
        else
            1;
        const taken = (if (behind) poise *| c.back else poise) *| soft;
        const chipped = r.poise[i] < c.poise;
        r.poise[i] -|= taken;
        const broke = r.poise[i] == 0;
        const was_open = r.open(i);
        if (broke) {
            r.poise[i] = c.poise;
            r.poise_rest[i] = 0;
        } else if (taken > 0) r.poise_rest[i] = c.rest;
        if (!broke and !was_open) {
            const tucks = switch (r.state[i]) {
                .patrol, .alert, .chase, .recover, .stagger => true,
                else => false,
            };
            if (c.guard) |g| if (chipped and taken > 0 and tucks) {
                r.state[i] = .guard;
                r.timer[i] = g.ticks;
                r.aim[i] = .{ 0, 0 };
                r.face[i] = .{ -away[0], -away[1] };
                return .chip;
            };
            if (c.turnabout) |t| if (Moves.turnabout(r, i, t, c.blast.?, away)) return .turned;
            if (c.footing) |f| if (Moves.footing(r, i, f, c, away)) |h| return h;
            if (c.winding) if (Reel.wind(r, i, behind)) |h| return h;
            if (r.state[i] == .patrol or r.state[i] == .fold) r.state[i] = .chase;
            return .chip;
        }
        const opens = broke and !was_open;
        const flips = opens and c.flip > 0;
        r.state[i] = if (flips) .flipped else if (opens) .open else .stagger;
        r.timer[i] = if (flips) c.flip else if (opens) open_ticks else stagger_ticks;
        r.aim[i] = scale(away, stagger_push);
        r.drop_count(i);
        return if (broke) .broke else .chip;
    }

    fn circle(
        r: *Robots,
        i: usize,
        target: [2]f32,
        spot: [2]f32,
        speed: f32,
        solid: *const grid.Solid,
    ) void {
        const mid = r.middle(i);
        const left = distance(mid, spot);
        if (left <= speed) return;
        const d = distance(mid, target);
        if (d > circle_px * circle_loose) {
            r.move(i, scale(unit(.{ spot[0] - mid[0], spot[1] - mid[1] }), speed), solid);
            return;
        }
        const u = unit(.{ mid[0] - target[0], mid[1] - target[1] });
        const s = unit(.{ spot[0] - target[0], spot[1] - target[1] });
        const turn: f32 = if (u[0] * s[1] - u[1] * s[0] >= 0) 1 else -1;
        const out = (circle_px - d) / circle_px * circle_steer;
        const v = unit(.{ -u[1] * turn + u[0] * out, u[0] * turn + u[1] * out });
        r.move(i, scale(v, @min(speed, left)), solid);
    }

    fn lie(r: *Robots, i: usize, bed: [2]f32, solid: *const grid.Solid) void {
        r.step_toward(i, bed, patrol_speed, solid);
        if (!r.walked[i] and r.row(i).herd == .leader) r.face[i] = Herd.watch;
    }

    fn step_toward(
        r: *Robots,
        i: usize,
        goal: [2]f32,
        speed: f32,
        solid: *const grid.Solid,
    ) void {
        const d = [2]f32{ goal[0] - r.pos[i][0], goal[1] - r.pos[i][1] };
        if (d[0] * d[0] + d[1] * d[1] < speed * speed) return;
        r.face[i] = unit(d);
        r.move(i, scale(r.face[i], speed), solid);
    }

    fn stride(
        r: *Robots,
        comptime c: Creature,
        i: usize,
        v: [2]f32,
        solid: *const grid.Solid,
    ) void {
        if (c.lawn != null and Moves.lawn_blocks(r, i, v)) return;
        r.move(i, v, solid);
    }

    pub fn move(r: *Robots, i: usize, v: [2]f32, solid: *const grid.Solid) void {
        inline for (0..2) |axis| {
            const before = r.pos[i][axis];
            r.pos[i][axis] += v[axis];
            if (grid.first_solid_in(solid, r.base_of(i)) != null) {
                r.pos[i][axis] = before;
            } else if (v[axis] != 0) r.walked[i] = true;
        }
    }
};

pub const Lookout = struct {
    cover: *const grid.Solid,
    beam: Beam,
    kick: f32,
    ear: [2]f32,
    ahead: [2]f32,
    goal: [2]i32,

    pub const sees_ear = 100;
    pub const sees_ahead = 40;
    pub const closing = -1_000_000;

    pub fn cell(s: Lookout, t: [2]i32, steps: u8) ?i32 {
        const at = tile_mid(t);
        const b = s.beam;
        const d = distance(at, s.ear);
        if (d > b.range or d < s.kick or !in_view(b, at, s.ear)) {
            return closing - @as(i32, @intFromFloat(distance(at, s.ahead)));
        }
        var v: i32 = 0;
        if (sight.clear(s.cover, at, s.ear)) {
            v += sees_ear;
        } else if (sight.clear(s.cover, at, s.ahead)) v += sees_ahead;
        v -= @intFromFloat(@abs(d - b.prefer) / 4);
        if (d < b.near) v -= 60;
        v -= 6 * @as(i32, steps);
        if (std.meta.eql(t, s.goal)) v += 10;
        return v;
    }
};

fn in_view(b: Beam, at: [2]f32, target: [2]f32) bool {
    return @abs(at[0] - target[0]) <= b.view[0] and @abs(at[1] - b.lens - target[1]) <= b.view[1];
}

const tile_px = 16;
const stale_px = 1.5 * tile_px;
const no_cover: grid.Solid = @splat(false);

fn tile_index(t: [2]i32) u16 {
    return @intCast(t[1] * grid.w + t[0]);
}

pub fn tile_xy(k: u16) [2]i32 {
    return .{ k % grid.w, k / grid.w };
}

pub fn tile_mid(t: [2]i32) [2]f32 {
    const half = tile_px / 2;
    return .{ @floatFromInt(t[0] * tile_px + half), @floatFromInt(t[1] * tile_px + half) };
}

fn tile_at(p: [2]f32) [2]i32 {
    return .{ @intFromFloat(@floor(p[0] / tile_px)), @intFromFloat(@floor(p[1] / tile_px)) };
}

test {
    _ = @import("robots/tests.zig");
    _ = @import("robots/special_tests.zig");
    _ = @import("robots/Reel.zig");
    _ = Fatigue;
    _ = @import("robots/collie_tests.zig");
}
