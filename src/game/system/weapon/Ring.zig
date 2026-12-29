//! the ring: his pack circles him, his blows push foes out to its teeth

const Ring = @This();

// his weapon since the last reset: only then anything here can be live
awake: bool = false,
// any of the pack is there: they come up out of the grass and go under in it
here: bool = false,
level: u2 = 0,
beat: Beat = .{},
pack: [Hound.most]Hound = @splat(.{}),
/// the oval's middle and half axes, px
middle: @Vector(2, f32) = .{ 0, 0 },
half: @Vector(2, f32) = .{ 70, 29 },
// how far it has turned
turned: f64 = std.math.pi,
/// it runs round him; else they go along with him
circles: bool = false,
/// how many the change of weapon has called up beside him: they are there as it ends
called: usize = 0,
// ticks they circle yet without a foe near or a blow
stirred: u16 = 0,
near: u2 = 0,
// the stages he has run on it, while he does
stage: u2 = 0,
// his place on it, and where he left his own
his_arc: f64 = 0,
left_at: @Vector(2, f32) = .{ 0, 0 },
said_call: bool = false,
flights: [entity_mob.max]RingFlight = @splat(.{}),
/// ticks mob i still reels from his blow: at the rim it is taken
reels: [entity_mob.max]u8 = @splat(0),
/// ticks no wolf takes mob i again
spared: [entity_mob.max]u8 = @splat(0),
/// bites of this bark mob i had
torn: [entity_mob.max]u8 = @splat(0),
// who goes along before his shoulder, and how many
shoved: Mobs.Set = .empty,
/// the big ones bitten in the leg, and the wolf each turns to
bitten: Blinds = .{},
biter: [entity_mob.max]u8 = @splat(0),
/// ways in the grass, prints on bare ground
ways: Ways = .{},
traces: Traces = .{},
tufts: [tufts_most]Tuft = @splat(.{}),
next_tuft: u8 = 0,
// what was said, ticks to the next thing
spoken: u16 = 0,
talks_in: u16 = 0,

const std = @import("std");
const fresh = @import("fresh.zig");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const fight_form_wolf_ring = @import("../../fight/form/wolf/ring.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const entity_mob = @import("../../entity/mob.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Blinds = @import("../../entity/Blinds.zig");
const Player = @import("../../Player.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const system_fx_particle = @import("../fx/particle.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const FightFormWolfChange = @import("../../fight/form/wolf/Change.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const Beat = @import("Beat.zig");
const weapon_marks = @import("marks.zig");
const ring_din = @import("Ring/din.zig");
const RingFlight = @import("Ring/Flight.zig");
const Tuft = @import("Ring/Tuft.zig");
pub const Hound = @import("Ring/Hound.zig");

const Fx = wolf_pack.Of(.ringfx);
/// the seven's ways at their longest: 88 ticks at two px a tick, one a `way_every`
const Ways = weapon_marks.Of(.ringfx, 192);
const Traces = weapon_marks.Of(.ringfx, 24);
const tufts_most = 48;

/// half axes by step
const wide = [4]@Vector(2, f32){ .{ 70, 29 }, .{ 59, 24.5 }, .{ 48, 20 }, .{ 37, 15.5 } };
const wide_last = [4]@Vector(2, f32){ .{ 78, 33 }, .{ 71, 30.5 }, .{ 64, 28 }, .{ 58, 26 } };
/// where they go beside him looking right, by level
const beside = [wolf_pack.levels][]const @Vector(2, f32){
    &.{.{ -28, 8 }},
    &.{ .{ -28, -11 }, .{ -37, 7 }, .{ -9, 21 } },
    &.{
        .{ -28, -14 }, .{ -45, 4 }, .{ -25, 20 }, .{ -64, -12 },
        .{ -62, 21 },  .{ 30, 25 }, .{ 36, -21 },
    },
};
/// a foe this near stirs them, so long they circle after the last one
const stirs_px = 150;
const stirs_ticks = 150;
/// he has run so long: they go along with him
const runs_ticks = 20;

/// the oval follows him by this share of the way a tick, and is never further off him than this
const follows = 0.035;
const strays = @Vector(2, f32){ 26, 16 };

/// how far to the rim a small foe is taken, a big one bitten; how far a wolf springs at most
const taken_at = 0.84;
const bitten_at = 0.36;
const spring_px = 60;
const reels_ticks = 40;
const big_reels_ticks = 70;
const spares_small = 56;
const spares_big = 52;
/// ticks a bitten big one turns to the wolf
const turns_ticks = 44;
/// px a wolf's body keeps from the middle of the foe in its teeth
const keeps_small = 15;
const keeps_big = 19;

pub fn reset(self: *Ring, context: Context) void {
    if (self.awake) fresh.put(self);
    const beast = &context.scene.player.beast;
    beast.covered = false;
    if (context.held == .ring) beast.how.count = 0;
}

/// px a foe's body stands up the screen over its feet
const body_deep = 14;

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *Ring, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .ring or player.mode != .attack) return box;
    const blow = fight_form_wolf_ring.blow_at(player.move, player.mode_ticks, player.gain) orelse
        return null;
    return before(player, blow.ahead, blow.reach, blow.side);
}

// px round the spot `ahead` px before him, `side` up and down
fn before(player: *const Player, ahead: i32, reach: i32, side: i32) [4]i32 {
    const at = fixed.px(player.feet_middle());
    const way = player.dir.way();
    // up and down the field is seen shorter
    const deep = @divTrunc(reach * 3, 4);
    return switch (player.dir) {
        .right, .left => .{ at[0] + way[0] * ahead - reach, at[1] - side - 4, 2 * reach, 2 * side },
        .down => .{ at[0] - side, at[1] + @divTrunc(ahead * 3, 4) - deep, 2 * side, 2 * deep },
        // the foe's near edge is as far over its feet here
        .up => .{
            at[0] - side,
            at[1] - @divTrunc(ahead * 3, 4) - deep - body_deep,
            2 * side,
            2 * deep + body_deep,
        },
    };
}

/// breaking out from the second stage on he breaks a small one
pub fn bite(
    self: *const Ring,
    context: Context,
    base: u16,
    mob: ?usize,
    _: @Vector(2, i32),
) Bite {
    const scene = context.scene;
    const player = scene.player;
    const nth: usize = fight_form_wolf_ring.light_of(player.move) orelse 2;
    const sound = ring_din.strikes(nth, player.gain);
    const goes_through = player.move == fight_form_wolf_ring.breaks and self.stage >= 2;
    const i = mob orelse return .{ .damage = base, .sound = sound };
    const breaks_it = goes_through and scene.mobs.row(i).heft == .small;
    return .{ .damage = if (breaks_it) @max(base, scene.mobs.hp[i]) else base, .sound = sound };
}

/// ticks and px a small one flies from his lights, the last the hardest, and from his way out
const Thrown = struct { ticks: u8, px: i32, high: f32 };
const light_throws = [3]Thrown{
    .{ .ticks = 20, .px = 46, .high = 11 },
    .{ .ticks = 20, .px = 46, .high = 11 },
    .{ .ticks = 23, .px = 60, .high = 15 },
};
const break_throw: Thrown = .{ .ticks = 20, .px = 40, .high = 17 };
const fling_throw: Thrown = .{ .ticks = 18, .px = 36, .high = 8 };

pub fn cut(self: *Ring, context: Context, blow: Blow) void {
    if (!blow.went_in) return;
    const scene = context.scene;
    const player = scene.player;
    const i = blow.mob;
    const light = fight_form_wolf_ring.light_of(player.move);
    const cuts = [_]Fx.Move{ .cut_down, .cut_up, .cut_skull };
    self.traces.gash(scene, i, cuts[light orelse 0], player.dir == .left);
    system_fx_particle.spray_off(
        scene.parts,
        sheds[player.gain],
        scene.mobs.middle(i),
        scene.mobs.foot_y(i),
        player.feet_middle(),
        5,
    );
    if (!scene.mobs.alive(i)) return;
    if (scene.mobs.row(i).heft != .small) {
        self.reels[i] = big_reels_ticks;
        return;
    }
    const throw = if (light) |nth| light_throws[nth] else break_throw;
    // who he broke out through is torn beside him by his wolves, not at the rim
    self.reels[i] = if (light != null) reels_ticks else 0;
    self.thrown(context, i, throw, blow_harm(player));
}

fn blow_harm(player: *const Player) u16 {
    return player.spec().damage / 2;
}

// the way he strikes, a little off to the side it stands on
fn thrown(self: *Ring, context: Context, i: usize, throw: Thrown, harm: u16) void {
    const scene = context.scene;
    const player = scene.player;
    const way = player.dir.way();
    const off = ground(scene, i) - fixed.to_float(player.feet_middle());
    const along: @Vector(2, f32) = @floatFromInt(way);
    const px: @Vector(2, f32) = @splat(@floatFromInt(throw.px));
    const deep: @Vector(2, f32) = if (way[0] != 0) .{ 1, 0 } else .{ 0, 0.8 };
    const aside: @Vector(2, f32) = if (way[0] != 0) .{ 0, off[1] * 0.4 } else .{ off[0] * 0.4, 0 };
    const flight = &self.flights[i];
    flight.throw(scene, i, fixed.from_floats(along * px * deep + aside), throw.ticks, throw.high);
    if (flight.left == 0) return;
    flight.slams = true;
    context.knocks.flying.set(i);
    context.knocks.harm[i] = harm;
}

pub fn step(self: *Ring, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .wolf and context.held == .ring;
    if (!self.awake and !his) return;
    self.awake = true;
    const changes = player.mode == .morph or player.mode == .swap;
    const comes = his and !changes and scene.vitals.health > 0;
    if (!his or player.mode == .swap) self.called = risen(player);
    if (comes and (!self.here or self.level != player.gain + 1)) self.gathers(player);
    if (comes) self.called = 0;
    const news = self.beat.step(player, his);
    player.beast.covered = false;
    player.beast.how.spent = false;
    if (news.ended) |move| self.ends(context, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(context, span.move, @intCast(tick));
    };
    self.holds_on(context);
    if (self.here) {
        self.stirs(scene);
        self.turns(player);
        self.pack_step(context, !comes);
        if (comes) self.takes(scene);
        if (comes) self.talks(scene);
    }
    self.foes_step(context);
    self.ways.step();
    self.traces.step();
    for (&self.tufts) |*tuft| tuft.step();
    if (his) player.beast.how.count = self.near;
}

fn count(self: *const Ring) usize {
    return if (self.level == 0) 0 else Hound.count_of[self.level - 1];
}

/// he lets go of the ring: where wolf `nth` is, no longer his; null: it is not there, or its
/// teeth are in a foe
pub fn lets_go(self: *Ring, nth: usize) ?@Vector(2, f32) {
    if (!self.here or nth >= self.count() or !self.pack[nth].free()) return null;
    self.pack[nth].goes_under();
    return self.pack[nth].at;
}

/// those there are now
pub fn hounds(self: *const Ring) []const Hound {
    return if (self.here) self.pack[0..self.count()] else &.{};
}

// those the change he is in has called up
fn risen(player: *const Player) usize {
    const change = &player.beast.change;
    if (player.mode != .swap or change.half != .on or change.to != .ring) return 0;
    return FightFormWolfChange.ring_risen(player.mode_ticks);
}

// they come up out of the grass round him
fn gathers(self: *Ring, player: *const Player) void {
    self.here = true;
    self.level = @intCast(player.gain + 1);
    self.circles = false;
    self.near = 0;
    self.middle = fixed.to_float(player.feet_middle());
    self.half = self.axes()[0];
    for (self.pack[0..self.count()], 0..) |*hound, nth| {
        hound.* = .{ .at = place(player, self.level, nth) };
        hound.way = if (player.dir == .left) .left else .right;
        // one after the other
        if (nth < self.called) hound.stands_there() else hound.sink += @floatFromInt(12 * nth);
    }
}

fn axes(self: *const Ring) *const [4]@Vector(2, f32) {
    return if (self.level == wolf_pack.levels) &wide_last else &wide;
}

/// where wolf `nth` of `level` goes along with him
pub fn place(player: *const Player, level: u2, nth: usize) @Vector(2, f32) {
    const spot = beside[level - 1][nth];
    const him = fixed.to_float(player.feet_middle());
    return him + switch (player.dir) {
        .right => spot,
        .left => @Vector(2, f32){ -spot[0], spot[1] },
        .down => @Vector(2, f32){ spot[1] * 1.7, spot[0] * 0.62 },
        .up => @Vector(2, f32){ -spot[1] * 1.7, -spot[0] * 0.62 },
    };
}

// a foe near or a blow of his and they circle; he runs off, or nothing is there, and they go along
fn stirs(self: *Ring, scene: Scene) void {
    const player = scene.player;
    const him = player.feet_middle();
    self.stirred -|= 1;
    if (player.mode == .attack) self.stirred = stirs_ticks;
    if (self.stirred < stirs_ticks / 2) for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        if (!fixed.within(scene.mobs.middle(i), him, stirs_px * fixed.one)) continue;
        self.stirred = stirs_ticks;
        break;
    };
    const runs_off = player.mode == .run and player.niche.run_ticks > runs_ticks;
    const wants = self.stirred > 0 and !runs_off;
    if (wants and !self.circles) self.spreads();
    if (!wants and self.circles) self.near = if (self.stirred > 0) self.near else 0;
    self.circles = wants;
}

// each takes the place on the ring next to where it is
fn spreads(self: *Ring) void {
    const n = self.count();
    var order: [Hound.most]u8 = undefined;
    for (order[0..n], 0..) |*slot, nth| slot.* = @intCast(nth);
    std.mem.sort(u8, order[0..n], self, struct {
        fn before(ring: *const Ring, a: u8, b: u8) bool {
            return ring.angle(ring.pack[a].at) < ring.angle(ring.pack[b].at);
        }
    }.before);
    const first = self.angle(self.pack[order[0]].at);
    self.turned = if (n == 1) 0 else first;
    for (order[0..n], 0..) |who, place_at| {
        const share = @as(f64, @floatFromInt(place_at)) / @as(f64, @floatFromInt(n));
        self.pack[who].arc = if (n == 1) @floatCast(first) else @floatCast(share * std.math.tau);
        self.pack[who].join = 0;
    }
}

// the angle on the oval `at` lies at
fn angle(self: *const Ring, at: @Vector(2, f32)) f64 {
    const off = (at - self.middle) / self.half;
    return trig.atan2(off[1], off[0]);
}

/// how far to the rim `at` is, 1 on it
fn rim(self: *const Ring, at: @Vector(2, f32)) f32 {
    return Hound.length((at - self.middle) / self.half);
}

fn on_oval(self: *const Ring, at: f64, share: f32) @Vector(2, f32) {
    const round: @Vector(2, f32) = .{ @floatCast(trig.cos(at)), @floatCast(trig.sin(at)) };
    return self.middle + round * self.half * @as(@Vector(2, f32), @splat(share));
}

// the oval goes after him slowly and closes in; while he shoves or runs on it, it stays
fn turns(self: *Ring, player: *const Player) void {
    const act = acting(player);
    const stays = act == .shoves or act == .joins or act == .breaks;
    if (!stays) {
        const off = fixed.to_float(player.feet_middle()) - self.middle;
        const late = @max(@abs(off) - strays, @abs(off) * @as(@Vector(2, f32), @splat(follows)));
        self.middle += late * std.math.sign(off);
    }
    const wants = self.axes()[self.near];
    self.half += (wants - self.half) * @as(@Vector(2, f32), @splat(0.084));
    // it goes round faster the closer it is, faster yet with him in it
    const pace = (3.4 + 0.5 * @as(f32, @floatFromInt(self.near)) +
        1.1 * @as(f32, @floatFromInt(self.stage))) / 2;
    self.turned += pace / self.half[0] * 1.25;
    if (self.turned > std.math.pi) self.turned -= std.math.tau;
}

fn acting(player: *const Player) ?fight_form_wolf_ring.Act {
    if (player.mode != .attack) return null;
    return fight_form_wolf_ring.act_of(player.move);
}

fn pack_step(self: *Ring, context: Context, goes: bool) void {
    const scene = context.scene;
    var any = false;
    if (self.circles) self.evens();
    for (self.pack[0..self.count()], 0..) |*hound, nth| {
        if (hound.act == .free) {
            self.moves(scene, hound, nth, goes);
        } else self.bites_on(context, hound, nth);
        const here = Hound.ground_at(scene.solid, scene.wetness, hound.at);
        const ahead = Hound.ground_at(
            scene.solid,
            scene.wetness,
            hound.at + hound.speed * @as(@Vector(2, f32), @splat(6)),
        );
        hound.settles(here, ahead, goes);
        any = any or hound.seen();
        if (hound.seen()) self.leaves(scene, hound, nth, here);
    }
    if (goes and !any) self.here = false;
}

// who bit or leapt comes back out of its place: they spread out evenly again
fn evens(self: *Ring) void {
    const n = self.count();
    if (n < 2) return;
    for (self.pack[0..n], 0..) |*hound, nth| {
        if (hound.act != .free) continue;
        var after: f32 = std.math.tau;
        var ahead: f32 = std.math.tau;
        for (self.pack[0..n], 0..) |*other, k| {
            if (k == nth) continue;
            const off: f32 = @floatCast(trig.one_turn(other.arc - hound.arc));
            ahead = @min(ahead, off);
            after = @min(after, std.math.tau - off);
        }
        hound.arc += std.math.clamp((ahead - after) * 0.01, -0.012, 0.012);
    }
}

fn moves(self: *Ring, scene: Scene, hound: *Hound, nth: usize, goes: bool) void {
    const player = scene.player;
    if (goes) return hound.moved(hound.at + hound.speed * @as(@Vector(2, f32), @splat(0.9)));
    if (!self.circles) {
        const spot = place(player, self.level, nth);
        const far = Hound.length(spot - hound.at);
        if (far > gone_px) return hound.comes_up(spot);
        const rests = far <= @as(f32, if (hound.pace() > 0.2) 2 else 6);
        const top: f32 = if (far > 90) 4.2 else 2.8;
        const wants = if (rests) 0 else @min(far, std.math.clamp(far * 0.065 + 0.3, 0.55, top));
        const was = hound.pace();
        const pace = was + std.math.clamp(wants - was, -0.18, 0.18);
        const share = if (far > 0.01) @min(1, pace / far) else 0;
        const goes_by: @Vector(2, f32) = @splat(if (rests) 0 else share);
        hound.moved(hound.at + (spot - hound.at) * goes_by);
        if (rests) hound.speed = .{ 0, 0 };
        return;
    }
    const own: f64 = @floatFromInt(nth);
    const clock: f64 = @floatFromInt(scene.tick & 0xffff);
    const at = if (self.count() == 1) alone: {
        // one alone can not close a ring: it goes to and fro on the side he looks to
        const middle: f64 = switch (player.dir) {
            .right => 0,
            .left => std.math.pi,
            .down => std.math.pi / 2.0,
            .up => -std.math.pi / 2.0,
        };
        const wants = middle + trig.sin(clock * 0.045) * 0.75;
        const off = trig.one_turn(wants - hound.arc + std.math.pi) - std.math.pi;
        hound.arc += @floatCast(std.math.clamp(off * 0.16, -0.055, 0.055));
        break :alone @as(f64, hound.arc);
    } else self.turned + hound.arc;
    const wide_by = 0.07 * trig.sin(at * 2 + 1.7 * own);
    const waves = 1 + wide_by + 0.05 * trig.sin(clock * 0.065 + 2.4 * own);
    const spot = self.on_oval(at, @floatCast(waves));
    hound.join = @min(1, hound.join + 0.025);
    const far = Hound.length(spot - hound.at);
    if (far > gone_px) return hound.comes_up(spot);
    const most = 1.25 + 3.25 * hound.join;
    const share = if (far > most) most / far else 1;
    hound.moved(hound.at + (spot - hound.at) * @as(@Vector(2, f32), @splat(share)));
}
// left behind by a door or a fast road
const gone_px = 240;

// what it sheds, breathes and treads down
fn leaves(self: *Ring, scene: Scene, hound: *Hound, nth: usize, here: Hound.Ground) void {
    const pace = hound.pace();
    if (hound.in_air()) return;
    if (pace < 0.2) {
        const breath = (scene.tick + nth * 26) % 68 == 0;
        if (self.level > 1 and breath) self.breathes(scene, hound, nth);
        return;
    }
    if (pace < 0.4) return;
    hound.trod += pace;
    const sheds_every: u32 = if (self.level == wolf_pack.levels) 22 else 14;
    const due = (scene.tick + nth * 6);
    const sheds_now = if (sheds_every == 22) due % 22 == 0 else due % 14 == 0;
    if (sheds_now and here != .water) self.sheds_from(scene, hound.at, 7, hound.speed[0], 1);
    const every: f32 = if (here == .grass) way_every else 12;
    if (hound.trod < every) return;
    hound.trod = 0;
    const along = hound.speed / @as(@Vector(2, f32), @splat(pace));
    var at = hound.at - hound.speed;
    switch (here) {
        .none => {},
        .water => if (nth & 1 == 0) scene.parts.burst(.drop, fixed.from_floats(at), 1, 2, 0.5, 0.8),
        .bare => self.ways.leave(scene, .{
            .strip = trod[@backingInt(way_of(along))],
            .at = fixed.from_floats(at),
            .flip = along[0] < 0,
        }),
        .grass => {
            if (self.circles) {
                // no even oval: the track is broken in three places, and runs in and out between
                const spot = trig.one_turn(self.angle(at));
                for ([_][2]f64{ .{ 0.75, 0.2 }, .{ 2.5, 0.3 }, .{ 4.45, 0.24 } }) |gap| {
                    if (@abs(spot - gap[0]) < gap[1]) return;
                }
                at[1] += @floatCast(3 * trig.sin(spot * 5 + 1));
                at[0] += @floatCast(2 * trig.sin(spot * 7));
            }
            const take: u2 = @truncate(scene.tick / 3 + nth);
            const way = way_of(along);
            self.ways.leave(scene, .{
                .strip = pressed[@backingInt(way)][take & 1],
                .at = fixed.from_floats(at),
                // a line has no toes: turned round the one down the screen is the one up it
                .flip = switch (way) {
                    .right, .down => take & 2 != 0,
                    .slant => along[0] < 0,
                    .rise => along[0] > 0,
                },
            });
        },
    }
}
const way_every = 7;

const Way = enum { right, down, slant, rise };
fn way_of(along: @Vector(2, f32)) Way {
    const steep = @abs(along[1]) * 1.25;
    const flat = @abs(along[0]);
    if (steep < flat * 0.42) return .right;
    if (flat < steep * 0.42) return .down;
    return if (along[1] > 0) .slant else .rise;
}
const pressed = [4][2]Fx.Move{
    .{ .pressed_right0, .pressed_right1 },
    .{ .pressed_down0, .pressed_down1 },
    .{ .pressed_slant0, .pressed_slant1 },
    .{ .pressed_slant0, .pressed_slant1 },
};
const trod = [4]Fx.Move{ .trod_right, .trod_down, .trod_slant, .trod_rise };

/// what flies off at a cut, by level
const sheds = [wolf_pack.levels]particle_kind.Id{ .blade, .mist, .mist };

// the first level's tears grass out, the others lose hair
fn sheds_from(
    self: *Ring,
    scene: Scene,
    at: @Vector(2, f32),
    up: f32,
    across: f32,
    most: usize,
) void {
    const spot = fixed.from_floats(at);
    if (self.level == 1) return scene.parts.burst(.blade, spot, up, most, 0.4, 0.7);
    for (0..most) |_| {
        self.tufts[self.next_tuft] = .shed(scene.parts, at, up, across, self.level);
        self.next_tuft = (self.next_tuft + 1) % tufts_most;
    }
}

// out of its nostrils, low into the grass before it
fn breathes(self: *Ring, scene: Scene, hound: *const Hound, nth: usize) void {
    const shown = hound.frame(nth, self.level, 0);
    const nose = shown.mark(.nape);
    const left = hound.mirrored();
    const x: f32 = @floatFromInt(nose[0]);
    const up = @as(f32, @floatFromInt(-@as(i32, nose[1]))) - hound.hidden(nth, self.level);
    self.traces.leave(scene, .{
        .strip = if (nth & 1 == 0) .plume0 else .plume1,
        .flip = left,
        .at = fixed.from_floats(hound.at + @Vector(2, f32){ if (left) -x else x, 0 }),
        .up = @intFromFloat(@max(1, up)),
    });
}

// who comes to the rim while he still reels is taken by the nearest of them
fn takes(self: *Ring, scene: Scene) void {
    const act = acting(scene.player);
    if (!self.circles or act == .barks or act == .joins or act == .breaks) return;
    for (0..scene.mobs.n) |i| {
        if (self.reels[i] == 0 or self.spared[i] > 0 or !scene.mobs.alive(i)) continue;
        const at = ground(scene, i);
        const small = scene.mobs.row(i).heft == .small;
        if (self.rim(at) < @as(f32, if (small) taken_at else bitten_at)) continue;
        const nth = self.closest(at, spring_px) orelse continue;
        self.spared[i] = if (small) spares_small else spares_big;
        self.reels[i] = 0;
        const hound = &self.pack[nth];
        // past the foe, a little further along the ring
        const past: f32 = if (hound.at[0] < at[0]) 26 else -26;
        const round = self.on_oval(self.angle(at) + 0.55, 1)[1];
        hound.spring(i, at, .{ at[0] + past, at[1] + (round - at[1]) * 0.6 + 1 });
    }
}

fn closest(self: *const Ring, at: @Vector(2, f32), reach: f32) ?usize {
    var best: ?usize = null;
    var least = reach;
    for (self.pack[0..self.count()], 0..) |*hound, nth| {
        if (!hound.free()) continue;
        const far = Hound.length(hound.at - at);
        if (far >= least) continue;
        least = far;
        best = nth;
    }
    return best;
}

// a wolf in a leap: what it does to the foe it is at
fn bites_on(self: *Ring, context: Context, hound: *Hound, nth: usize) void {
    const scene = context.scene;
    if (hound.foe) |i| if (!scene.mobs.alive(i)) {
        hound.foe = null;
    };
    const small = if (hound.foe) |i| scene.mobs.row(i).heft == .small else true;
    const keeps: f32 = if (small) keeps_small else keeps_big;
    const news = hound.step(if (hound.foe) |i| ground(scene, i) else null, keeps);
    if (hound.act == .sweeps) self.sweeps(context, hound);
    switch (news) {
        .none => {},
        .leaps => ring_din.say_from(scene, "springs", hound.at, pitch_of(nth)),
        .shuts => if (hound.foe) |i| self.shuts(scene, i, nth),
        .tears => if (hound.foe) |i| {
            self.tears(context, hound, i);
            hound.foe = null;
        },
        .landed => {
            hound.arc = @floatCast(self.angle(hound.at) - if (self.count() > 1) self.turned else 0);
            system_fx_particle.kick_up_ground(
                scene.parts,
                scene.wetness,
                fixed.from_floats(hound.at),
                0,
                std.math.pi,
                2,
            );
        },
    }
    if (hound.foe) |i| if (hound.act == .hangs or hound.act == .sweeps) {
        self.carries(scene, hound, i, small);
    };
}

fn pitch_of(nth: usize) i8 {
    return ([Hound.most]i8{ 0, 10, -8, 6, -12, 14, -4 })[nth];
}

// its teeth are in it
fn shuts(self: *Ring, scene: Scene, i: usize, nth: usize) void {
    ring_din.say_from(scene, "bites", self.pack[nth].at, pitch_of(nth));
    self.flights[i].left = 0;
    if (scene.mobs.row(i).heft == .small) {
        scene.mobs.grab(i, fixed.from_floats(self.pack[nth].at), 3);
    }
}

// a small one hangs in its teeth, off the ground with it
fn carries(self: *Ring, scene: Scene, hound: *const Hound, i: usize, small: bool) void {
    if (!small or !scene.mobs.reeling(i)) return;
    const mouth: f32 = 20;
    const to = @Vector(2, f32){ hound.at[0] + hound.side() * (mouth + 2), hound.at[1] - 1 };
    foe.hold(scene, i, fixed.from_floats(to - over_feet(scene, i)), fixed.sub(5));
    self.flights[i].carried(@max(0, hound.lift));
}

// torn loose: at the rim thrown back before him, else on along the leap
fn tears(self: *Ring, context: Context, hound: *Hound, i: usize) void {
    const scene = context.scene;
    const player = scene.player;
    const gain: usize = self.level - 1;
    const small = scene.mobs.row(i).heft == .small;
    const at = ground(scene, i);
    const side = hound.side();
    var harm: u16 = fight_form_wolf_ring.rim_harm(gain);
    switch (hound.errand) {
        .rim => if (small and self.near < fight_form_wolf_ring.nearest) {
            self.near += 1;
            ring_din.closes(scene, self.near);
        },
        .over => {
            self.torn[i] +|= 1;
            harm = fight_form_wolf_ring.leap_harm(gain, self.near);
            const done = self.torn[i] >= fight_form_wolf_ring.breaks_after(gain, self.near);
            if (small and done) harm = @max(harm, scene.mobs.hp[i]);
        },
        .beside => {
            harm = fight_form_wolf_ring.leap_harm(gain, self.stage);
            if (small and self.stage >= 2) harm = @max(harm, scene.mobs.hp[i]);
        },
    }
    const back = if (hound.errand == .rim) self.home_of(scene, i, at) - at else @Vector(2, f32){
        side * 48,
        (at[1] - fixed.to_float(player.feet_middle())[1]) * 0.2,
    };
    self.rips(scene, hound, i, if (hound.errand == .rim and small) back[0] else side);
    const from = fixed.from_floats(hound.at);
    fight_hit.hit_objects(scene, scene.mobs.body_of(i), .flown);
    const went_in = fight_hit.hit_mob(scene, i, .flown, harm, if (small) 2 else 1, from, null);
    if (!went_in or !scene.mobs.alive(i)) return;
    if (!small) return self.lamed(scene, hound, i);
    self.reels[i] = 0;
    self.flights[i].throw(scene, i, fixed.from_floats(back), 20, 13);
}

// before him on the side it came to, beside who is there already
fn home_of(_: *const Ring, scene: Scene, i: usize, at: @Vector(2, f32)) @Vector(2, f32) {
    const him = fixed.to_float(scene.player.feet_middle());
    const off: [2]f32 = at - him;
    const across = @abs(off[0]) * 0.8 >= @abs(off[1]);
    const axis: usize = if (across) 0 else 1;
    const side = std.math.sign(off[axis]);
    var there: f32 = 0;
    for (0..scene.mobs.n) |k| {
        if (k == i or !scene.mobs.alive(k)) continue;
        const far: [2]f32 = ground(scene, k) - him;
        const before_him = far[axis] * side > 0 and far[axis] * side < 40;
        if (before_him and @abs(far[1 - axis]) < 24) there += 1;
    }
    const out = @min(3, there);
    return him + if (across)
        @Vector(2, f32){ side * (30 + 17 * out), 2 }
    else
        @Vector(2, f32){ off[0] * 0.2, side * (24 + 12 * out) };
}

// a big one goes lame on the leg it was bitten in and turns to the wolf that did it
fn lamed(self: *Ring, scene: Scene, hound: *const Hound, i: usize) void {
    const biter: usize = for (self.pack[0..self.count()], 0..) |*other, nth| {
        if (other == hound) break nth;
    } else 0;
    self.bitten.left[i] = turns_ticks;
    self.bitten.goal[i] = fixed.from_floats(hound.at);
    self.biter[i] = @intCast(biter);
    _ = scene.statuses.inflict(i, .hamstrung, 2, 1);
    foe.wind(scene, i, turns_ticks);
}

// what its teeth tear loose, thrown the way of `pull`
fn rips(self: *Ring, scene: Scene, hound: *const Hound, i: usize, pull: f32) void {
    const at = ground(scene, i);
    const middle = scene.mobs.middle(i);
    const up = fixed.float_of(scene.mobs.foot_y(i) - middle[1]) + self.flights[i].height();
    const small = scene.mobs.row(i).heft == .small;
    const bitten_at_up = if (small) up else 6;
    const nth: u2 = @truncate(scene.tick);
    const leg = if (small) 0 else hound.side() * 7;
    self.traces.leave(scene, .{
        .strip = ([4]Fx.Move{ .rip0, .rip1, .rip2, .rip1 })[nth],
        .flip = pull < 0,
        .at = fixed.from_floats(.{ at[0] - leg, @max(at[1], hound.at[1]) + 1 }),
        .up = @intFromFloat(bitten_at_up),
    });
    const from = fixed.from_floats(hound.at);
    const most = 2 + @as(usize, self.level);
    system_fx_particle.spray_off(scene.parts, .shard, middle, scene.mobs.foot_y(i), from, most);
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.wetness,
        fixed.from_floats(at),
        0,
        std.math.pi,
        3,
    );
    self.sheds_from(scene, at, up, 0, self.level);
    shake(scene, most);
}

// on its line it takes the first small one in its way, a big one it only tears at
fn sweeps(self: *Ring, context: Context, hound: *Hound) void {
    const scene = context.scene;
    const side = hound.side();
    // two ticks after its mouth is on it, it is torn loose
    if (hound.jaw == .bites) {
        const i = hound.foe orelse return;
        if (hound.ticks < hound.span) return;
        self.tears(context, hound, i);
        hound.foe = null;
        return;
    }
    if (hound.foe != null) return;
    hound.jaw = .shut;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const off = ground(scene, i) - hound.at;
        if (off[0] * side <= 0 or off[0] * side >= 30 or @abs(off[1]) >= 24) continue;
        hound.jaw = .wide;
        if (off[0] * side >= 20) continue;
        hound.jaw = .bites;
        hound.foe = @intCast(i);
        hound.span = hound.ticks + 4;
        self.shuts(scene, i, self.nth_of(hound));
        return;
    }
}

fn nth_of(self: *const Ring, hound: *const Hound) usize {
    return (@intFromPtr(hound) - @intFromPtr(&self.pack[0])) / @sizeOf(Hound);
}

/// a line over him or beside him: ticks it waits, the side it comes from, px below him, its height
const Line = struct { wait: u16, side: f32, y: f32, high: f32 };
/// two at a time: behind his back, before his paws, and one over him; nobody lands on him
const lines = [wolf_pack.levels][]const Line{
    &.{.{ .wait = 0, .side = -1, .y = -3, .high = 26 }},
    &.{
        .{ .wait = 0, .side = -1, .y = -15, .high = 9 },
        .{ .wait = 6, .side = 1, .y = 23, .high = 4 },
        .{ .wait = 14, .side = -1, .y = -2, .high = 26 },
    },
    &.{
        .{ .wait = 0, .side = -1, .y = -18, .high = 7 },
        .{ .wait = 0, .side = 1, .y = 25, .high = 3 },
        .{ .wait = 16, .side = 1, .y = -20, .high = 8 },
        .{ .wait = 18, .side = -1, .y = 26, .high = 3 },
        .{ .wait = 34, .side = -1, .y = -3, .high = 26 },
    },
};
const line_from = 62;
const line_to = 58;

// they go over him, each on a line of its own
fn goes_over(self: *Ring, scene: Scene) void {
    self.torn = @splat(0);
    const him = fixed.to_float(scene.player.feet_middle());
    for (lines[self.level - 1]) |line| {
        const nth = self.from_side(him[0], line.side) orelse return;
        self.pack[nth].line_up(
            .over,
            him + @Vector(2, f32){ line.side * line_from, line.y },
            him + @Vector(2, f32){ -line.side * line_to, line.y },
            line.high,
            line.wait,
        );
    }
}

// the furthest free one on that side, the deep ones last
fn from_side(self: *const Ring, x: f32, side: f32) ?usize {
    var best: ?usize = null;
    var most: f32 = -std.math.inf(f32);
    for (self.pack[0..self.count()], 0..) |*hound, nth| {
        if (hound.act != .free) continue;
        const deep: f32 = if (hound.hidden(nth, self.level) > hound.sink) 200 else 0;
        const worth = (hound.at[0] - x) * side - deep;
        if (worth <= most) continue;
        most = worth;
        best = nth;
    }
    return best;
}

/// wolves that leap with him as he breaks out, by level
const leap_along = [wolf_pack.levels]usize{ 1, 2, 4 };

// they go with him, before and behind his way
fn goes_along(self: *Ring, scene: Scene) void {
    const player = scene.player;
    const him = fixed.to_float(player.feet_middle());
    const way: @Vector(2, f32) = @floatFromInt(player.dir.way());
    for (0..leap_along[self.level - 1]) |k| {
        const pair: f32 = @floatFromInt(k / 2);
        const odd: f32 = @floatFromInt(k % 2);
        const below: f32 = if (k % 2 == 0) -20 else 23;
        const from, const to = if (way[0] != 0) .{
            @Vector(2, f32){ him[0] - way[0] * 26, self.middle[1] + below },
            @Vector(2, f32){
                self.middle[0] + way[0] * (self.half[0] * 1.02 - 16 - 30 * pair - 9 * odd),
                self.middle[1] + below,
            },
        } else crossing: {
            // up or down the field they cross before and behind him
            const side: f32 = if (k % 2 == 0) -1 else 1;
            const y = self.middle[1] + way[1] * (4 + 18 * pair + 6 * odd);
            break :crossing .{
                @Vector(2, f32){ self.middle[0] + side * 48, y },
                @Vector(2, f32){ self.middle[0] - side * 48, y },
            };
        };
        const nth = self.closest(from, 1000) orelse return;
        self.pack[nth].line_up(.beside, from, to, 6, 2 + 12 * @as(u16, @intCast(k / 2)));
    }
}

fn acts(self: *Ring, context: Context, move: combat.Move, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const gain: usize = player.gain;
    if (fight_form_wolf_ring.light_of(move)) |nth| {
        const early = fight_form_wolf_ring.blow_at(move, tick + ring_din.swing_ahead, gain);
        if (early) |blow| if (blow.at == tick + ring_din.swing_ahead) ring_din.say(scene, "swing");
        const blow = fight_form_wolf_ring.blow_at(move, tick, gain) orelse return;
        if (blow.at != tick) return;
        if (scene.swing.mobs.count() == 0) scene.put(ring_din.strikes(nth, gain), 255, 0, 0);
        self.kicks(scene, if (nth == 2) 5 else 2);
        if (nth == 2) shake(scene, 4 + @as(usize, self.level));
        return;
    }
    switch (fight_form_wolf_ring.act_of(move) orelse return) {
        .shoves => {
            const from = fight_form_wolf_ring.shoves_from(gain);
            if (tick == 0) self.shoved = .empty;
            if (tick >= from and tick % 10 == from % 10) self.kicks(scene, 1);
        },
        .flings => if (tick == 0) self.flings(context),
        .barks => self.barks(scene, tick),
        .joins => self.joins(scene, tick),
        .breaks => self.breaks(scene, tick),
    }
}

// what goes on as long as he is in it, once a tick
fn holds_on(self: *Ring, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain: usize = player.gain;
    switch (acting(player) orelse return) {
        .shoves => player.beast.how.spent = self.shoves(scene),
        .barks => {
            const tick = player.mode_ticks;
            player.beast.covered = tick >= fight_form_wolf_ring.drops_at(gain) and
                tick < fight_form_wolf_ring.rises_at(gain);
        },
        .flings, .joins, .breaks => {},
    }
}

// small ones go along before his shoulder; true: there they are, or he is far enough
fn shoves(self: *Ring, scene: Scene) bool {
    const player = scene.player;
    const from = fight_form_wolf_ring.shoves_from(player.gain);
    if (player.mode_ticks < from) return false;
    const box = before(player, 9, 13, 11);
    // a big one is met at its side, not at its middle
    const broad = before(player, 15, 19, 14);
    fight_hit.hit_objects(scene, broad, .light);
    const way = player.dir.way();
    const along: @Vector(2, f32) = if (way[0] != 0) .{ 1, 0 } else .{ 0, 0.75 };
    const him = fixed.to_float(player.feet_middle());
    var behind: f32 = 0;
    var there = false;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) {
            self.shoved.unset(i);
            continue;
        }
        if (!self.shoved.isSet(i)) {
            const at: @Vector(2, i32) = @intFromFloat(@floor(ground(scene, i)));
            const small = scene.mobs.row(i).heft == .small;
            if (!within(if (small) box else broad, at)) continue;
            ring_din.say(scene, "shoves");
            system_fx_particle.spark_off(
                scene.parts,
                scene.mobs.middle(i),
                scene.mobs.foot_y(i),
                player.feet_middle(),
                8,
            );
            shake(scene, 5);
            if (!small) return self.runs_up(scene, i);
            self.shoved.set(i);
        }
        const px: @Vector(2, f32) = @splat(22 + 14 * behind);
        behind += 1;
        const to = him + @as(@Vector(2, f32), @floatFromInt(way)) * along * px;
        foe.hold(scene, i, fixed.from_floats(to - over_feet(scene, i)), fixed.sub(4));
        there = there or self.rim(ground(scene, i)) > 0.8;
    }
    const run = player.mode_ticks - from;
    return (run > 18 and there) or self.rim(him) > 0.55 or run > shoves_most;
}

// a big one he can not shift: he is stopped, it is rocked and the pack has its leg
fn runs_up(self: *Ring, scene: Scene, i: usize) bool {
    const from = scene.player.feet_middle();
    _ = fight_hit.hit_mob(scene, i, .flown, shoulder_harm(scene.player), 1, from, null);
    self.reels[i] = big_reels_ticks;
    self.spared[i] = 0;
    return true;
}

fn shoulder_harm(player: *const Player) u16 {
    // let go as he changes, they fly on by its level
    return 2 + 2 * @as(u16, fight_form_wolf.level_of(player.beast.held.levels, .ring));
}

// against a wall or in the middle of nothing it is over too
const shoves_most = 60;

// let go they fly on, into the teeth
fn flings(self: *Ring, context: Context) void {
    const scene = context.scene;
    var all = self.shoved.iterator(.{});
    while (all.next()) |i| {
        if (!scene.mobs.alive(i)) continue;
        self.reels[i] = reels_ticks;
        self.spared[i] = 0;
        self.thrown(context, i, fling_throw, shoulder_harm(scene.player));
    }
    self.shoved = .empty;
    self.kicks(scene, 5);
}

// his one short order, and theirs back
fn barks(self: *Ring, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain: usize = player.gain;
    if (tick == 0) self.said_call = false;
    // a key still held may yet send him onto the ring
    const says = tick >= fight_form_wolf_ring.barks_at and !self.said_call and
        (!player.hold or tick >= 14);
    if (says) {
        self.said_call = true;
        ring_din.say(scene, "calls");
        shake(scene, 5);
        const mouth = marked(player, .mouth);
        const at = fixed.from_floats(.{ mouth[0], mouth[1] + 2 });
        scene.parts.burst(.huff, at, mouth[2], 3, 0.5, 0.2);
    }
    if (tick == fight_form_wolf_ring.drops_at(gain)) self.goes_over(scene);
    if (tick == fight_form_wolf_ring.rises_at(gain)) self.near = 0;
}

fn joins(self: *Ring, scene: Scene, tick: u32) void {
    const player = scene.player;
    const gain: usize = player.gain;
    if (tick == 0) {
        self.stage = 0;
        self.talks_in = 0;
        self.left_at = fixed.to_float(player.feet_middle());
        // behind his back, on the near side
        self.his_arc = switch (player.dir) {
            .right => std.math.pi - 0.35,
            .left => 0.35,
            .down => -std.math.pi / 2.0,
            .up => std.math.pi / 2.0,
        };
    }
    if (self.talks_in == 0) {
        self.spoken +%= 1;
        self.talks_in = ring_din.joins(scene, self.spoken);
    }
    const stage = fight_form_wolf_ring.stage_at(tick, gain);
    if (stage > self.stage) {
        self.stage = stage;
        self.near = @max(self.near, stage);
        ring_din.closes(scene, stage);
        shake(scene, 2 + 2 * @as(usize, stage));
        const him = fixed.to_float(player.feet_middle());
        self.sheds_from(scene, him, 12, 0, 3 + @as(usize, stage));
    }
    const run_in = fight_form_wolf_ring.join_run_in;
    const spot = if (tick < run_in) in: {
        const share = @as(f32, @floatFromInt(tick + 1)) / run_in;
        break :in self.left_at + (self.on_oval(self.his_arc, 1) - self.left_at) *
            @as(@Vector(2, f32), @splat(share));
    } else on: {
        const fast = (4.6 + 0.9 * @as(f64, @floatFromInt(self.stage))) / 2;
        self.his_arc += fast / self.half[0] * 1.2;
        break :on self.on_oval(self.his_arc, 1);
    };
    self.goes_to(scene, spot);
    if (tick % 10 == 0) self.kicks(scene, 1);
    self.herds(scene, tick);
}

// he runs to `spot` as far as a tick lets him, his way turns him
fn goes_to(_: *Ring, scene: Scene, spot: @Vector(2, f32)) void {
    const player = scene.player;
    const way = spot - fixed.to_float(player.feet_middle());
    const far = Hound.length(way);
    const share: @Vector(2, f32) = @splat(if (far > his_most) his_most / far else 1);
    player.move_by(fixed.from_floats(way * share), scene.solid);
    if (far < 0.4) return;
    player.dir = if (@abs(way[0]) * 0.8 >= @abs(way[1]))
        (if (way[0] > 0) .right else .left)
    else
        (if (way[1] > 0) .down else .up);
}
const his_most = 5;

// nobody gets out: the small ones back into one another in the middle, big ones are torn at
fn herds(self: *Ring, scene: Scene, tick: u32) void {
    var in: usize = 0;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const at = ground(scene, i);
        if (self.rim(at) > 1.05) continue;
        if (scene.mobs.row(i).heft != .small) {
            if (tick % 26 != 10 or self.spared[i] > 0) continue;
            const nth = self.closest(at, spring_px) orelse continue;
            self.spared[i] = spares_big;
            const past: f32 = if (self.pack[nth].at[0] < at[0]) 26 else -26;
            self.pack[nth].spring(i, at, .{ at[0] + past, at[1] + 6 });
            continue;
        }
        const heaps = [_]@Vector(2, f32){
            .{ 0, -7 }, .{ 15, 7 }, .{ -15, 4 }, .{ 9, -14 }, .{ -9, 14 },
        };
        const to = self.middle + heaps[in % heaps.len];
        in += 1;
        const far = Hound.length(to - at);
        const share = 0.026 * @as(f32, @floatFromInt(1 + @as(u8, self.stage)));
        const most = fixed.from_float(far * share);
        foe.hold(scene, i, fixed.from_floats(to - over_feet(scene, i)), most);
    }
}

// clean through the middle, claws through all in his way
fn breaks(self: *Ring, scene: Scene, tick: u32) void {
    const player = scene.player;
    const him = fixed.to_float(player.feet_middle());
    if (tick == 0) {
        const way = self.middle - him;
        player.dir = if (@abs(way[0]) * 0.6 >= @abs(way[1]))
            (if (way[0] > 0) .right else .left)
        else
            (if (way[1] > 0) .down else .up);
        self.left_at = him;
        self.goes_along(scene);
        self.kicks(scene, 6);
    }
    if (tick == 8) ring_din.say(scene, "breaks");
    // he starts on the oval: his way bends into its middle
    if (tick >= 8 and tick < 26) {
        const by = (self.middle - self.left_at) * @as(@Vector(2, f32), @splat(1.0 / 18.0)) *
            @as(@Vector(2, f32), if (player.dir.way()[0] != 0) .{ 0, 1 } else .{ 1, 0 });
        player.move_by(fixed.from_floats(by), scene.solid);
    }
    if (tick == 26) {
        self.near = 0;
        self.kicks(scene, 6);
        shake(scene, 8 + 2 * @as(usize, self.level));
        self.sheds_from(scene, him, 10, 0, 2 + @as(usize, self.stage));
    }
}

// a move of his is over, or cut short
fn ends(self: *Ring, context: Context, move: combat.Move) void {
    const player = context.scene.player;
    const act = fight_form_wolf_ring.act_of(move) orelse return;
    const now = acting(player);
    switch (act) {
        .shoves => if (now != .flings) self.flings(context),
        .barks => if (now != .joins) {
            self.near = 0;
        },
        .joins => if (now != .breaks) {
            self.stage = 0;
        },
        .breaks => {
            self.stage = 0;
            self.near = 0;
        },
        .flings => {},
    }
}

fn foes_step(self: *Ring, context: Context) void {
    const scene = context.scene;
    for (0..scene.mobs.n) |i| {
        self.reels[i] -|= 1;
        self.spared[i] -|= 1;
        self.flights[i].step(scene, context.knocks, i);
        const left = &self.bitten.left[i];
        if (left.* == 0) continue;
        left.* = if (scene.mobs.alive(i)) left.* - 1 else 0;
        const hound = &self.pack[self.biter[i]];
        self.bitten.goal[i] = fixed.from_floats(hound.at);
    }
}

// now one of them says something, now another
fn talks(self: *Ring, scene: Scene) void {
    if (self.talks_in > 0) {
        self.talks_in -= 1;
        return;
    }
    if (acting(scene.player) == .joins) return;
    self.spoken +%= 1;
    const nth = switch (self.count()) {
        1 => 0,
        3 => self.spoken % 3,
        else => self.spoken * 3 % 7,
    };
    self.talks_in = ring_din.mutters(scene, self.spoken, self.pack[nth].at, self.circles);
}

// his paws throw the ground up behind him
fn kicks(_: *const Ring, scene: Scene, most: usize) void {
    const player = scene.player;
    const back = fixed.angle_of(-player.dir.way());
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.wetness,
        player.feet_middle(),
        back,
        0.6,
        most,
    );
    if (most < 5 or scene.wetness.is_water(fixed.px(player.feet_middle()))) return;
    scene.parts.spray(.dust, player.feet_middle(), 1, most, back, 0.7, 1.1, 0.5);
}

// px in the world as it is seen, the last one over the ground
fn marked(player: *const Player, which: wolf_pack.Mark) [3]f32 {
    const spot = player_form_wolf.shown(player).look().mark(which);
    const feet = fixed.to_float(player.feet_middle());
    const x: f32 = @floatFromInt(spot[0]);
    const up: f32 = @floatFromInt(-@as(i32, spot[1]));
    return .{ feet[0] + if (player_form_wolf.mirrored(player)) -x else x, feet[1], up };
}

fn ground(scene: Scene, i: usize) @Vector(2, f32) {
    return fixed.to_float(.{ scene.mobs.middle(i)[0], scene.mobs.foot_y(i) });
}

// from its middle down to its feet
fn over_feet(scene: Scene, i: usize) @Vector(2, f32) {
    return .{ 0, fixed.float_of(scene.mobs.foot_y(i) - scene.mobs.middle(i)[1]) };
}

fn within(box: [4]i32, at: @Vector(2, i32)) bool {
    return at[0] >= box[0] and at[0] < box[0] + box[2] and
        at[1] >= box[1] and at[1] < box[1] + box[3];
}

fn shake(scene: Scene, amount: usize) void {
    scene.juice.shake = @max(scene.juice.shake, @as(u8, @intCast(amount)));
}

/// px mob i is off the ground
pub fn height(self: *const Ring, i: usize) f32 {
    return self.flights[i].height();
}

test {
    _ = @import("test_ring.zig");
}
