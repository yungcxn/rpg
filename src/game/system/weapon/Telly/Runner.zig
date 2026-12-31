//! one who came out of the old screen: head first out of the glass, through them, home as noise

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const form_pack = @import("form_pack");
const Mobs = @import("../../../entity/Mobs.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Knocks = @import("../Knocks.zig");
const Lifts = @import("../Lifts.zig");
const foe = @import("../foe.zig");
const Staff = @import("../Staff.zig");
const TellyDin = @import("Din.zig");
const fight_hit = @import("../../fight/hit.zig");
const world_grid = @import("../../../world/grid.zig");
const zombie_runner = @import("../../../art/form/zombie/runner.zig");
const static = @import("../../../art/form/zombie/static.zig");

who: static.Who = .pale,
phase: Phase = .gone,
/// ticks of the phase so far
ticks: u16 = 0,
/// ticks till it comes
waits: u8 = 0,
dir: SheetStrip.Dir = .right,
/// she looks and runs back the way she came
returns: bool = false,
/// she turns at the end of her way and runs back through all of them
turns: bool = false,
/// the ground under the glass it came out of, world px
from: [2]f32 = .{ 0, 0 },
/// px the middle of the glass was over it
low: f32 = 0,
/// px of ground from there, ahead and aside
gone: f32 = 0,
aside: f32 = 0,
lane: f32 = 0,
/// px it has run: its feet stand by it
ran: f32 = 0,
harm: u16 = 0,
met: Mobs.Set = .empty,
/// the one too big to throw it hangs on
on: u8 = 0,

const Runner = @This();

pub const Phase = enum { gone, waits, out, runs, hangs, through, falls, turns, in, home };

const frame_ticks = zombie_runner.frame_ticks;
/// px a tick
const speeds = std.EnumArray(static.Who, f32).init(.{ .pale = 2.5, .hair = 2.9, .black = 2.9 });
/// px of ground from the glass where its legs go
const fars = std.EnumArray(static.Who, f32).init(.{ .pale = 48, .hair = 72, .black = 40 });
/// px of its run a picture of its strip stands for
const strides = std.EnumArray(static.Who, f32).init(.{ .pale = 2.5, .hair = 3, .black = 3 });
const fronts = std.EnumArray(static.Who, f32).init(.{ .pale = 5, .hair = 7, .black = 19 });
const wides = std.EnumArray(static.Who, i32).init(.{ .pale = 9, .hair = 11, .black = 11 });

const out_ticks = 14;
const falls_ticks = 18;
const turns_ticks = 10;
const in_ticks = 12;
const in_from = 24;
pub const home_ticks = static.homeward_frames * frame_ticks;
/// it takes hold, then beats on it three times, then goes through it as lines
const grabs_ticks = 8;
const hangs_ticks = 34;
const through_ticks = 12;
/// what is as far down the ground looks nearer
const slant = 0.6;
/// a pale one starts behind the glass, the black one before it
const starts = std.EnumArray(static.Who, f32).init(.{ .pale = -10, .hair = -10, .black = 12 });

pub fn begin(self: *Runner) void {
    self.phase = if (self.waits > 0) .waits else .out;
    self.ticks = 0;
    self.gone = starts.get(self.who);
    self.met = .empty;
}

pub fn live(self: *const Runner) bool {
    return self.phase != .gone;
}
/// it is to be seen as itself
pub fn seen(self: *const Runner) bool {
    return switch (self.phase) {
        .gone, .waits, .home => false,
        .out, .runs, .hangs, .through, .falls, .turns, .in => true,
    };
}

/// the ground it is over, world px
pub fn at(self: *const Runner) [2]f32 {
    const way = self.dir.way();
    const along: f32 = if (way[1] != 0) slant else 1;
    const across: f32 = if (way[1] != 0) 1 else slant;
    const x: f32 = @floatFromInt(way[0]);
    const y: f32 = @floatFromInt(way[1]);
    return .{
        self.from[0] + x * self.gone * along - y * self.aside * across,
        self.from[1] + y * self.gone * along + x * self.aside * across,
    };
}

pub fn facing(self: *const Runner) form_pack.Facing {
    return switch (self.dir) {
        .right, .left => .right,
        .down => if (self.returns) .up else .down,
        .up => if (self.returns) .down else .up,
    };
}
pub fn flips(self: *const Runner) bool {
    return (self.dir == .left) != (self.returns and (self.dir == .left or self.dir == .right));
}

pub const Picture = struct {
    move: zombie_runner.Strips.Move,
    tick: u32,
    /// 0 to 1: how far it comes apart, how far up at the glass it still is
    tear: f64 = 0,
    air: f64 = 0,
};

pub fn picture(self: *const Runner) Picture {
    const frame = self.ticks / frame_ticks;
    const nth: f64 = @floatFromInt(frame + 1);
    const running: Picture = .{ .move = .run, .tick = self.run_tick() };
    switch (self.phase) {
        .out => {
            const share = @min(1, nth / (out_ticks / frame_ticks) * 1.05);
            const air = if (self.who == .black) 0 else 1 - share * share * share;
            return .{ .move = .out, .tick = self.ticks, .air = air };
        },
        .falls => {
            const share = nth / (falls_ticks / frame_ticks);
            const tear = @max(0, share - 0.35) * 1.25;
            if (self.who == .black) return .{ .move = .run, .tick = running.tick, .tear = tear };
            return .{ .move = .fall1, .tick = self.ticks, .tear = tear };
        },
        .turns => {
            const tears = [_]f64{ 0.15, 0.3, 0.45, 0.4, 0.2 };
            return .{
                .move = .turn,
                .tick = self.ticks,
                .tear = tears[@min(frame, tears.len - 1)],
            };
        },
        .in => {
            const share = nth / (in_ticks / frame_ticks);
            return .{ .move = .in, .tick = self.ticks, .air = share * share * (3 - 2 * share) };
        },
        .hangs => {
            if (self.who == .black) return running;
            if (self.ticks < grabs_ticks) return .{ .move = .grab, .tick = self.ticks };
            return .{ .move = .hang, .tick = self.ticks - grabs_ticks };
        },
        .through => {
            const share = nth / (through_ticks / frame_ticks + 1);
            return .{
                .move = .run,
                .tick = running.tick,
                .tear = 0.62 * @sqrt(4 * share * (1 - share)),
            };
        },
        .gone, .waits, .runs, .home => return running,
    }
}

fn run_tick(self: *const Runner) u32 {
    const round: f32 = @floatFromInt(zombie_runner.ticks(self.who, .run, .right));
    // out of the glass it comes down on the 14th of its places
    const ticks = (self.ran / strides.get(self.who) + 14) * frame_ticks;
    const tick: u32 = @intFromFloat(ticks - @floor(ticks / round) * round);
    return @min(tick, @as(u32, @intFromFloat(round)) - 1);
}

/// px it goes in five frames: fast, it leaves its lines in the air
pub fn pace(self: *const Runner) f64 {
    return switch (self.phase) {
        .runs, .out => 10 * speeds.get(self.who),
        .gone, .waits, .hangs, .through, .falls, .turns, .in, .home => 0,
    };
}

/// it is out, on the ground, comes apart, is only noise, is in the glass again
pub const News = enum { none, comes, lands, falls, fades, home };

pub fn step(self: *Runner, context: Context, lifts: *Lifts) News {
    if (!self.live()) return .none;
    self.ticks += 1;
    const speed = speeds.get(self.who);
    switch (self.phase) {
        .gone => {},
        .waits => if (self.ticks >= self.waits) {
            self.turn_to(.out);
            return .comes;
        },
        .out => {
            self.goes(speed);
            self.strikes(context, lifts);
            if (self.ticks < out_ticks) return .none;
            self.turn_to(.runs);
            return .lands;
        },
        .runs => {
            self.goes(speed);
            self.aside += std.math.clamp(self.lane - self.aside, -0.5, 0.5);
            self.breaks_things(context.scene);
            const blocked = self.hits_wall(context.scene);
            if (self.meets_big(context.scene)) |i| {
                self.on = i;
                self.met.set(i);
                self.turn_to(.hangs);
                return .none;
            }
            self.strikes(context, lifts);
            const there = if (self.returns) self.gone <= in_from else self.gone >= fars.get(
                self.who,
            );
            if (!there and (self.returns or !blocked)) return .none;
            const turns: Phase = if (self.turns and !blocked) .turns else .falls;
            self.turn_to(if (self.returns) .in else turns);
            if (self.phase == .falls) return .falls;
        },
        .hangs => self.beats(context),
        .through => {
            const scene = context.scene;
            const way = self.dir.way();
            const deep = scene.mobs.row(self.on).base[if (way[1] != 0) 3 else 2];
            self.goes((@as(f32, @floatFromInt(deep)) + 24) / through_ticks);
            if (self.ticks >= through_ticks) self.turn_to(.runs);
        },
        .falls => {
            const share = @as(f32, @floatFromInt(self.ticks)) / falls_ticks;
            self.goes(speed * (1 - 0.75 * share));
            self.strikes(context, lifts);
            if (self.ticks < falls_ticks) return .none;
            self.turn_to(.home);
            return .fades;
        },
        .turns => {
            const share = @as(f32, @floatFromInt(self.ticks)) / turns_ticks;
            const slides: f32 = 1.7 * (1 - share);
            if (!self.returns) self.gone += slides;
            self.ran += slides;
            // from the third of its pictures on she looks back
            if (self.ticks < turns_ticks) return .none;
            self.returns = true;
            self.met = .empty;
            self.turn_to(.runs);
        },
        .in => {
            self.goes(speed * 1.1);
            if (self.ticks < in_ticks) return .none;
            self.phase = .gone;
            return .home;
        },
        .home => {
            if (self.ticks < home_ticks) return .none;
            self.phase = .gone;
            return .home;
        },
    }
    return .none;
}

fn turn_to(self: *Runner, phase: Phase) void {
    self.phase = phase;
    self.ticks = 0;
}

fn goes(self: *Runner, px: f32) void {
    self.gone += if (self.returns) -px else px;
    self.ran += px;
}

fn hits_wall(self: *const Runner, scene: Scene) bool {
    const spot = fixed.from_floats(self.at());
    return world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(spot, @splat(6))) != null;
}

/// px from it, ahead and aside
fn seen_from(self: *const Runner, scene: Scene, i: usize) [2]f32 {
    const feet = fixed.to_float(scene.mobs.feet(i));
    const own = self.at();
    const way = self.dir.way();
    const x: f32 = @floatFromInt(way[0]);
    const y: f32 = @floatFromInt(way[1]);
    const off = [2]f32{ feet[0] - own[0], feet[1] - own[1] };
    const back: f32 = if (self.returns) -1 else 1;
    return .{ (off[0] * x + off[1] * y) * back, @abs(off[0] * y) + @abs(off[1] * x) };
}

fn touches(self: *const Runner, scene: Scene, i: usize) bool {
    const mobs = scene.mobs;
    if (!mobs.alive(i) or mobs.aloft(i) or self.met.isSet(i)) return false;
    const half = @as(f32, @floatFromInt(mobs.row(i).base[2])) / 2;
    const off = self.seen_from(scene, i);
    const reach = fronts.get(self.who) - off[0];
    const aside: f32 = @floatFromInt(wides.get(self.who));
    return off[1] <= aside + half / 2 and reach + half > -6 and reach < heels;
}

fn meets_big(self: *const Runner, scene: Scene) ?u8 {
    if (self.who == .black and self.returns) return null;
    for (0..scene.mobs.n) |i| {
        if (!foe.light(scene.mobs, i) and self.touches(scene, i)) return @intCast(i);
    }
    return null;
}

// px from its hands back to its heels
const heels = 26;

fn breaks_things(self: *const Runner, scene: Scene) void {
    const front: i32 = @intFromFloat(fronts.get(self.who));
    const from: i32 = if (self.returns) -front else front - heels;
    const to: i32 = if (self.returns) heels - front else front;
    const spot = fixed.from_floats(self.at());
    const box = Staff.ahead_at(spot, self.dir, from, to, wides.get(self.who));
    fight_hit.hit_objects(scene, box, .heavy);
}

fn strikes(self: *Runner, context: Context, lifts: *Lifts) void {
    const scene = context.scene;
    // head first out of the glass it is over them yet
    if (self.phase == .out and self.ticks < out_ticks / 3) return;
    self.breaks_things(scene);
    for (0..scene.mobs.n) |i| {
        if (!self.touches(scene, i)) continue;
        self.met.set(i);
        self.throws(context, lifts, i, self.harm);
    }
}

fn throws(self: *const Runner, context: Context, lifts: *Lifts, i: usize, harm: u16) void {
    const scene = context.scene;
    if (!fight_hit.hit_mob(scene, i, .heavy, harm, 4, fixed.from_floats(self.at()), null)) return;
    TellyDin.runs(scene, .strikes, self.at(), self.met.count());
    scene.parts.burst(.shard, scene.mobs.middle(i), 4, 4, 1.4, 1.2);
    if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i)) return;
    const way = self.dir.way() * @as(@Vector(2, i32), @splat(if (self.returns) -1 else 1));
    context.knocks.hurl(
        scene,
        i,
        way * @as(@Vector(2, i32), @splat(fixed.one)),
        fixed.sub(2.2),
        Knocks.slam_harm(harm),
    );
    lifts.up(i, @truncate(scene.tick), 14, 30);
}

// it hangs on the big one and beats on it
fn beats(self: *Runner, context: Context) void {
    const scene = context.scene;
    const i = self.on;
    const beat = self.ticks == 12 or self.ticks == 22 or self.ticks == 32;
    if (beat and scene.mobs.alive(i)) {
        const from = fixed.from_floats(self.at());
        const went_in = fight_hit.hit_mob(scene, i, .light, self.harm / 3, 2, from, null);
        if (went_in) TellyDin.runs(scene, .strikes, self.at(), self.ticks / 10);
        scene.parts.burst(.shard, scene.mobs.middle(i), 6, 3, 1.2, 1);
        scene.juice.shake = @max(scene.juice.shake, 3);
    }
    if (self.ticks < hangs_ticks and scene.mobs.alive(i)) return;
    self.turn_to(.through);
    if (scene.mobs.alive(i)) _ = scene.mobs.stagger(i, fixed.from_floats(self.at()));
}
