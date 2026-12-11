//! rogue mobs: per kind comptime rows, struct of arrays, deterministic
// the module's own words (State, Kind, Event, Hit, kinds, KindRow, max, Set) are re-exported
// here; every other part is imported where it is used

const std = @import("std");
const Rng = @import("engine").Rng;
const grid = @import("../../world/overworld/grid.zig");
const sight = @import("../../world/overworld/grid.zig").sight;
const vecmath = @import("engine").vecmath;
const Herd = @import("Herd.zig");
const Blasters = @import("Blasters.zig");
const Tripods = @import("tripod.zig").Tripods;
pub const Reel = @import("Reel.zig");
const Fatigue = @import("Fatigue.zig");
const Moves = @import("Specials.zig");
const types = @import("types.zig");
const act_file = @import("act.zig");
const rows = @import("kinds.zig");
const Attack = rows.Attack;
const Beam = rows.Beam;
const bend = @import("collie_drive.zig");
const Clouds = @import("../../world/Clouds.zig");

pub const max = types.max;
/// a set of mobs by index
pub const Set = std.StaticBitSet(max);
pub const State = types.State;
pub const Kind = types.Kind;
pub const Event = types.Event;
pub const Hit = types.Hit;
pub const KindRow = rows.KindRow;
pub const no_bump = 255;
pub const kinds = rows.kinds;
const Band = @import("engine").Band;
// the band around the view mobs run in: the view plus 14 tiles all round
pub const band_padding_px: f32 = 14 * @import("engine").frame.tile_px;
const grazer = rows.grazer;

pub const call_ticks = Herd.call_ticks;
// a misfired attack's extra stand on top of its recover
pub const stall_ticks = 24;
pub const scatter_ticks = Herd.scatter_ticks;

pub const alert_ticks = 22;
pub const stagger_ticks = 14;
const stagger_push = 1.8;
pub const open_ticks = 60;
const parry_push = 1.2;
pub const push_fade = Moves.push_fade;

/// the push (px a tick, fading) that carries a staggered mob `px` before it stands again
pub fn push_for(px: f32) f32 {
    return px * (1 - push_fade) / comptime (1 - std.math.pow(f32, push_fade, stagger_ticks));
}
const bounce = 0.5;
pub const angle_steps = 628;
pub const angle_steps_per_radian = 100.0;
// a lock in chaff jumps to a new point round its target every `lock_jump_ticks`, up to
// `scatter_px` from it per step of chaff density
const lock_jump_ticks = 8;
const scatter_px = 2.0;

pub const Mobs = struct {
    n: usize = 0,
    kind: [max]Kind = @splat(.grazer),
    home: [max]@Vector(2, f32) = @splat(.{ 0, 0 }),
    pos: [max]@Vector(2, f32) = @splat(.{ 0, 0 }),
    state: [max]State = @splat(.patrol),
    timer: [max]u16 = @splat(0),
    hp: [max]u8 = @splat(grazer.hp),
    poise: [max]u8 = @splat(grazer.poise),
    poise_rest: [max]u8 = @splat(0),
    pick: [max]u8 = @splat(0),
    aim: [max]@Vector(2, f32) = @splat(.{ 0, 0 }),
    face: [max]@Vector(2, f32) = @splat(.{ 0, 1 }),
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
    drift: @Vector(2, f32) = .{ 0, 0 },
    was: ?@Vector(2, f32) = null,
    // the clouds each body stands in and the target's (Game/world/Clouds.zig sets them each tick)
    air: [max]Clouds.Air = @splat(.{}),
    target_air: Clouds.Air = .{},

    pub fn init(homes: []const [2]f32, kind_list: []const Kind) Mobs {
        var r: Mobs = .{ .n = @min(homes.len, max) };
        for (homes[0..r.n], kind_list[0..r.n], 0..) |h, k, i| {
            r.home[i] = h;
            r.pos[i] = h;
            r.kind[i] = k;
            r.hp[i] = kinds.get(k).hp;
            r.poise[i] = kinds.get(k).poise;
        }
        for (0..r.n) |i| {
            if (kinds.get(r.kind[i]).herd != .member) continue;
            var near: f32 = Herd.join_px;
            var lead: ?usize = null;
            for (0..r.n) |l| {
                const d = vecmath.distance(r.home[l], r.home[i]);
                if (kinds.get(r.kind[l]).herd != .leader or d >= near) continue;
                near = d;
                lead = l;
            }
            if (lead) |l| r.herd.join(i, l);
        }
        for (0..r.n) |i| r.join_tables(i);
        return r;
    }

    /// mob i takes its row in its kind's side tables (a blast face, a beam); a kind changed
    /// in place (ctl kind) takes it then
    pub fn join_tables(r: *Mobs, i: usize) void {
        const kind = kinds.get(r.kind[i]);
        if (kind.blast != null and !r.blasters.has(i)) r.blasters.add(i);
        if (kind.beam != null and !r.tripods.has(i)) r.tripods.add(i);
    }

    // how near the target must come to be seen: half as near when smoke hangs round either
    pub fn spot_px(r: *const Mobs, i: usize) f32 {
        const spot = r.row(i).senses.spot;
        return if (r.air[i].smoked or r.target_air.smoked) spot / 2 else spot;
    }

    // a nose downwind of the target smells where it is
    pub fn tracked(r: *const Mobs, i: usize) bool {
        return r.row(i).senses.nose and r.air[i].tracked;
    }

    pub fn chaffed(r: *const Mobs, i: usize) bool {
        const chaff = @max(r.air[i].chaff, r.target_air.chaff);
        return r.row(i).beam != null and chaff >= Clouds.chaffed_at;
    }

    // the point a lock follows: the target, or in chaff a point scattered round it
    pub fn lock_on(r: *const Mobs, i: usize, target: @Vector(2, f32), tick: u32) @Vector(2, f32) {
        if (!r.chaffed(i)) return target;
        const chaff: f32 = @floatFromInt(@max(r.air[i].chaff, r.target_air.chaff));
        const v = Rng.mix(tick / lock_jump_ticks, @intCast(i));
        const angle = @as(f32, @floatFromInt(v % angle_steps)) / angle_steps_per_radian;
        const reach = chaff * scatter_px;
        return .{ target[0] + @cos(angle) * reach, target[1] + @sin(angle) * reach };
    }

    pub fn smelled(r: *Mobs, i: usize, target: @Vector(2, f32)) Event {
        const e = r.spots(i, target);
        return if (r.row(i).herd == .leader) e else .scent;
    }

    pub fn spots(r: *Mobs, i: usize, target: @Vector(2, f32)) Event {
        const m = r.middle(i);
        r.face[i] = vecmath.unit(target - m);
        if (r.row(i).herd == .leader and r.herd.whistle(r, i, target)) return .alert;
        r.state[i] = .alert;
        r.timer[i] = alert_ticks;
        return .alert;
    }

    pub fn wind_up(r: *Mobs, comptime c: KindRow, i: usize, k: u8, to: @Vector(2, f32)) Event {
        if (c.herd == .member) r.herd.set_call(i, 0);
        r.pick[i] = k;
        r.state[i] = .windup;
        r.timer[i] = c.attacks[k].windup;
        r.aim[i] = vecmath.unit(to);
        r.face[i] = r.aim[i];
        return .windup;
    }

    pub fn row(r: *const Mobs, i: usize) *const KindRow {
        return kinds.getPtrConst(r.kind[i]);
    }

    pub fn strike(r: *const Mobs, i: usize) *const Attack {
        return r.row(i).attack(r.pick[i]);
    }

    pub fn body_of(r: *const Mobs, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).body;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    pub fn base_of(r: *const Mobs, i: usize) [4]f32 {
        const p = r.pos[i];
        const b = r.row(i).base;
        return .{ p[0] + b[0], p[1] + b[1], b[2], b[3] };
    }

    pub fn strike_box(r: *const Mobs, i: usize) [4]f32 {
        const b = r.body_of(i);
        const d = vecmath.scale(r.aim[i], r.strike(i).claw);
        const x = b[0] + @min(0, d[0]);
        const y = b[1] + @min(0, d[1]);
        return .{ x, y, b[2] + @abs(d[0]), b[3] + @abs(d[1]) };
    }

    pub fn middle(r: *const Mobs, i: usize) @Vector(2, f32) {
        const b = r.body_of(i);
        return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
    }

    /// where its hits spark and its dust lands
    pub fn foot_y(r: *const Mobs, i: usize) f32 {
        return r.middle(i)[1] + r.row(i).feet_dy;
    }

    pub fn alive(r: *const Mobs, i: usize) bool {
        return r.state[i] != .down;
    }

    pub fn lunging(r: *const Mobs, i: usize) bool {
        return r.state[i] == .lunge or r.state[i] == .again;
    }

    pub fn open(r: *const Mobs, i: usize) bool {
        return r.state[i] == .open or r.state[i] == .flipped or r.state[i] == .blind;
    }

    pub fn in_blast(r: *const Mobs, i: usize, at: @Vector(2, f32)) bool {
        const b = r.row(i).blast orelse return false;
        const mid = r.middle(i);
        const d = at - mid;
        const len = vecmath.len(d);
        if (len > b.depth) return false;
        if (len < vecmath.min_len) return true;
        const along = @reduce(.Add, d * r.blasters.cone(i)) / len;
        return along >= @cos(std.math.degreesToRadians(b.cone / 2));
    }

    pub fn in_ring(r: *const Mobs, i: usize, at: @Vector(2, f32)) bool {
        const b = r.row(i).blast orelse return false;
        return vecmath.distance(r.middle(i), at) <= b.ring;
    }

    pub fn feet(r: *const Mobs, i: usize) @Vector(2, f32) {
        const b = r.base_of(i);
        return .{ b[0] + b[2] / 2, b[1] + b[3] / 2 };
    }

    pub fn track(r: *Mobs, target: @Vector(2, f32)) void {
        const was = r.was orelse target;
        r.drift = target - was;
        r.was = target;
    }

    pub fn sees(r: *const Mobs, i: usize, target: @Vector(2, f32)) bool {
        const b = r.row(i).beam orelse return false;
        const f = r.feet(i);
        if (!r.alive(i) or vecmath.distance(f, target) > b.range) return false;
        if (!in_view(b, f, target)) return false;
        return sight.clear(r.cover, f, target);
    }

    pub fn beam_held(r: *const Mobs, i: usize) bool {
        for (0..r.n) |j| {
            if (j == i or r.row(j).beam == null) continue;
            const counting = r.state[j] == .count and r.tripods.of(j).count > 0;
            if (r.state[j] == .burst or counting) return true;
        }
        return false;
    }

    pub fn lookout(r: *const Mobs, i: usize, target: @Vector(2, f32)) Lookout {
        const c = r.row(i);
        const b = c.beam.?;
        const lead = vecmath.scale(r.drift, b.lead);
        const len = vecmath.len(lead);
        const ahead = if (len > b.lead_most) vecmath.scale(lead, b.lead_most / len) else lead;
        return .{
            .cover = r.cover,
            .beam = b,
            .kick = c.attacks[0].reach,
            .ear = target,
            .ahead = target + ahead,
            .goal = tile_xy(r.tripods.of(i).goal),
        };
    }

    pub fn plan(
        r: *const Mobs,
        i: usize,
        target: @Vector(2, f32),
        walk: *const grid.Solid,
        out: ?*sight.Scores,
    ) sight.Pick {
        return sight.seek(walk, tile_at(r.feet(i)), r.lookout(i, target), out).?;
    }

    pub fn beam_line(r: *const Mobs, i: usize) [2]@Vector(2, f32) {
        const b = r.row(i).beam.?;
        const f = r.feet(i);
        if (r.tripods.of(i).spent) return .{ f, r.tripods.of(i).beam };
        const dir = vecmath.unit(r.tripods.of(i).beam - f);
        const far = @Vector(2, f32){ f[0] + dir[0] * b.length, f[1] + dir[1] * b.length };
        const t = sight.cast(r.cover, f, far) orelse 1;
        return .{ f, .{ f[0] + (far[0] - f[0]) * t, f[1] + (far[1] - f[1]) * t } };
    }

    pub fn update(
        r: *Mobs,
        i: usize,
        target: @Vector(2, f32),
        tick: u32,
        solid: *const grid.Solid,
    ) ?Event {
        if (r.asleep(i)) {
            r.rest(i);
            return null;
        }
        switch (r.kind[i]) {
            inline else => |k| return act_file.act(r, kinds.get(k), i, target, tick, solid),
        }
    }

    pub fn asleep(r: *const Mobs, i: usize) bool {
        const half = r.row(i).size / 2;
        const home = @Vector(2, f32){ r.home[i][0] + half, r.home[i][1] + half };
        return !r.band.holds(r.middle(i)) and !r.band.holds(home);
    }

    pub fn rest(r: *Mobs, i: usize) void {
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

    pub fn drop_count(r: *Mobs, i: usize) void {
        if (!r.tripods.has(i)) return;
        r.tripods.at(i).count = 0;
        r.tripods.at(i).lost = 0;
    }

    pub fn landed(r: *Mobs, i: usize) void {
        const a = r.strike(i);
        if (r.state[i] == .lunge and a.gap > 0) {
            r.state[i] = .gap;
            r.timer[i] = a.gap;
            return;
        }
        r.state[i] = .recover;
        r.timer[i] = a.recover;
        r.aim[i] = vecmath.scale(r.aim[i], -a.speed * bounce);
    }

    /// held on a blade (Dreck's stuck twist, Shears' snap): a struck one stands where it is,
    /// still reeling, for `ticks` more at least
    pub fn pin(r: *Mobs, i: usize, ticks: u16) void {
        switch (r.state[i]) {
            .stagger, .open, .flipped => {},
            else => return,
        }
        r.aim[i] = .{ 0, 0 };
        r.timer[i] = @max(r.timer[i], ticks);
    }

    /// its attack jams as it starts (Dreck's gunk): no blow, it stands through a long recover
    pub fn stall(r: *Mobs, i: usize) void {
        r.state[i] = .recover;
        r.timer[i] = r.strike(i).recover + stall_ticks;
        r.aim[i] = .{ 0, 0 };
    }

    // knocked off balance away from `from` (Ring True's clang): only a kind with the plain
    // chase and lunge, only out of a free or attacking stance; it chases again after
    pub fn stagger(r: *Mobs, i: usize, from: @Vector(2, f32)) bool {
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
        r.aim[i] = vecmath.scale(vecmath.unit(mid - from), stagger_push);
        return true;
    }
    ///  thrown along `v` (px a tick, fading as a stagger push) by a move's knock
    /// (Game/weapons/Knocks.zig): a free one with the plain chase staggers for it, a staggered,
    /// opened or flipped one keeps
    /// its state; a guard, a roll or a kind's own stance holds its ground
    pub fn hurl(r: *Mobs, i: usize, v: @Vector(2, f32)) bool {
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

    pub fn parried(r: *Mobs, i: usize, from: @Vector(2, f32)) void {
        const mid = r.middle(i);
        r.state[i] = .open;
        r.drop_count(i);
        r.timer[i] = open_ticks;
        r.aim[i] = vecmath.scale(vecmath.unit(mid - from), parry_push);
    }

    pub fn hit(r: *Mobs, i: usize, from: @Vector(2, f32), damage: u8, poise: u8) Hit {
        return r.hit_by(i, from, damage, poise, .none);
    }

    /// a struck mob already moving (staggered, opened, flipped) dragged `px` toward `to`
    /// over the ticks it still moves (Fallow's hook); one standing its ground is not
    pub fn pull(r: *Mobs, i: usize, to: @Vector(2, f32), px: f32) void {
        switch (r.state[i]) {
            .stagger, .open, .flipped => {},
            else => return,
        }
        const left: f32 = @floatFromInt(r.timer[i]);
        if (left == 0) return;
        const carried = (1 - std.math.pow(f32, push_fade, left)) / (1 - push_fade);
        const mid = r.middle(i);
        r.aim[i] = vecmath.scale(vecmath.unit(to - mid), px / carried);
    }

    /// a hooked mob (Well Chain's reel) drawn `px` this tick toward `to`, held staggered
    /// for `ticks` more once the reel lets go; one already reeling off balance or knocked
    /// blind stays as it is (a grazer dragged off its lawn goes blind once)
    /// the live mob nearest `from` within `reach` px that `skip(context, j)` lets through; a tie
    /// goes to the later one
    pub fn nearest(
        r: *const Mobs,
        from: @Vector(2, f32),
        reach: f32,
        context: anytype,
        comptime skip: fn (@TypeOf(context), usize) bool,
    ) ?usize {
        var best: ?usize = null;
        var best_d = reach;
        for (0..r.n) |j| {
            if (skip(context, j) or !r.alive(j)) continue;
            const m = r.middle(j);
            const d = std.math.hypot(m[0] - from[0], m[1] - from[1]);
            if (d > best_d) continue;
            best_d = d;
            best = j;
        }
        return best;
    }

    pub const Part = enum { body, base };

    /// the live mobs whose `part` the box meets and `struck` does not hold yet, each joining
    /// struck as it comes; checked one by one, so a blow on one counts before the next
    pub fn meet(r: *const Mobs, box: [4]f32, part: Part, struck: *Set) Meet {
        return .{ .r = r, .box = box, .part = part, .struck = struck };
    }

    pub const Meet = struct {
        r: *const Mobs,
        box: [4]f32,
        part: Part,
        struck: *Set,
        i: usize = 0,

        pub fn next(m: *Meet) ?usize {
            while (m.i < m.r.n) {
                const i = m.i;
                m.i += 1;
                if (m.struck.isSet(i) or !m.r.alive(i)) continue;
                const b = if (m.part == .body) m.r.body_of(i) else m.r.base_of(i);
                if (!vecmath.overlaps(m.box, b)) continue;
                m.struck.set(i);
                return i;
            }
            return null;
        }
    };

    /// reeled toward `to` in steps of at most `step` px (under half a tile, so no wall is
    /// passed through), up to `steps` of them, until it is there
    pub fn reel_to(
        r: *Mobs,
        i: usize,
        to: @Vector(2, f32),
        step: f32,
        steps: usize,
        ticks: u8,
        solid: *const grid.Solid,
    ) void {
        for (0..steps) |_| {
            const far = vecmath.distance(to, r.middle(i));
            if (far < 0.5) return;
            r.reel(i, to, @min(far, step), ticks, solid);
        }
    }

    pub fn reel(
        r: *Mobs,
        i: usize,
        to: @Vector(2, f32),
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
        r.move(i, vecmath.scale(vecmath.unit(to - mid), px), solid);
    }

    /// hp a status drains (poison): no blow, no poise or stagger; true when it falls
    pub fn drain(r: *Mobs, i: usize, hp: u8) bool {
        if (!r.alive(i) or hp == 0) return false;
        r.hp[i] -|= hp;
        if (r.hp[i] > 0) return false;
        r.fall(i);
        return true;
    }

    pub fn fall(r: *Mobs, i: usize) void {
        const c = r.row(i);
        r.state[i] = .down;
        r.drop_count(i);
        if (c.death > 0) r.timer[i] = c.death;
        if (c.herd == .leader) r.herd.scatter_from(r, i);
    }

    pub fn hit_by(
        r: *Mobs,
        i: usize,
        from: @Vector(2, f32),
        damage: u8,
        poise: u8,
        b: Fatigue.Blow,
    ) Hit {
        if (!r.alive(i)) return .none;
        const c = r.row(i);
        const mid = r.middle(i);
        const away = vecmath.unit(mid - from);
        const behind = @reduce(.Add, away * r.face[i]) > 0;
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
        r.aim[i] = vecmath.scale(away, stagger_push);
        r.drop_count(i);
        return if (broke) .broke else .chip;
    }

    pub fn move(r: *Mobs, i: usize, v: @Vector(2, f32), solid: *const grid.Solid) void {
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
    ear: @Vector(2, f32),
    ahead: @Vector(2, f32),
    goal: [2]i32,

    pub const sees_ear = 100;
    pub const sees_ahead = 40;
    pub const closing = -1_000_000;

    pub fn cell(s: Lookout, t: [2]i32, steps: u8) ?i32 {
        const at = tile_mid(t);
        const b = s.beam;
        const d = vecmath.distance(at, s.ear);
        if (d > b.range or d < s.kick or !in_view(b, at, s.ear)) {
            return closing - @as(i32, @intFromFloat(vecmath.distance(at, s.ahead)));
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

fn in_view(b: Beam, at: @Vector(2, f32), target: @Vector(2, f32)) bool {
    return @abs(at[0] - target[0]) <= b.view[0] and @abs(at[1] - b.lens - target[1]) <= b.view[1];
}

pub const tile_px = 16;
const no_cover: grid.Solid = @splat(false);

pub fn tile_index(t: [2]i32) u16 {
    return @intCast(t[1] * grid.w + t[0]);
}

pub fn tile_xy(k: u16) [2]i32 {
    return .{ k % grid.w, k / grid.w };
}

pub fn tile_mid(t: [2]i32) @Vector(2, f32) {
    const half = tile_px / 2;
    return .{ @floatFromInt(t[0] * tile_px + half), @floatFromInt(t[1] * tile_px + half) };
}

fn tile_at(p: @Vector(2, f32)) [2]i32 {
    return .{ @intFromFloat(@floor(p[0] / tile_px)), @intFromFloat(@floor(p[1] / tile_px)) };
}

test {
    _ = @import("test_kinds.zig");
    _ = @import("test_special_rules.zig");
    _ = @import("Reel.zig");
    _ = Fatigue;
    _ = @import("test_collie.zig");
}
