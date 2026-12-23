//! the hot arm's stage: he, the foes and the one core, told as a script of shots and walks

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const hot_iron = @import("hot_iron.zig");
const pinned_foe = @import("pinned_foe.zig");

pub const Pen = hot_iron.Pen;
pub const Color = hot_iron.Color;
const Stamp = hot_iron.Stamp;
const float = hot_iron.float;
const ground = hot_iron.ground;

pub const Ease = enum { even, out, in, both };
pub const Stop = struct { t: f64, x: f64, up: f64 = 0, arc: f64 = 0, ease: Ease = .even };

fn eased(ease: Ease, u: f64) f64 {
    return switch (ease) {
        .even => u,
        .out => 1 - (1 - u) * (1 - u) * (1 - u),
        .in => u * u,
        .both => u * u * (3 - 2 * u),
    };
}

fn List(comptime T: type, comptime most: usize) type {
    return struct {
        items: [most]T = undefined,
        n: usize = 0,

        pub fn add(list: *@This(), item: T) void {
            list.items[list.n] = item;
            list.n += 1;
        }

        pub fn all(list: *const @This()) []const T {
            return list.items[0..list.n];
        }
    };
}

pub const Path = struct {
    stops: List(Stop, 40) = .{},

    pub fn add(path: *Path, stop: Stop) void {
        path.stops.add(stop);
    }

    /// x and height at `t`
    pub fn at(path: *const Path, t: f64) [2]f64 {
        const stops = path.stops.all();
        if (t <= stops[0].t) return .{ stops[0].x, stops[0].up };
        for (stops[0 .. stops.len - 1], stops[1..]) |a, b| {
            if (t > b.t) continue;
            const u = if (b.t > a.t) (t - a.t) / (b.t - a.t) else 1;
            const go = eased(b.ease, u);
            const bow = b.arc * 4 * u * (1 - u);
            return .{ a.x + (b.x - a.x) * go, a.up + (b.up - a.up) * go + bow };
        }
        const last = stops[stops.len - 1];
        return .{ last.x, last.up };
    }
};

const Beat = struct {
    t: usize,
    move: []const u8,
    frame: u8 = 0,
    // frames of the move played on from `frame`, `pace` ticks each
    count: usize = 1,
    pace: usize = 4,
    aim: ?f64 = null,
};

pub const Foe = struct {
    path: Path = .{},
    hits: List(usize, 12) = .{},
    // from, to, whole turns: turning over in the air
    tumbles: List([3]usize, 6) = .{},
    walks: List([2]usize, 6) = .{},
    big: bool = false,
    gone: usize = 999,
    // stuck or bent: held at this angle
    held: ?struct { from: usize, to: usize, deg: f64 } = null,
    // the frame each blow of its claw or hammer comes down
    blows: List(usize, 4) = .{},
    // caught by the legs under the skin of a melt, and the tries to get out of it
    mired: ?[2]usize = null,
    tugs: List(usize, 4) = .{},
    // it falls: the shell springs open, then it crumbles
    dies: usize = 999,
    // it caught fire from another: from, to
    alight: ?[2]usize = null,

    pub fn thrown(foe: *Foe, t: usize, far: f64, up: f64, long: usize) void {
        const now = foe.path.at(float(t));
        foe.path.add(.{ .t = float(t), .x = now[0], .up = now[1] });
        const land = t + long;
        foe.path.add(.{ .t = float(land), .x = now[0] + far, .arc = up, .ease = .out });
        foe.hits.add(t);
        if (up > 10) foe.tumbles.add(.{ t + 1, land, @max(1, long / 18) });
    }

    pub fn goes(foe: *Foe, t: usize, to: usize, x: f64) void {
        const now = foe.path.at(float(t));
        foe.path.add(.{ .t = float(t), .x = now[0], .up = now[1] });
        foe.path.add(.{ .t = float(to), .x = x });
        foe.walks.add(.{ t, to });
    }

    /// a big one comes on in `n` heavy steps
    pub fn stomps(foe: *Foe, t: usize, each: usize, n: usize, x: f64) void {
        const now = foe.path.at(float(t));
        foe.path.add(.{ .t = float(t), .x = now[0], .up = now[1] });
        for (1..n + 1) |k| foe.path.add(.{
            .t = float(t + k * each),
            .x = now[0] + (x - now[0]) * float(k) / float(n),
            .arc = 3,
            .ease = .both,
        });
    }

    /// its own blow comes down on `t`; a crab lunges a step with it
    pub fn strikes(foe: *Foe, t: usize) void {
        foe.blows.add(t);
        if (foe.big) return;
        const now = foe.path.at(float(t - 2));
        foe.path.add(.{ .t = float(t - 2), .x = now[0] });
        foe.path.add(.{ .t = float(t), .x = now[0] - 6, .ease = .out });
    }

    /// the blow it is in: frames until it comes down, then past it; a hit breaks it off
    fn blow_at(foe: *const Foe, t: usize, before: usize, after: usize) ?f64 {
        for (foe.blows.all()) |blow| {
            if (t + before < blow or t >= blow + after) continue;
            for (foe.hits.all()) |hit| {
                if (hit + before >= blow and hit <= t and !foe.big) return null;
            }
            return float(t) - float(blow);
        }
        return null;
    }

    /// how far it stands in the melt: sunk, or strained half out of it and pulled back
    fn sunk(foe: *const Foe, t: usize) f64 {
        const span = foe.mired orelse return 0;
        if (t < span[0] or t >= span[1]) return 0;
        const strain = [_]f64{ 1, 2, 3, 4, 4, 5, 4, 5, 5, 2, -1, 0 };
        for (foe.tugs.all()) |tug| if (t >= tug and t < tug + strain.len) {
            return 3 - strain[t - tug];
        };
        return @min(3, float(t - span[0] + 1));
    }

    /// a crab whose legs end at the skin it stands in, a warm line where they go under
    fn draw_mired(foe: *const Foe, pen: Pen, x: f64, how: kit.Mob) !void {
        var mob = how;
        const deep = foe.sunk(pen.t);
        mob.lift = -deep;
        const strains = for (foe.tugs.all()) |tug| {
            if (pen.t >= tug and pen.t < tug + 9) break true;
        } else false;
        if (strains and mob.hurt == null) mob.walk = pen.t / 2;
        try kit.crab(pen.layer, pen.cast, pen.t, x + float(@intFromBool(strains and
            pen.t % 4 < 2)), mob);
        pinned_foe.surface(pen, if (strains) .orange else .red);
    }

    pub fn draw(foe: *const Foe, pen: Pen) !void {
        const t = pen.t;
        if (t >= foe.gone) return;
        const p = foe.path.at(float(t));
        const x = @round(p[0]);
        const up = @round(p[1]);
        var hurt: ?usize = null;
        var flash = false;
        for (foe.hits.all()) |hit| if (t >= hit) {
            flash = flash or t == hit;
            hurt = if (t < hit + 9) (t - hit) / 3 else null;
        };
        if (foe.big) return pinned_foe.draw(pen, x, .{
            .flash = flash,
            .hurt = hurt != null,
            .blow = foe.blow_at(t, 12, 20),
            .sunk = foe.sunk(t),
        });
        const stuck = if (foe.mired) |span| t >= span[0] and t < span[1] else false;
        if (t >= foe.dies) return falls(pen, x, up, float(t - foe.dies));
        if (!stuck) form_fx.shade(pen.c, x, ground + 1, @max(3, 7 - up * 0.12));
        var walks = false;
        for (foe.walks.all()) |span| walks = walks or (t >= span[0] and t < span[1]);
        var deg: f64 = 0;
        for (foe.tumbles.all()) |span| if (t >= span[0] and t < span[1]) {
            deg = float(span[2] * 360) * float(t - span[0] + 1) / float(span[1] - span[0] + 1);
        };
        if (foe.held) |held| if (t >= held.from and t < held.to) {
            deg = held.deg;
        };
        if (deg != 0 and hurt == null) hurt = 1;
        const how: kit.Mob = .{
            .lift = up,
            .hurt = hurt,
            .flash = flash,
            .walk = if (walks) t / 3 else null,
            .floor_shade = false,
        };
        if (stuck) return foe.draw_mired(pen, x, how);
        if (foe.blow_at(t, 10, 11)) |age| if (up == 0) return pinned_foe.jab(pen, x, age);
        if (deg == 0) return kit.crab(pen.c, pen.cast, t, x, how);
        try kit.crab(pen.layer, pen.cast, t, 88, .{
            .hurt = hurt,
            .flash = flash,
            .floor_shade = false,
        });
        const middle = [2]f64{ x, ground - up - 8 };
        for (0..48) |j| for (0..48) |i| {
            const to = [2]f64{ float(i) - 24, float(j) - 24 };
            const from = hot_iron.local(.{ 88, ground - 8 }, -deg, to[0], to[1]);
            const px: usize = @intFromFloat(@round(from[0]));
            const py: usize = @intFromFloat(@round(from[1]));
            if (py >= pen.layer.h) continue;
            const index = pen.layer.px[py * pen.layer.w + px];
            if (index != 0) pen.c.put_raw(middle[0] + to[0], middle[1] + to[1], index);
        };
        @memset(pen.layer.px, 0);
    }
};

const crumbles = 17;

fn falls(pen: Pen, x: f64, up: f64, age: f64) !void {
    if (age > crumbles + 10) return;
    const rig = try pen.cast.env.rig("crab_death", pen.cast.crab_idle.spec);
    const drawing = hot_iron.stage_of(age, &.{ 4, 7 });
    form_fx.shade(pen.c, x, ground + 1, @max(1, 7 - @max(0, age - crumbles) * 0.6));
    try rig.put(pen.cast.env.arena, pen.layer, drawing, x, ground - up, .{});
    if (age > crumbles) kit.tear(pen.layer, (age - crumbles) / 11, 3);
    for (pen.layer.px, pen.c.px) |index, *to| if (index != 0) {
        to.* = index;
    };
    @memset(pen.layer.px, 0);
}

/// a machine: how its arm looks and what its core is
pub const Machine = struct {
    arm: *const fn (Pen, Hand, Arm) void,
    core: Stamp,
    // from the hand to the lips, and how high over the hand they are
    muzzle: [2]f64,
    // the blast at the lips, and the core's blow on a foe
    flare: *const fn (Pen, Fx) void,
    strike: *const fn (Pen, Fx) void,
    // the core goes behind the foes: it runs through them
    behind: bool = false,
    // so does the star of its blow
    shows_foe: bool = false,
    // a core that stays in a foe sets it alight: its way so far, frames since, heat
    stew: ?*const fn (Pen, *const Path, usize, usize) void = null,
};

pub const Hand = struct { at: [2]f64, deg: f64 };

/// what the arm shows: a core of this heat, or none; `open` 0 shut to 1 the plates apart;
/// `dead`: its heavy is spent, the scene lays the whole drawing down in the dark
pub const Arm = struct {
    heat: ?usize,
    open: f64 = 0,
    since: usize = 99,
    dead: bool = false,
};

pub const Fx = struct {
    t: usize,
    at: [2]f64,
    heat: usize = 0,
    seed: usize = 0,
    aim: f64 = 0,
    size: f64 = 10,
    life: usize = 40,
    under: bool = false,
    age: usize = 0,
    // px a frame of what runs along the ground
    pace: f64 = 6,
    draw: *const fn (Pen, Fx) void,
};

/// one flight of the core: fired, struck, lying or stuck, drawn in again
const Flight = struct {
    fired: usize,
    heat: usize,
    path: Path = .{},
    struck: usize = 999,
    turns: ?[2]f64 = null,
    // it lies or sticks at this angle
    rest: f64 = 0,
    straight: bool = false,
    foe: ?usize = null,
    freed: usize = 999,
    // it drops out of the foe by itself, and the way it then takes
    drops: usize = 999,
    fallen: Path = .{},
    cools: List(usize, 3) = .{},
    pulled: usize = 999,
    home: usize = 999,

    fn heat_at(flight: *const Flight, t: usize, most: usize) usize {
        var heat = flight.heat;
        if (t >= flight.struck) heat = @min(most, heat + 1);
        for (flight.cools.all()) |cool| if (t >= cool) {
            heat -|= 1;
        };
        return heat;
    }
};

pub const Blow = struct {
    heat: usize,
    far: f64 = 14,
    up: f64 = 5,
    long: usize = 12,
    aim: f64 = 0,
    size: f64 = 10,
};

pub const Shot = struct {
    foe: ?usize = null,
    // where the core comes to lie, how far the foe goes, how high
    lies: f64,
    far: f64 = 14,
    up: f64 = 5,
    long: usize = 12,
    rest: f64 = 0,
    // it stays in the foe
    sticks: bool = false,
    // how high it hops off the foe
    hop: f64 = 14,
    stands: f64 = 0,
    // it does not turn over in the air: a bar goes on straight
    straight: bool = false,
};

pub const Scene = struct {
    cast: cyborg_ideas.Cast,
    level: usize,
    machine: Machine,
    beats: List(Beat, 110) = .{},
    path: Path = .{},
    foes: [5]Foe = @splat(.{}),
    foes_n: usize = 0,
    flights: List(Flight, 6) = .{},
    fx: List(Fx, 130) = .{},
    start_heat: usize,
    now: usize = 0,
    x: f64,
    // the heavy: the core is spent, the new one is done
    spent: ?usize = null,
    forged: usize = 999,
    // the heavy has let it go, the arm stands open until it goes dark
    emptied: usize = 999,

    pub fn init(cast: cyborg_ideas.Cast, machine: Machine, level: usize, x: f64, hot: usize) Scene {
        var scene: Scene = .{
            .cast = cast,
            .level = level,
            .machine = machine,
            .start_heat = hot,
            .x = x,
        };
        scene.path.add(.{ .t = 0, .x = x });
        scene.beats.add(.{ .t = 0, .move = "idle", .count = 2, .pace = 12, .aim = 0 });
        return scene;
    }

    pub fn foe(scene: *Scene, x: f64, big: bool) usize {
        scene.foes[scene.foes_n].path.add(.{ .t = 0, .x = x });
        scene.foes[scene.foes_n].big = big;
        scene.foes_n += 1;
        return scene.foes_n - 1;
    }

    pub fn starts(scene: *Scene, x: f64) void {
        scene.x = x;
        scene.path.stops.items[0].x = x;
    }

    pub fn wait(scene: *Scene, n: usize) void {
        scene.now += n;
    }

    pub fn stand(scene: *Scene) void {
        scene.beats.add(.{ .t = scene.now, .move = "idle", .count = 2, .pace = 12, .aim = 0 });
    }

    pub fn pose(scene: *Scene, move: []const u8, frame: u8, n: usize, aim: ?f64) void {
        scene.beats.add(.{ .t = scene.now, .move = move, .frame = frame, .aim = aim });
        scene.now += n;
    }

    /// he travels to x while the pose or poses run
    pub fn slides(scene: *Scene, x: f64, n: usize, arc: f64, ease: Ease) void {
        scene.path.add(.{ .t = float(scene.now), .x = scene.x });
        scene.path.add(.{ .t = float(scene.now + n), .x = x, .arc = arc, .ease = ease });
        scene.x = x;
    }

    pub fn walks(scene: *Scene, x: f64, n: usize, how: []const u8) void {
        scene.beats.add(.{
            .t = scene.now,
            .move = how,
            .count = 6,
            .pace = 3,
            .aim = 0,
        });
        scene.slides(x, n, 0, .even);
        scene.now += n;
    }

    pub fn add(scene: *Scene, fx: Fx) void {
        var one = fx;
        one.seed = fx.seed + scene.fx.n * 7;
        scene.fx.add(one);
    }

    pub fn heat(scene: *const Scene, t: usize) usize {
        var now = scene.start_heat;
        var from: usize = 0;
        for (scene.flights.all()) |*flight| if (t >= flight.fired) {
            now = flight.heat_at(t, scene.level);
            from = flight.fired;
        };
        if (scene.spent) |spent| if (t >= spent and from <= spent) return 0;
        return now;
    }

    pub fn hand(scene: *const Scene, t: usize) Hand {
        var beat = scene.beats.items[0];
        for (scene.beats.all()) |next| if (next.t <= t) {
            beat = next;
        };
        const step = @min((t - beat.t) / beat.pace, 999) % beat.count;
        const p = scene.path.at(float(t));
        const m = scene.cast.rig(beat.move)
            .mark("fist", beat.frame + step, @round(p[0]), ground - @round(p[1]));
        const deg = beat.aim orelse @round(m.angle / 15) * 15;
        return .{ .at = .{ @round(m.x), @round(m.y) }, .deg = deg };
    }

    pub fn lips(scene: *const Scene, t: usize) [2]f64 {
        const at = scene.hand(t);
        return hot_iron.local(at.at, at.deg, scene.machine.muzzle[0], scene.machine.muzzle[1]);
    }

    /// six frames of aim, the shot, the slide back, up again; the foe is thrown by the heat
    pub fn fires(scene: *Scene, shot: Shot) void {
        const heated = scene.heat(scene.now);
        scene.pose("ht_aim", 0, 4, 0);
        scene.pose("ht_aim", 1, 2, 0);
        const t = scene.now;
        const from = scene.lips(t - 1);
        const back = ([4]f64{ 9, 17, 27, 38 })[heated];
        const long = ([4]usize{ 7, 10, 13, 16 })[heated];
        scene.slides(scene.x - back, long, ([4]f64{ 0, 2, 6, 13 })[heated], .out);
        var flight: Flight = .{ .fired = t, .heat = heated, .rest = shot.rest };
        flight.path.add(.{ .t = float(t), .x = from[0] - 6, .up = ground - from[1] });
        var hits = t + 6;
        if (shot.foe) |index| {
            const it = &scene.foes[index];
            const at = it.path.at(float(t + 2));
            const front = at[0] - @as(f64, if (it.big) 6 else 9);
            hits = t + @as(usize, @intFromFloat(@max(2, @round((front - from[0]) / 13))));
            flight.path.add(.{ .t = float(hits), .x = front, .up = 9 });
            flight.struck = hits;
            if (it.big) {
                it.path.add(.{ .t = float(hits), .x = at[0] });
                it.path.add(.{ .t = float(hits + 5), .x = at[0] + shot.far, .ease = .out });
                it.hits.add(hits);
            } else it.thrown(hits, shot.far, shot.up, shot.long);
            scene.add(.{
                .t = hits,
                .at = .{ front + 2, ground - 9 },
                .heat = heated,
                .under = scene.machine.shows_foe,
                .draw = scene.machine.strike,
            });
            if (shot.sticks) {
                flight.foe = index;
                flight.freed = 998;
            }
        }
        const lands = hits + 9;
        if (!shot.straight) flight.turns = .{ float(hits), float(lands) };
        flight.straight = shot.straight;
        flight.path.add(.{
            .t = float(lands),
            .x = shot.lies,
            .up = shot.stands,
            .arc = shot.hop,
            .ease = .out,
        });
        if (!shot.sticks) scene.add(.{
            .t = lands,
            .at = .{ shot.lies, ground },
            .heat = heated,
            .under = true,
            .draw = thud,
        });
        scene.flights.add(flight);
        scene.add(.{ .t = t, .at = from, .heat = heated, .draw = scene.machine.flare });
        scene.add(.{
            .t = t + 1,
            .at = .{ scene.x, ground },
            .size = back,
            .heat = heated,
            .under = true,
            .draw = skid,
        });
        if (heated < 2) {
            scene.pose("ht_kick", 1, long, 0);
            scene.pose("ht_kick", 3, 4, 0);
        } else {
            scene.pose("ht_kick", 0, long / 2, if (heated == 3) -14 else -6);
            scene.pose("ht_kick", 1, long - long / 2, 4);
            scene.pose("ht_kick", 2, 4, 0);
            scene.pose("ht_kick", 3, 3, 0);
        }
    }

    /// the strip opens with the core already in a foe, as hot as that blow made it
    pub fn begins_stuck(scene: *Scene, index: usize, hot: usize) void {
        var flight: Flight = .{
            .fired = 0,
            .heat = hot - 1,
            .struck = 0,
            .foe = index,
            .freed = 998,
        };
        flight.path.add(.{ .t = 0, .x = scene.foes[index].path.at(0)[0], .up = 9 });
        scene.flights.add(flight);
    }

    pub fn last(scene: *Scene) *Flight {
        return &scene.flights.items[scene.flights.n - 1];
    }

    /// a foe struck by the core on its way, or by what it sets off
    pub fn blow(scene: *Scene, index: usize, t: usize, how: Blow) void {
        const it = &scene.foes[index];
        const at = it.path.at(float(t));
        scene.add(.{
            .t = t,
            .at = .{ at[0], ground - at[1] - 9 },
            .heat = how.heat,
            .aim = how.aim,
            .size = how.size,
            .under = scene.machine.shows_foe,
            .draw = scene.machine.strike,
        });
        if (!it.big) return it.thrown(t, how.far, how.up, how.long);
        it.path.add(.{ .t = float(t), .x = at[0] });
        it.path.add(.{ .t = float(t + 6), .x = at[0] + how.far, .ease = .out });
        it.hits.add(t);
    }

    /// it falls out of the foe at `t` and rolls to `x`
    pub fn loses(scene: *Scene, t: usize, x: f64) void {
        const flight = scene.last();
        const from = scene.foes[flight.foe.?].path.at(float(t));
        flight.freed = t;
        flight.drops = t;
        flight.fallen.add(.{ .t = float(t), .x = from[0] - 4, .up = from[1] + 9 });
        const down = t + 9 + @as(usize, @intFromFloat(from[1] / 6));
        const near = from[0] + (x - from[0]) * 0.75;
        flight.fallen.add(.{ .t = float(down), .x = near, .arc = 8 });
        flight.fallen.add(.{ .t = float(down + 6), .x = x, .arc = 4 });
        scene.add(.{
            .t = down,
            .at = .{ near, ground },
            .heat = flight.heat_at(t, scene.level),
            .under = true,
            .draw = thud,
        });
    }

    /// where the core lies at `t`
    fn lying(scene: *Scene, t: usize) [2]f64 {
        const flight = scene.last();
        const way = if (t >= flight.drops) &flight.fallen else &flight.path;
        return way.at(float(t));
    }

    /// it lies too long: a step colder at `t`
    pub fn cools(scene: *Scene, t: usize) void {
        scene.last().cools.add(t);
        const at = scene.lying(t);
        scene.add(.{ .t = t, .at = .{ at[0], ground - at[1] - 2 }, .life = 26, .draw = sigh });
    }

    /// the arm draws it in from `from`; out of a foe it is torn, which hurts it
    pub fn draws(scene: *Scene, from: usize, to: usize) void {
        const flight = scene.last();
        flight.pulled = from;
        flight.home = to;
        const held = if (flight.drops > from) flight.foe else null;
        if (held) |index| {
            flight.freed = from;
            const it = &scene.foes[index];
            it.hits.add(from);
            const at = it.path.at(float(from));
            scene.add(.{
                .t = from,
                .at = .{ at[0] - 6, ground - at[1] - 9 },
                .heat = flight.heat_at(from, scene.level),
                .aim = 180,
                .size = 7,
                .under = scene.machine.shows_foe,
                .draw = scene.machine.strike,
            });
        } else {
            const at = scene.lying(from);
            scene.add(.{
                .t = from,
                .at = .{ at[0], ground },
                .size = if (scene.machine.behind) 16 else at[0] - scene.x - 12,
                .heat = flight.heat_at(from, scene.level),
                .under = true,
                .draw = furrow,
            });
        }
    }

    fn arm_at(scene: *const Scene, t: usize) Arm {
        if (scene.spent) |spent| if (t >= spent) {
            if (t < scene.forged) return .{ .heat = null, .dead = true };
            const again = for (scene.flights.all()) |*flight| {
                if (flight.fired > spent and t >= flight.fired) break true;
            } else false;
            if (!again) return .{ .heat = 0 };
        };
        if (t >= scene.emptied and t < scene.spent orelse 999) return .{
            .heat = null,
            .open = @min(1, float(t - scene.emptied + 1) / 3),
            .since = t - scene.emptied,
        };
        var arm: Arm = .{ .heat = scene.heat(t) };
        for (scene.flights.all()) |*flight| if (t >= flight.fired) {
            arm.since = t - flight.fired;
            if (t < flight.home) arm.heat = null;
            const drawn = t >= flight.pulled -| 6 and t < flight.home;
            arm.open = if (drawn) 0.7 else 0;
        };
        return arm;
    }

    fn core(scene: *const Scene, pen: Pen, flight: *const Flight) void {
        const t = pen.t;
        const stamp = scene.machine.core;
        const hot = flight.heat_at(t, scene.level);
        const ramp = hot_iron.heats[hot];
        const edge: Color = if (hot == 3) .orange else .ink;
        const lag = flight.path.at(float(t));
        var at = [2]f64{ lag[0], ground - lag[1] - 2 };
        var deg: f64 = flight.rest;
        if (t < flight.struck and t < flight.fired + 6) {
            at[1] += 2;
            deg = 0;
            const long = 9 + 7 * float(hot);
            const half: f64 = if (hot > 1) 2 else 1;
            hot_iron.comb(pen, .{ at[0] - 3, at[1] }, 0, long, half, ramp);
        } else if (flight.foe) |index| if (t < flight.freed) {
            const p = scene.foes[index].path.at(float(t));
            const deep: f64 = if (scene.foes[index].big) 6 else 8;
            at = .{ p[0] - deep, ground - p[1] - 9 };
            deg = 0;
            if (scene.machine.stew) |stews| {
                stews(pen, &scene.foes[index].path, t - flight.struck, hot);
            }
        } else if (t >= flight.drops) {
            const p = flight.fallen.at(float(t));
            at = .{ p[0], ground - p[1] - 2 };
            const rolled = @min(1, float(t - flight.drops) / 17);
            deg = -270 * (1 - rolled) * (1 - rolled);
        } else {
            const p = scene.foes[index].path.at(float(flight.freed));
            at = .{ p[0] - 8, ground - p[1] - 9 };
            deg = 0;
        };
        const spins = if (flight.foe == null) flight.turns else null;
        if (spins) |span| if (float(t) > span[0] and float(t) < span[1]) {
            const u = (float(t) - span[0]) / (span[1] - span[0]);
            deg = -360 * (1 - u) + flight.rest * u;
        };
        if (flight.straight and t < flight.fired + 14) {
            const u = @min(1, float(t - flight.fired) / float(flight.struck + 9 - flight.fired));
            deg = flight.rest * u * u * u;
            if (u < 1) hot_iron.comb(pen, at, deg, 12, 1, ramp);
        }
        if (t >= flight.pulled) {
            const u = float(t - flight.pulled + 1) / float(flight.home - flight.pulled + 1);
            const lip = scene.lips(t);
            const mid = [2]f64{ (at[0] + lip[0]) / 2, @max(at[1], lip[1]) - 1 };
            const was = at;
            const go = u * u;
            at = kit.bend(was, mid, lip, go);
            const before = kit.bend(was, mid, lip, @max(0, u - 0.2) * @max(0, u - 0.2));
            const way = std.math.atan2(before[1] - at[1], before[0] - at[0]);
            const lean = std.math.radiansToDegrees(way);
            deg = deg * (1 - @min(1, u * 2)) + lean * @min(1, u * 2);
            hot_iron.comb(pen, at, lean - 180, 12 * u, 1, ramp);
        }
        if (hot > 0) kit.glow(pen.c, at[0], 5 + 4 * float(hot), hot_iron.light(hot));
        stamp.put(pen, .{ @round(at[0]), @round(at[1]) }, @round(deg / 15) * 15, ramp, .ink);
        kit.lay(pen.c, pen.layer, edge, ground + 2);
        const lies = (t > flight.struck +| 9 or t > flight.fired + 14) and
            (flight.foe == null or scene.machine.stew == null or t > flight.drops +| 12);
        if (lies and hot > 0 and t < flight.pulled) {
            hot_iron.smoke(pen.c, .{ at[0], at[1] - 2 }, t, 0.5 + 0.12 * float(hot));
        }
    }

    pub fn play(scene: *const Scene, out: []Canvas) !void {
        const layer = try kit.fresh(scene.cast);
        const dark = try kit.fresh(scene.cast);
        for (out, 0..) |c, t| {
            const pen: Pen = .{
                .c = c,
                .layer = layer,
                .cast = scene.cast,
                .level = scene.level,
                .t = t,
                .lip = scene.lips(t),
            };
            scene.effects(pen, true);
            var flying: ?*const Flight = null;
            for (scene.flights.all()) |*flight| if (t >= flight.fired and t < flight.home) {
                flying = flight;
            };
            const behind = if (flying) |flight| scene.machine.behind and
                (flight.foe == null or t >= flight.freed) else false;
            if (behind) scene.core(pen, flying.?);
            for (scene.foes[0..scene.foes_n]) |*one| {
                try one.draw(pen);
                const span = one.alight orelse continue;
                if (t < span[0] or t >= span[1]) continue;
                if (scene.machine.stew) |stews| stews(pen, &one.path, t - span[0], 0);
            }
            var beat = scene.beats.items[0];
            for (scene.beats.all()) |next| if (next.t <= t) {
                beat = next;
            };
            const p = scene.path.at(float(t));
            const frame = beat.frame + (t - beat.t) / beat.pace % beat.count;
            kit.figure(c, scene.cast, .{
                .move = beat.move,
                .frame = @intCast(frame),
                .x = @round(p[0]),
                .key = 0,
                .age = 0,
            }, .{ .lift = @round(p[1]) });
            if (!behind) if (flying) |flight| scene.core(pen, flight);
            const arm = scene.arm_at(t);
            const at = scene.hand(t);
            if (arm.dead) {
                var apart = pen;
                apart.c = dark;
                scene.machine.arm(apart, at, arm);
                hot_iron.darkened(c, dark);
            } else scene.machine.arm(pen, at, arm);
            if (t >= scene.emptied and t < scene.emptied + 34) {
                hot_iron.smoke(c, scene.lips(t), t, 1.1 - float(t - scene.emptied) / 60);
            }
            if (t >= scene.forged) kit.click(c, scene.lips(t), t - scene.forged, .snow);
            scene.effects(pen, false);
        }
    }

    fn effects(scene: *const Scene, pen: Pen, under: bool) void {
        for (scene.fx.all()) |fx| {
            if (fx.under != under or pen.t < fx.t or pen.t >= fx.t + fx.life) continue;
            var now = fx;
            now.age = pen.t - fx.t;
            fx.draw(pen, now);
        }
    }
};

/// heels through the grass, dust ahead of where he went
fn skid(pen: Pen, fx: Fx) void {
    const age = float(fx.age);
    const x0 = fx.at[0] + 2;
    const drawn = x0 + fx.size * (1 - @min(1, age / 8));
    hot_iron.scar(pen.c, drawn, x0 + fx.size, 2, 1.2 - age / 34, .{ .wine, .rust });
    if (fx.size > 12) hot_iron.roll(pen.c, .{ x0, ground }, fx.age, fx.seed, .{
        .n = 3 + fx.heat,
        .aim = 180,
        .fan = 26,
        .far = 6 + fx.size * 0.4,
        .r = 2.4 + float(fx.heat) * 0.5,
        .life = 18,
    });
}

/// the core drops into the grass
fn thud(pen: Pen, fx: Fx) void {
    const burnt: Color = if (fx.heat > 0) .wine else .rust;
    hot_iron.scar(pen.c, fx.at[0] - 6, fx.at[0] + 6, 3, 1.4 - float(fx.age) / 30, .{ .ink, burnt });
    kit.clods(pen.c, fx.at, fx.age, fx.seed, .{ .n = 3, .up = 1.8, .out = 1, .grass = true });
}

/// the line it draws through the grass on its way home
fn furrow(pen: Pen, fx: Fx) void {
    if (fx.size < 4) return;
    const long = fx.size * @min(1, (float(fx.age) + 1) / 5);
    const tone: Color = if (fx.heat > 1 and fx.age < 10) .orange else .wine;
    hot_iron.scar(pen.c, fx.at[0] - long, fx.at[0], 2, 1.2 - float(fx.age) / 30, .{ .ink, tone });
}

/// a step colder: a short breath of steam
fn sigh(pen: Pen, fx: Fx) void {
    hot_iron.roll(pen.c, fx.at, fx.age, fx.seed, .{
        .n = 3,
        .aim = -90,
        .fan = 30,
        .far = 12,
        .r = 2.6,
        .life = 24,
        .rise = 0.3,
        .colors = hot_iron.steam,
    });
}

/// the hot arm swung round him from `aim` on over `pace` degrees: a band fat at its head, whole for
/// two frames, then eaten from where the swing began
pub fn sweep(pen: Pen, fx: Fx) void {
    if (fx.age > 5) return;
    const ramp = hot_iron.heats[fx.heat];
    const eaten = float(fx.age -| 1) / 5;
    var u = eaten;
    while (u <= 1) : (u += 0.012) {
        const wide = 6 * u * (1 - float(fx.age) / 9);
        var in: f64 = 0;
        while (in <= wide) : (in += 0.5) {
            const p = kit.polar(.{ 0, 0 }, fx.aim + fx.pace * u, fx.size - in);
            const tone = hot_iron.stage(in / @max(1, wide), &.{ 0.35, 0.7 }, &.{
                ramp[2], ramp[1], ramp[0],
            });
            pen.layer.put(fx.at[0] + p[0], fx.at[1] + p[1] * 0.75, tone);
        }
    }
    kit.lay(pen.c, pen.layer, hot_iron.rim(fx.heat), ground + 3);
}

/// a plate torn off a big foe: rust and iron, turning over
pub fn chips(pen: Pen, fx: Fx) void {
    kit.clods(pen.c, fx.at, fx.age, fx.seed, .{
        .n = 5,
        .up = fx.size * 0.3,
        .out = 1.2,
        .lean = if (fx.aim > 90) -1.2 else 1.2,
        .colors = &.{ .orange, .rust, .wine },
        .rest = 24,
    });
}

pub fn embers(pen: Pen, fx: Fx) void {
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 2 + 2 * fx.heat,
        .aim = fx.aim,
        .fan = 40,
        .speed = fx.size * 0.3,
    });
}
