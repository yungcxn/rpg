//! the hot arm's stage: he, the foes and the one core, told as a script of shots and walks

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const iron_fire = @import("iron_fire.zig");
const hot_iron = @import("hot_iron.zig");
const foe_bodies = @import("foe_bodies.zig");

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
    // from, to, frames a quarter: turned by its four sides in the air
    tumbles: List([3]usize, 6) = .{},
    walks: List([2]usize, 6) = .{},
    big: bool = false,
    gone: usize = 999,
    // the frame each blow of its claw or hammer comes down
    blows: List(usize, 4) = .{},
    // it falls: the shell springs open, then it crumbles
    dies: usize = 999,
    // heated through, about to go off: from, to
    glows: ?[2]usize = null,
    // a big one goes down on its back and gets up again: from, to
    lies: ?[2]usize = null,

    pub fn thrown(foe: *Foe, t: usize, far: f64, up: f64, long: usize) void {
        const now = foe.path.at(float(t));
        foe.path.add(.{ .t = float(t), .x = now[0], .up = now[1] });
        const land = t + long;
        foe.path.add(.{ .t = float(land), .x = now[0] + far, .arc = up, .ease = .out });
        foe.hits.add(t);
        if (up > 10) foe.tumbles.add(.{ t, land, if (up > 24) 2 else 3 });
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
        const down = if (foe.lies) |span| t >= span[0] and t < span[1] else false;
        const fell = if (foe.lies) |span| span[0] else 0;
        if (foe.big) return foe_bodies.big(pen, x, .{
            .flash = flash,
            .hurt = hurt != null,
            .blow = foe.blow_at(t, 12, 20),
            .toppled = if (down) t - fell else null,
        });
        if (t >= foe.dies) return falls(pen, x, up, float(t - foe.dies));
        form_fx.shade(pen.c, x, ground + 1, @max(3, 7 - up * 0.12));
        var walks = false;
        for (foe.walks.all()) |span| walks = walks or (t >= span[0] and t < span[1]);
        for (foe.tumbles.all()) |span| if (t >= span[0] + 2 and t < span[1]) {
            return foe_bodies.whirled(pen, x, up, (t - span[0] - 2) / span[2]);
        };
        if (foe.blow_at(t, 10, 11)) |age| if (up == 0) return foe_bodies.jab(pen, x, age);
        const hot = if (foe.glows) |span| t >= span[0] and t < span[1] and t % 4 < 2 else false;
        return kit.crab(pen.c, pen.cast, t, x, .{
            .lift = up,
            .hurt = hurt,
            .flash = flash or hot,
            .walk = if (walks) t / 3 else null,
            .floor_shade = false,
        });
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
    // from the hand to the lips
    muzzle: [2]f64,
    // the blast at the lips, and the core's blow on a foe
    flare: *const fn (Pen, Fx) void,
    strike: *const fn (Pen, Fx) void,
};

pub const Hand = struct { at: [2]f64, deg: f64 };

/// what the arm shows: a core of this heat, or none; frames since its last shot and since the
/// core came home; how far a heavy has it opened, 0 to 1
pub const Arm = struct {
    heat: ?usize,
    shot: usize = 99,
    home: usize = 99,
    load: f64 = 0,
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
    draw: *const fn (Pen, Fx) void,
};

/// one flight of the core: fired, struck, over his head, in the grass behind him, home
const Flight = struct {
    fired: usize,
    heat: usize,
    path: Path = .{},
    struck: usize = 999,
    lands: usize = 999,
    cools: usize = 999,
    home: usize = 999,

    fn heat_at(flight: *const Flight, t: usize, most: usize) usize {
        if (t < flight.struck) return flight.heat;
        const struck = @min(most, flight.heat + 1);
        return if (t >= flight.cools) struck -| 1 else struck;
    }
};

pub const Blow = struct {
    heat: usize,
    far: f64 = 14,
    up: f64 = 5,
    long: usize = 12,
    size: f64 = 10,
};

pub const Shot = struct { foe: usize, far: f64 = 14, up: f64 = 5, long: usize = 12 };

const over = 21;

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
    // a heavy opens the arm from this frame on
    loads: usize = 999,
    // the heavy: the core is spent, the new one is done
    spent: ?usize = null,
    forged: usize = 999,

    pub fn init(cast: cyborg_ideas.Cast, machine: Machine, level: usize, x: f64, hot: usize) Scene {
        var scene: Scene = .{
            .cast = cast,
            .level = level,
            .machine = machine,
            .start_heat = hot,
            .x = x,
        };
        scene.path.add(.{ .t = 0, .x = x });
        scene.stand();
        return scene;
    }

    pub fn foe(scene: *Scene, x: f64, big: bool) usize {
        scene.foes[scene.foes_n].path.add(.{ .t = 0, .x = x });
        scene.foes[scene.foes_n].big = big;
        scene.foes_n += 1;
        return scene.foes_n - 1;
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

    pub fn walks(scene: *Scene, x: f64, n: usize, how: []const u8, aim: f64) void {
        scene.beats.add(.{ .t = scene.now, .move = how, .count = 6, .pace = 3, .aim = aim });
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

    /// aim, the shot, the slide back, up again; the foe is thrown by the heat, the core springs off
    /// it in one arc over him and comes down a step behind where he ends
    pub fn fires(scene: *Scene, shot: Shot) void {
        const heated = scene.heat(scene.now);
        scene.pose("ht_aim", 0, 3, 0);
        scene.pose("ht_aim", 1, 2, 0);
        const t = scene.now;
        const from = scene.lips(t - 1);
        const back = ([4]f64{ 9, 17, 27, 38 })[heated];
        const long = ([4]usize{ 7, 10, 13, 16 })[heated];
        scene.slides(scene.x - back, long, ([4]f64{ 0, 2, 6, 13 })[heated], .out);

        const it = &scene.foes[shot.foe];
        const at = it.path.at(float(t + 2));
        const front = at[0] - @as(f64, if (it.big) 9 else 9);
        const hits = t + @as(usize, @intFromFloat(@max(2, @round((front - from[0]) / 13))));
        if (it.big) {
            it.path.add(.{ .t = float(hits), .x = at[0] });
            it.path.add(.{ .t = float(hits + 5), .x = at[0] + shot.far, .ease = .out });
            it.hits.add(hits);
        } else it.thrown(hits, shot.far, shot.up, shot.long);
        const lands = hits + over;
        const lies = scene.x - 11;
        var flight: Flight = .{ .fired = t, .heat = heated, .struck = hits, .lands = lands };
        flight.path.add(.{ .t = float(t), .x = from[0] - 6, .up = ground - from[1] });
        flight.path.add(.{ .t = float(hits), .x = front, .up = 9 });
        flight.path.add(.{ .t = float(lands), .x = lies, .arc = 40 });
        flight.path.add(.{ .t = float(lands + 5), .x = lies, .arc = 4 });
        scene.flights.add(flight);

        const hotter = @min(scene.level, heated + 1);
        const middle = [2]f64{ front + 3, ground - 9 };
        const strike = scene.machine.strike;
        scene.add(.{ .t = hits, .at = middle, .heat = heated, .under = true, .draw = strike });
        scene.add(.{ .t = hits, .at = middle, .heat = heated, .life = 3, .draw = glint });
        scene.add(.{
            .t = hits,
            .at = .{ lies, ground },
            .heat = hotter,
            .life = over,
            .under = true,
            .draw = marked,
        });
        scene.add(.{
            .t = lands,
            .at = .{ lies, ground },
            .heat = hotter,
            .under = true,
            .draw = thud,
        });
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
            scene.pose("ht_kick", 3, 3, 0);
        } else {
            scene.pose("ht_kick", 0, long / 2, if (heated == 3) -14 else -6);
            scene.pose("ht_kick", 1, long - long / 2, 4);
            scene.pose("ht_kick", 2, 3, 0);
            scene.pose("ht_kick", 3, 2, 0);
        }
    }

    /// a step back onto the core as it lands: it is in the arm, no pose for it
    pub fn picks_up(scene: *Scene) void {
        const flight = &scene.flights.items[scene.flights.n - 1];
        scene.beats.add(.{ .t = scene.now, .move = "ht_back", .count = 6, .pace = 3, .aim = 0 });
        const home = flight.lands + 4;
        const to = flight.path.at(999)[0] + 1;
        const from = @max(scene.now, home -| 9);
        scene.now = from;
        scene.slides(to, home - from, 0, .even);
        scene.now = home;
        flight.home = home;
        scene.add(.{
            .t = home,
            .at = .{ 0, 0 },
            .heat = flight.heat_at(home, scene.level),
            .life = 14,
            .draw = gained,
        });
    }

    /// a foe struck by the core on its way, or by what it sets off
    pub fn blow(scene: *Scene, index: usize, t: usize, how: Blow) void {
        const it = &scene.foes[index];
        const at = it.path.at(float(t));
        const middle = [2]f64{ at[0] - 4, ground - at[1] - 9 };
        const strike = scene.machine.strike;
        scene.add(.{
            .t = t,
            .at = middle,
            .heat = how.heat,
            .size = how.size,
            .under = true,
            .draw = strike,
        });
        scene.add(.{
            .t = t,
            .at = middle,
            .heat = how.heat,
            .life = 3,
            .under = true,
            .draw = glint,
        });
        if (!it.big) return it.thrown(t, how.far, how.up, how.long);
        it.path.add(.{ .t = float(t), .x = at[0] });
        it.path.add(.{ .t = float(t + 6), .x = at[0] + how.far, .ease = .out });
        it.hits.add(t);
    }

    fn arm_at(scene: *const Scene, t: usize) Arm {
        var arm: Arm = .{ .heat = scene.heat(t) };
        if (scene.spent) |spent| if (t >= spent) {
            if (t < scene.forged) return .{
                .heat = null,
                .dead = t > spent + 8,
                .shot = t - spent,
            };
            arm = .{ .heat = 0, .home = t - scene.forged };
        };
        for (scene.flights.all()) |*flight| if (t >= flight.fired) {
            arm.shot = t - flight.fired;
            if (t < flight.home) arm.heat = null else arm.home = t - flight.home;
        };
        if (t >= scene.loads and (scene.spent == null or t < scene.spent.?)) {
            arm.load = @min(1, float(t - scene.loads + 1) / 6);
        }
        return arm;
    }

    fn core(scene: *const Scene, pen: Pen, flight: *const Flight) void {
        const t = pen.t;
        const hot = flight.heat_at(t, scene.level);
        const p = flight.path.at(float(t));
        const at = [2]f64{ @round(p[0]), @round(ground - p[1] - 2) };
        if (t < flight.struck) {
            hot_iron.comb(pen, .{
                at[0] - 3,
                at[1] + 1,
            }, 0, 9 + 7 * float(hot), 2, hot_iron.heats[hot]);
        } else if (t < flight.lands) {
            var way: [8][2]f64 = undefined;
            for (&way, 0..) |*one, k| {
                const was = flight.path.at(float(@max(flight.struck, t -| k)));
                one.* = .{ was[0], ground - was[1] - 2 };
            }
            iron_fire.tail(pen.c, &way, 3 + 0.5 * float(hot), hot);
        }
        const turned: f64 = if (t < flight.struck) 0 else float((t - flight.struck) / 2) * -45;
        const lies = t >= flight.lands;
        scene.lump(pen, at, if (lies) 0 else turned, hot);
        if (lies and hot > 0) hot_iron.smoke(pen.c, .{ at[0], at[1] - 2 }, t, 0.6);
    }

    /// the core anywhere, turned by eighths, with its light on the grass
    pub fn lump(scene: *const Scene, pen: Pen, at: [2]f64, deg: f64, hot: usize) void {
        const near = 1 - @min(1, (ground - at[1]) / 40);
        if (hot > 0) kit.glow(pen.c, at[0], (5 + 4 * float(hot)) * near, hot_iron.light(hot));
        scene.machine.core.put(pen, at, deg, hot_iron.heats[hot], .ink);
        kit.lay(pen.c, pen.layer, if (hot == 3) .red else .ink, ground + 2);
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
            for (scene.foes[0..scene.foes_n]) |*one| try one.draw(pen);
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
            const arm = scene.arm_at(t);
            const at = scene.hand(t);
            if (arm.dead) {
                var apart = pen;
                apart.c = dark;
                scene.machine.arm(apart, at, arm);
                hot_iron.darkened(c, dark);
                if (arm.shot < 44) hot_iron.smoke(c, pen.lip, t, 1.2 - float(arm.shot) / 60);
            } else scene.machine.arm(pen, at, arm);
            for (scene.flights.all()) |*flight| {
                if (t >= flight.fired and t < flight.home) scene.core(pen, flight);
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
pub fn skid(pen: Pen, fx: Fx) void {
    const age = float(fx.age);
    const x0 = fx.at[0] + 2;
    const drawn = x0 + fx.size * (1 - @min(1, age / 8));
    hot_iron.scar(pen.c, drawn, x0 + fx.size, 2, 1.2 - age / 34, .{ .wine, .rust });
    if (fx.size > 12) for (0..2 + fx.heat) |k| {
        if (fx.age < 2 + k * 2) continue;
        const own = float(k) / float(1 + fx.heat);
        const x = x0 + fx.size * (0.75 - 0.75 * own);
        const r = 2 + 0.7 * float(fx.heat);
        kit.puff(pen.c, x, ground - 1, r, fx.age - 2 - k * 2, 14, fx.seed + k);
    };
}

/// the light of a blow, before the foe
fn glint(pen: Pen, fx: Fx) void {
    const size = 7 + 2.5 * float(fx.heat);
    const turn: f64 = if (fx.heat % 2 == 0) 0 else 22;
    iron_fire.star(pen.c, fx.at, fx.age, size, turn, hot_iron.light(fx.heat));
}

/// where the core will come down, seen from the moment it springs off the foe
fn marked(pen: Pen, fx: Fx) void {
    iron_fire.shadow(pen.c, fx.at[0], float(fx.age) / over, 6, fx.heat);
}

/// the core drops into the grass
fn thud(pen: Pen, fx: Fx) void {
    const burnt: Color = if (fx.heat > 1) .red else .wine;
    hot_iron.scar(pen.c, fx.at[0] - 6, fx.at[0] + 6, 3, 1.4 - float(fx.age) / 30, .{ .ink, burnt });
    kit.clods(pen.c, fx.at, fx.age, fx.seed, .{ .n = 4, .up = 2, .out = 1.1, .grass = true });
    if (fx.age < 10) iron_fire.ring(pen.c, fx.at[0], fx.age, 9, hot_iron.dust, fx.seed);
}

/// it is in the arm: the plates take the heat, the light runs out along them once
fn gained(pen: Pen, fx: Fx) void {
    const middle = [2]f64{ pen.lip[0] - 6, pen.lip[1] };
    iron_fire.star(pen.c, middle, fx.age, 9 + 2 * float(fx.heat), 45, hot_iron.light(fx.heat));
    hot_iron.motes(pen, middle, fx.age, fx.seed, .{ .n = 3 + fx.heat, .fan = 80, .speed = 1.8 });
}
