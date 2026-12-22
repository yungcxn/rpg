//! Batcall's light: a bat a level let off the hand at any foe on the screen, nipping, hopping on

bats: [most]Bat = @splat(.{}),
next: u8 = 0,
// the flick under way: the tick it was pressed, its number, whom each late one struck already
pressed: u32 = 0,
count: u8 = 0,
struck: [remembered]Mobs.Set = @splat(.empty),

const Flick = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Bats = @import("../Bats.zig");
const Context = @import("../Context.zig");
const Bites = @import("Bites.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const Player = @import("../../../Player.zig");
const Scene = @import("../../Scene.zig");
const combat = @import("../../../fight/combat.zig");
const class = @import("../../../fight/class.zig");
const fight_hit = @import("../../fight/hit.zig");
const game_overworld = @import("../../../overworld.zig");
const path = @import("../../../art/form/vampire/swarm.zig").flick;
const vampire_ink = @import("../../../art/form/vampire/ink.zig");

// three bats a flick, a flick every 20 ticks, each bat about 76 in the air
const most = 15;
const remembered = 8;
const nobody = std.math.maxInt(u8);

/// come: in from the screen's edge to the hand (the view's: nothing there bites); flung: on its
/// way to a mob; nip: round its bite; hop: on to the next; away: off and gone
pub const Phase = enum { gone, come, flung, nip, hop, away };

pub const Bat = struct {
    phase: Phase = .gone,
    level: u8 = 1,
    lane: u8 = 0,
    seed: u8 = 0,
    flick: u8 = 0,
    // the tick its phase began
    since: u32 = 0,
    from: Bats.Point = .{},
    to: Bats.Point = .{},
    way: @FieldType(Player, "dir") = .right,
    mob: u8 = nobody,
    hops: u8 = 0,
    met: Mobs.Set = .empty,
    // thrown at no mob: it fades out
    lost: bool = false,
    // ticks it is in the air to its mob
    flight: u8 = flight_ticks,
    // where it is this tick, last tick and the one before (its echoes' way)
    trail: [3]Bats.Point = @splat(.{}),
};

/// whether they hunt whatever is on the screen, on any side of him; else they are thrown straight
/// ahead, at nobody, and bite what they meet
const hunts = true;
/// px from his feet the hunt reaches: what the screen shows (View.zig), across and down
const hunt = [2]f32{ 152, 84 };
const hop_reach = fixed.sub(64);
/// px a throw at nobody flies by its level
const throws = [3]f32{ 90, 104, 120 };
// px across his way two thrown bats part
const thrown_apart = 9;

const come_ticks = path.come * Bats.tick_frames;
const apart_ticks = path.apart * Bats.tick_frames;
const flight_ticks = path.flight * Bats.tick_frames;
// a far one is on its way longer: px a tick, ticks at most
const flight_px = 7;
const flight_most = 24;
const nip_ticks = path.nip * Bats.tick_frames;
const hop_ticks = path.hop * Bats.tick_frames;
pub const away_ticks = path.away * Bats.tick_frames;
comptime {
    std.debug.assert(class.spec(.bats, .light1).windup == come_ticks);
}

pub fn flying(self: *const Flick) bool {
    for (&self.bats) |*bat| if (bat.phase != .gone) return true;
    return false;
}

pub fn clear(self: *Flick) void {
    for (&self.bats) |*bat| bat.phase = .gone;
}

pub fn step(self: *Flick, bats: *Bats, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const flicking = context.held == .bats and player.mode == .attack and
        player.spec().motion == .flick;
    if (flicking and player.mode_ticks == 0) self.call(scene, .come);
    for (&self.bats) |*bat| {
        const age = scene.tick -% bat.since;
        switch (bat.phase) {
            .gone => continue,
            .come => {
                if (age < come_ticks + @as(u32, bat.lane) * apart_ticks) continue;
                if (flicking and bat.flick == self.count) fling(scene, bat) else leave(scene, bat);
            },
            .flung => self.fly(bats, scene, bat, age),
            .nip => if (age >= nip_ticks) move_on(scene, bat),
            .hop => {
                follow(scene, bat);
                if (age >= hop_ticks) self.arrive(bats, scene, bat);
            },
            .away => if (age >= away_ticks) {
                bat.phase = .gone;
                continue;
            },
        }
        remember(bat, scene.tick);
    }
}

/// the flick's bats: called in from the edge, or thrown at once off the coat (a hold let go
/// too soon)
pub fn call(self: *Flick, scene: Scene, phase: Phase) void {
    self.pressed = scene.tick;
    self.count +%= 1;
    self.struck[self.count % remembered] = .empty;
    const level = @as(u8, scene.player.gain) + 1;
    for (0..level) |lane| {
        const bat = &self.bats[self.next];
        self.next = (self.next + 1) % most;
        bat.* = .{
            .phase = .come,
            .level = level,
            .lane = @intCast(lane),
            .seed = self.count *% 3 +% @as(u8, @intCast(lane)) +% level,
            .flick = self.count,
            .since = scene.tick,
            .way = scene.player.dir,
            .hops = level - 1,
        };
        if (phase == .come) continue;
        fling(scene, bat);
        remember(bat, scene.tick);
    }
    if (phase == .come) scene.play_at(.vamp_bats_in, scene.player.feet_middle()[0]);
}

/// the bats on their way in land on the coat: the light is held
pub fn settle(self: *Flick) void {
    for (&self.bats) |*bat| if (bat.phase == .come) {
        bat.phase = .gone;
    };
}

fn enter(bat: *Bat, tick: u32, phase: Phase) void {
    bat.phase = phase;
    bat.since = tick;
}

fn remember(bat: *Bat, tick: u32) void {
    std.mem.copyBackwards(Bats.Point, bat.trail[1..], bat.trail[0..2]);
    bat.trail[0] = point(bat, tick);
}

// where a bat out of the hand is at `tick`
fn point(bat: *const Bat, tick: u32) Bats.Point {
    const into = Bats.frames_of(tick -% bat.since);
    return switch (bat.phase) {
        .gone, .come => bat.from,
        .flung => {
            const lift = if (bat.lost) 0 else path.lift(bat.lane);
            const flight: f64 = @floatFromInt(bat.flight);
            const share = @as(f64, @floatFromInt(tick -% bat.since)) / flight;
            return bat.from.toward(bat.to, vampire_ink.ease_out(share), lift);
        },
        .nip => {
            const at = path.nipping(.{ bat.to.x, -bat.to.up }, into);
            return .{ .x = @floatCast(at[0]), .ground = bat.to.ground, .up = @floatCast(-at[1]) };
        },
        .hop => bat.from.toward(bat.to, vampire_ink.ease_out(into / path.hop), path.hop_lift),
        .away => {
            const off = path.leaving(into);
            const at = Bats.beside(.{ bat.from.x, bat.from.ground }, bat.way, off[0], 0);
            const rise: f32 = @floatCast(off[1]);
            return .{ .x = at[0], .ground = at[1], .up = bat.from.up + rise };
        },
    };
}

fn fling(scene: Scene, bat: *Bat) void {
    const player = scene.player;
    bat.from = Bats.hand(player);
    bat.trail = @splat(bat.from);
    bat.way = player.dir;
    bat.mob = if (hunts) prey(scene, bat.lane) orelse nobody else nobody;
    bat.lost = bat.mob == nobody;
    bat.flight = flight_ticks;
    if (bat.lost) {
        const feet = fixed.to_float(player.feet_middle());
        const at = Bats.beside(feet, player.dir, throws[bat.level - 1], fan(bat) * thrown_apart);
        bat.to = .{ .x = at[0], .ground = at[1], .up = bat.from.up + 2 };
    }
    enter(bat, scene.tick, .flung);
    follow(scene, bat);
    if (!bat.lost) {
        const way = @Vector(2, f32){ bat.to.x - bat.from.x, bat.to.ground - bat.from.ground };
        const far = @sqrt(@reduce(.Add, way * way));
        bat.flight = @intFromFloat(@max(flight_ticks, @min(flight_most, far / flight_px)));
    }
    if (bat.lane == 0) scene.play_at(.vamp_flick, player.feet_middle()[0]);
}

fn fan(bat: *const Bat) f32 {
    const middle = @as(f32, @floatFromInt(bat.level - 1)) / 2;
    return (@as(f32, @floatFromInt(bat.lane)) - middle) * 2;
}

// its mob moves on, it steers after it
fn follow(scene: Scene, bat: *Bat) void {
    if (bat.mob == nobody or !scene.mobs.alive(bat.mob)) return;
    bat.to = Bats.target(scene.mobs, bat.mob, came_from(bat), fan(bat));
}

fn came_from(bat: *const Bat) @Vector(2, i32) {
    return fixed.from_floats(.{ bat.from.x, bat.from.ground });
}

fn leave(scene: Scene, bat: *Bat) void {
    if (bat.phase == .come) {
        bat.from = Bats.hand(scene.player);
        bat.trail = @splat(bat.from);
    } else bat.from = point(bat, scene.tick);
    enter(bat, scene.tick, .away);
}

// out of the hand it bites the first body it meets, the one it was thrown at or not
fn fly(self: *Flick, bats: *Bats, scene: Scene, bat: *Bat, age: u32) void {
    follow(scene, bat);
    const box = point(bat, scene.tick).box();
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !fixed.overlaps(box, scene.mobs.body_of(i))) continue;
        bat.mob = @intCast(i);
        return self.nip(bats, scene, bat);
    }
    if (fixed.overlaps(box, Dummy.body(game_overworld.built.dummy))) {
        const side: i8 = if (bat.from.x < bat.to.x) 1 else -1;
        fight_hit.hit_dummy(scene, side, class.spec(.bats, .light1).damage, .flown);
        return leave(scene, bat);
    }
    if (age >= bat.flight) self.arrive(bats, scene, bat);
}

fn arrive(self: *Flick, bats: *Bats, scene: Scene, bat: *Bat) void {
    if (bat.mob == nobody or !scene.mobs.alive(bat.mob)) return leave(scene, bat);
    self.nip(bats, scene, bat);
}

/// a bite: the first of a flick on a mob opens a wound; one already wounded is drunk from
fn nip(self: *Flick, bats: *Bats, scene: Scene, bat: *Bat) void {
    const i = bat.mob;
    const from = came_from(bat);
    const bleeding = Bites.wounds(scene, i) > 0;
    const struck = &self.struck[bat.flick % remembered];
    const first = !struck.isSet(i);
    struck.set(i);
    bat.met.set(i);
    bat.to = Bats.target(scene.mobs, i, from, fan(bat));
    const spec = class.spec(.bats, .light1);
    const taken = bats.bites.land(scene, i, bat.to, from, .{
        .damage = combat.leveled(spec.damage, @intCast(bat.level - 1)),
        .poise = spec.poise,
        .seed = @as(usize, bat.seed) * 5 + bat.hops,
    });
    // off a shell it bounces: no wound, no blood
    if (taken == 0) return leave(scene, bat);
    if (bleeding) bats.bites.drink(scene, i, bat.to, 1, 1, 0);
    if (first) Bites.wound(scene, i);
    enter(bat, scene.tick, .nip);
}

fn move_on(scene: Scene, bat: *Bat) void {
    const next_mob = if (bat.hops > 0) near(scene, bat) else null;
    const i = next_mob orelse return leave(scene, bat);
    bat.from = point(bat, scene.tick);
    bat.hops -= 1;
    bat.mob = i;
    enter(bat, scene.tick, .hop);
    follow(scene, bat);
}

// the mob nearest the one it bit: one it has not met first, else back to one it has
fn near(scene: Scene, bat: *const Bat) ?u8 {
    const at = scene.mobs.middle(bat.mob);
    const fresh = scene.mobs.nearest(at, hop_reach, bat, met_already);
    const any = fresh orelse scene.mobs.nearest(at, hop_reach, bat, just_bitten);
    return if (any) |i| @intCast(i) else null;
}

fn met_already(bat: *const Bat, i: usize) bool {
    return bat.met.isSet(i);
}

fn just_bitten(bat: *const Bat, i: usize) bool {
    return i == bat.mob;
}

/// the mob on the screen a bat of lane `lane` hunts: the nearest, the next nearest and on, round
/// again when there are fewer
fn prey(scene: Scene, lane: usize) ?u8 {
    var found: [throws.len]u8 = undefined;
    var taken: Mobs.Set = .empty;
    var n: usize = 0;
    while (n < found.len) : (n += 1) {
        const i = nearest_seen(scene, &taken) orelse break;
        taken.set(i);
        found[n] = i;
    }
    return if (n == 0) null else found[if (lane < n) lane else 0];
}

fn nearest_seen(scene: Scene, taken: *const Mobs.Set) ?u8 {
    const feet = fixed.to_float(scene.player.feet_middle());
    var best: ?u8 = null;
    var best_far: f32 = std.math.floatMax(f32);
    for (0..scene.mobs.n) |i| {
        if (taken.isSet(i) or !scene.mobs.alive(i)) continue;
        const off = fixed.to_float(scene.mobs.middle(i)) - feet;
        if (@abs(off[0]) > hunt[0] or @abs(off[1]) > hunt[1]) continue;
        const far = off[0] * off[0] + off[1] * off[1];
        if (far >= best_far) continue;
        best = @intCast(i);
        best_far = far;
    }
    return best;
}
