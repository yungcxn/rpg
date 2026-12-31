//! The Nails in the run: the box behind him, whom its arms strike, who is in it, who is thrown out

const Casket = @This();

// it was on his chain since the last reset: only then anything here can be live
awake: bool = false,
beat: Beat = .{},
/// it stands where he is
held: bool = false,
chest: Chest = .{},
hands: [nailed_box.arms_most]Hand = @splat(.{}),
does: Does = .waits,
/// ticks it has done so
ticks: u16 = 0,
/// whom each arm is out for, as many as `aimed`
aims: [nailed_box.arms_most]Aim = @splat(.nobody),
aimed: u8 = 0,
/// who is in its first hand, hauled up to it or between its teeth
has: ?u8 = null,
/// bites left of the tap, bites done
bites_left: u8 = 0,
bites_done: u8 = 0,
/// the key is held: the lid goes on
chews: bool = false,
/// how he hangs in its hand: degrees he is turned over, px he is off the ground, px off where
/// he stands
turned: f32 = 0,
lifted: f32 = 0,
apart: [2]f32 = .{ 0, 0 },
tosses: Tosses = .{},
nails: Nails = .{},
sods: Sods = .{},
din: CasketDin = .{},

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const foe = @import("foe.zig");
const fresh = @import("fresh.zig");
const Beat = @import("Beat.zig");
const Context = @import("Context.zig");
const Knocks = @import("Knocks.zig");
const Tosses = @import("Tosses.zig");
const Sods = @import("Gallows/Sods.zig");
const Chest = @import("Casket/Chest.zig");
const Hand = @import("Casket/Hand.zig");
pub const Nails = @import("Casket/Nails.zig");
const CasketDin = @import("Casket/Din.zig");
const Player = @import("../../Player.zig");
const Scene = @import("../Scene.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Status = @import("../../entity/Status.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_zombie_casket = @import("../../fight/form/zombie/casket.zig");
const player_form_zombie_casket = @import("../../player/form/zombie/casket.zig");
const number = @import("../../art/base/number.zig");
const nailed_box = @import("../../art/form/zombie/nailed_box.zig");
const fight_hit = @import("../fight/hit.zig");
const game_overworld = @import("../../overworld.zig");

const own_fight = fight_form_zombie_casket;

// the rule: agent/workfiles/art/zombie/game/jaws.py, a frame of it is two ticks
const Does = enum {
    waits,
    /// its arms are out for those he looks at
    reaches,
    /// one arm brings a small one in, the lid is at him, he is thrown out
    fetches,
    bites,
    spits,
    /// a big one is hauled up to it, the lid is at it
    hauls,
    gnaws,
    /// nobody left in it: the lid falls to
    shuts,
};

const Aim = union(enum) { nobody, mob: u8, dummy };

/// px he is torn away at most before it stands anew behind him
const jumps_px = 130;

pub fn reset(self: *Casket, context: Context) void {
    if (!self.awake) return;
    self.put_away();
    self.awake = false;
    fresh.put(&self.beat);
    fresh.put(&self.nails);
    fresh.put(&self.sods);
    self.tosses.clear();
    context.scene.player.zombie.casket = .{};
}

pub fn step(self: *Casket, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const his = player.form == .zombie and context.held == .casket;
    if (!self.awake and !his) return;
    self.awake = true;
    self.nails.step();
    self.sods.step();
    self.comes_down(scene);
    const news = self.beat.step(player, his);
    if (!his) return self.put_away();
    self.takes_up(scene);
    if (news.ended) |move| self.ended(player, move);
    if (news.runs) |span| for (span.from..span.until) |tick| {
        self.acts(player, span.move, @intCast(tick));
    };
    self.goes(context);
    self.slides(scene);
    self.arms_go(scene);
    self.lets_him_go(player);
}

/// he does nothing more: who was in it stands where he is
fn put_away(self: *Casket) void {
    if (!self.held) return;
    self.held = false;
    self.din = .{};
    self.drops();
    for (&self.hands) |*hand| hand.is_in();
    self.begins(.waits);
}

fn drops(self: *Casket) void {
    self.has = null;
    self.chest.away = 0;
    self.turned = 0;
    self.lifted = 0;
    self.apart = .{ 0, 0 };
}

fn begins(self: *Casket, does: Does) void {
    self.does = does;
    self.ticks = 0;
}

fn gain_of(player: *const Player) u2 {
    return player_form_zombie_casket.level_of(player) - 1;
}

fn feet_of(player: *const Player) [2]f64 {
    const at = fixed.to_float(player.feet_middle());
    return .{ at[0], at[1] };
}

fn its_feet(scene: Scene, i: usize) [2]f64 {
    const at = fixed.to_float(scene.mobs.feet(i));
    return .{ at[0], at[1] };
}

fn narrow(at: [2]f64) @Vector(2, i32) {
    return fixed.from_floats(.{ @floatCast(at[0]), @floatCast(at[1]) });
}

fn way_of(player: *const Player) [2]f64 {
    const way = player.dir.way();
    return .{ @floatFromInt(way[0]), @floatFromInt(way[1]) };
}

/// px up to the middle of mob i
fn middle_up(scene: Scene, i: usize) f64 {
    return scene.mobs.size_px(i) * 0.4;
}

// it is on his chain from this tick on, or he was torn away from it
fn takes_up(self: *Casket, scene: Scene) void {
    const player = scene.player;
    const him = feet_of(player);
    const level = player_form_zombie_casket.level_of(player);
    const own = &player.zombie.casket;
    own.since_pulled +|= 1;
    const at = self.chest.at;
    const torn = trig.hypot(at[0] - him[0], at[1] - him[1]) > jumps_px;
    if (self.held and !torn and self.chest.stands.level == level) return;
    self.put_away();
    self.held = true;
    self.chest.put(level, him, player.dir, scene.solid);
}

// he gives its chain a pull: all he does with it
fn pulls(player: *Player) void {
    player.zombie.casket.since_pulled = 0;
}

fn acts(self: *Casket, player: *Player, move: combat.Move, tick: u32) void {
    const act = own_fight.act_of(move) orelse return;
    self.chews = act == .chews;
    if (tick != 0) return;
    switch (act) {
        .reaches, .takes => {
            pulls(player);
            // who it still had is out already, or falls out now
            self.drops();
            self.aimed = 0;
            self.begins(if (act == .reaches) .reaches else .fetches);
        },
        .chews => {},
        .spits => {
            pulls(player);
            self.throws_now();
        },
    }
}

// cut short by a dash or a blow: it gives up whom it has, by itself
fn ended(self: *Casket, player: *const Player, move: combat.Move) void {
    const act = own_fight.act_of(move) orelse return;
    self.chews = false;
    const next = if (player.mode == .attack) own_fight.act_of(player.move) else null;
    const goes_on = next == .chews or next == .spits;
    switch (act) {
        .takes, .chews => if (!goes_on) self.throws_now(),
        .reaches, .spits => {},
    }
}

fn throws_now(self: *Casket) void {
    switch (self.does) {
        .bites => self.begins(.spits),
        .fetches => {
            self.drops();
            self.homes();
            self.shuts_empty();
        },
        .waits, .reaches, .spits, .hauls, .gnaws, .shuts => {},
    }
}

fn shuts_empty(self: *Casket) void {
    self.begins(.shuts);
    self.chest.opens(0, own_fight.spit.ticks - own_fight.spit.lid_falls, .into);
}

fn homes(self: *Casket) void {
    for (&self.hands) |*hand| hand.goes_home(own_fight.reach.home_ticks);
}

// with nothing left to do his hands are free, a held key holds on to nobody
fn lets_him_go(self: *const Casket, player: *Player) void {
    if (player.mode != .attack) return;
    const over = switch (own_fight.act_of(player.move) orelse return) {
        .takes => self.does == .waits,
        .chews => self.has == null,
        .reaches, .spits => false,
    };
    if (over) player.set_mode(.idle);
}

fn goes(self: *Casket, context: Context) void {
    const tick = self.ticks;
    self.ticks +|= 1;
    switch (self.does) {
        .waits => {},
        .reaches => self.reaches(context, tick),
        .fetches => self.fetches(context, tick),
        .bites => self.bites(context, tick),
        .spits => self.spits(context, tick),
        .hauls => self.hauls(context, tick),
        .gnaws => self.gnaws(context, tick),
        .shuts => self.shuts(context, tick),
    }
}

fn shuts(self: *Casket, context: Context, tick: u32) void {
    if (tick < own_fight.spit.ticks - own_fight.spit.lid_falls) return;
    const scene = context.scene;
    self.claps(scene, 0.8);
    CasketDin.shuts(scene);
    self.begins(.waits);
}

/// the lid falls to
fn claps(self: *Casket, scene: Scene, hard: f64) void {
    self.chest.claps(hard);
    const at = narrow(self.chest.at);
    const up: f32 = @floatCast(nailed_box.tall[self.chest.stands.level - 1] * 0.5);
    const count: usize = @intFromFloat(@round(4 * hard));
    scene.parts.burst(.dust, at, 1, 3, 0.9, 0.3);
    scene.parts.burst(.rust_flake, at, up, count, 1, 1);
    scene.juice.shake = @max(scene.juice.shake, @as(u8, @intFromFloat(@round(2 * hard))));
}

/// the ground he looks at, so far
const Cone = struct {
    him: [2]f64,
    way: [2]f64,
    far: f64,

    fn of(player: *const Player) Cone {
        // they lay hold of who stands a hand off
        const short_of = 6;
        return .{
            .him = feet_of(player),
            .way = way_of(player),
            .far = nailed_box.reach[gain_of(player)] - short_of,
        };
    }

    fn has(cone: Cone, at: [2]f64) bool {
        const x = at[0] - cone.him[0];
        const y = at[1] - cone.him[1];
        const along = x * cone.way[0] + y * cone.way[1];
        const across = @abs(x * cone.way[1]) + @abs(y * cone.way[0]);
        return along > 0 and along <= cone.far and across <= along * 0.8 + 8;
    }

    // a pot is met where who stands on its place would be
    fn meets(cone: Cone, ground: [2]f32) bool {
        const wider: Cone = .{ .him = cone.him, .way = cone.way, .far = cone.far + 8 };
        return wider.has(.{ ground[0], ground[1] });
    }
};

fn far_from(him: [2]f64, at: [2]f64) f64 {
    return trig.hypot(at[0] - him[0], at[1] - him[1]);
}

const dummy_at = Dummy.feet(game_overworld.built.dummy);

fn aim_at(scene: Scene, aim: Aim) ?[2]f64 {
    switch (aim) {
        .nobody => return null,
        .dummy => {
            const at = fixed.to_float(dummy_at);
            return .{ at[0], at[1] };
        },
        .mob => |i| return if (scene.mobs.alive(i)) its_feet(scene, i) else null,
    }
}

// the nearest he looks at, one an arm; the highest arm gets the farthest up: so none cross
fn takes_aim(self: *Casket, scene: Scene) void {
    const player = scene.player;
    const cone: Cone = .of(player);
    const most = nailed_box.arms[gain_of(player)];
    var fars: [nailed_box.arms_most]f64 = undefined;
    self.aimed = 0;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        self.adds(&fars, most, .{ .mob = @intCast(i) }, cone, its_feet(scene, i));
    }
    self.adds(&fars, most, .dummy, cone, aim_at(scene, .dummy).?);

    var keys: [nailed_box.arms_most]f64 = undefined;
    const aims = self.aims[0..self.aimed];
    for (aims, 0..) |aim, nth| {
        const at = aim_at(scene, aim).?;
        const key = switch (player.dir) {
            .right, .left => (at[1] - cone.him[1]) /
                @max(12, @abs(at[0] - self.chest.at[0])),
            .up, .down => at[0] - self.chest.at[0],
        };
        var place = nth;
        while (place > 0 and keys[place - 1] > key) : (place -= 1) {
            keys[place] = keys[place - 1];
            aims[place] = aims[place - 1];
        }
        keys[place] = key;
        aims[place] = aim;
    }
}

// kept in the order they are off him, no more than there are arms
fn adds(
    self: *Casket,
    fars: *[nailed_box.arms_most]f64,
    most: u8,
    aim: Aim,
    cone: Cone,
    at: [2]f64,
) void {
    if (!cone.has(at)) return;
    const far = far_from(cone.him, at);
    var place: usize = self.aimed;
    while (place > 0 and fars[place - 1] > far) place -= 1;
    if (place >= most) return;
    const last = @min(self.aimed, most - 1);
    var nth: usize = last;
    while (nth > place) : (nth -= 1) {
        fars[nth] = fars[nth - 1];
        self.aims[nth] = self.aims[nth - 1];
    }
    fars[place] = far;
    self.aims[place] = aim;
    self.aimed = last + 1;
}

/// where a hand takes hold of whom it is out for
fn grips_at(self: *const Casket, scene: Scene, aim: Aim) ?[2]f64 {
    const at = aim_at(scene, aim) orelse return null;
    const beside: f64 = if (at[0] > self.chest.at[0]) -3 else 3;
    const up = switch (aim) {
        .mob => |i| middle_up(scene, i),
        .dummy, .nobody => 9,
    };
    return .{ at[0] + beside, at[1] - up - 1 };
}

// light: a hand for each of the nearest; with nobody there one feels about ahead
fn reaches(self: *Casket, context: Context, tick: u32) void {
    const scene = context.scene;
    const own = own_fight.reach;
    const player = scene.player;
    if (tick == 0) {
        self.chest.opens(44, 10, .both);
        CasketDin.opens(scene);
    }
    if (tick == own.arms_out) {
        self.takes_aim(scene);
        self.sends_out(scene);
        CasketDin.reaches(scene);
    }
    if (tick < own.arms_out) return;
    if (tick == own.strikes_from) {
        const cone: Cone = .of(player);
        fight_hit.hit_objects_where(scene, .light, cone, Cone.meets);
    }
    for (self.aims[0..self.aimed], 0..) |aim, nth| {
        const from = own.strikes_from + own.strikes_apart * nth;
        if (tick < from or tick >= from + own.strike_ticks) continue;
        const hand = &self.hands[nth];
        if (tick == from) {
            hand.reaches(hand.tip, .{ .ticks = own.strike_ticks, .ease = .into, .open = 0.9 });
        }
        if (self.grips_at(scene, aim)) |at| hand.to = at;
        if (tick + 1 == from + own.strike_ticks) self.strikes(context, nth);
    }
    const home = own.strikes_from + own.stays + own.strikes_apart * (@as(u32, self.aimed) + 1);
    if (tick == home) self.homes();
    if (tick == home + own.lid_falls) self.chest.opens(0, own.lid_ticks, .into);
    if (tick < home + own.lid_falls + own.lid_ticks) return;
    self.claps(scene, 0.7);
    CasketDin.shuts(scene);
    self.begins(.waits);
}

fn sends_out(self: *Casket, scene: Scene) void {
    const player = scene.player;
    const chest = &self.chest;
    const tall = nailed_box.tall[chest.stands.level - 1];
    for (self.aims[0..self.aimed], 0..) |aim, nth| {
        const at = aim_at(scene, aim) orelse chest.at;
        const own: f64 = @floatFromInt(nth);
        const hand = &self.hands[nth];
        hand.comes_out(chest.mouth(nth), .up);
        hand.reaches(.{
            number.mix(chest.at[0], at[0], 0.3 + 0.05 * own),
            chest.at[1] - tall - 12 + 8 * own,
        }, .{ .ticks = 8, .ease = .out, .open = 1 });
    }
    if (self.aimed > 0) return;
    const him = feet_of(player);
    const off: [2]f64 = switch (player.dir) {
        .right => .{ 34, -4 },
        .left => .{ -34, -4 },
        .down => .{ -12, 20 },
        .up => .{ 0, -34 },
    };
    self.hands[0].comes_out(chest.mouth(0), .up);
    self.hands[0].reaches(
        .{ him[0] + off[0], him[1] + off[1] },
        .{ .ticks = 12, .ease = .both, .open = 1 },
    );
}

// four nails go through whom it is out for, if he is still there
fn strikes(self: *Casket, context: Context, nth: usize) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const harm = own_fight.arm_damage(gain);
    const at = aim_at(scene, self.aims[nth]) orelse return;
    const him = feet_of(player);
    const slips_away = 16;
    if (far_from(him, at) > nailed_box.reach[gain] + slips_away) return;
    self.hands[nth].open = 0.2;
    const left = at[0] < him[0];
    switch (self.aims[nth]) {
        .nobody => {},
        .dummy => fight_hit.hit_dummy(scene, if (left) -1 else 1, harm, .light),
        .mob => |i| {
            if (!fight_hit.hit_mob(scene, i, .light, harm, 1, narrow(him), null)) return;
            if (scene.mobs.alive(i) and foe.light(scene.mobs, i)) {
                const out = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
                // no further than a step: he is thrown into nobody
                const speed = Mobs.push_for(8 * fixed.one);
                _ = scene.mobs.hurl(i, fixed.scale(out, speed));
            }
        },
    }
    const up = switch (self.aims[nth]) {
        .mob => |i| middle_up(scene, i),
        .dummy, .nobody => 9,
    };
    self.nails.put(at, up + 2, left, gain + 1);
    CasketDin.claws(scene, nth);
    scene.juice.shake = @max(scene.juice.shake, 2);
}

// heavy: whom the hand goes for: the nearest it can lift, else the nearest at all
fn prey(scene: Scene) Aim {
    const cone: Cone = .of(scene.player);
    var best: Aim = .nobody;
    var least = std.math.inf(f64);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        const at = its_feet(scene, i);
        if (!cone.has(at)) continue;
        const heavier: f64 = if (can_lift(scene, i)) 0 else 1000;
        const far = far_from(cone.him, at) + heavier;
        if (far >= least) continue;
        least = far;
        best = .{ .mob = @intCast(i) };
    }
    if (best == .nobody and cone.has(aim_at(scene, .dummy).?)) return .dummy;
    return best;
}

fn can_lift(scene: Scene, i: usize) bool {
    return foe.light(scene.mobs, i) and !foe.slips(scene.mobs, i);
}

fn fetches(self: *Casket, context: Context, tick: u32) void {
    const scene = context.scene;
    const own = own_fight.fetch;
    const chest = &self.chest;
    const hand = &self.hands[0];
    if (tick == 0) {
        chest.opens(66, 10, .both);
        CasketDin.opens(scene);
    }
    if (tick == own.arm_out) {
        CasketDin.reaches(scene);
        const aim = prey(scene);
        self.aims[0] = aim;
        self.aimed = if (aim == .nobody) 0 else 1;
        const big = switch (aim) {
            .mob => |i| !can_lift(scene, i),
            .dummy, .nobody => false,
        };
        if (big) {
            self.has = aim.mob;
            self.begins(.hauls);
            // the lid is open as wide, the arm goes out on this tick
            self.ticks = own_fight.grab.arm_out;
            return;
        }
        const away: f64 = if (scene.player.dir == .left) -1 else 1;
        const at = aim_at(scene, aim) orelse
            [2]f64{ chest.at[0] + 34 * away, chest.at[1] };
        hand.comes_out(chest.mouth(0), if (scene.player.dir == .down) .left else .up);
        const tall = nailed_box.tall[chest.stands.level - 1];
        hand.reaches(
            .{ number.mix(chest.at[0], at[0], 0.4), chest.at[1] - tall - 10 },
            .{ .ticks = 8, .ease = .out, .open = 1 },
        );
    }
    if (tick == own.goes_at_him) {
        if (self.aimed == 0) return self.finds_nobody();
        hand.reaches(hand.tip, .{ .ticks = 6, .ease = .into, .open = 1 });
    }
    if (tick >= own.goes_at_him and tick < own.has_him) {
        const at = aim_at(scene, self.aims[0]) orelse return self.finds_nobody();
        const up = switch (self.aims[0]) {
            .mob => |i| middle_up(scene, i),
            .dummy, .nobody => 9,
        };
        hand.to = .{ at[0], at[1] - up - 3 };
    }
    if (tick == own.has_him) return self.lays_hold(context);
    if (tick < own.has_him) return;
    self.brings_in(scene, tick);
    if (tick + 1 < own.in or self.has == null) return;
    hand.is_in();
    CasketDin.is_in(scene);
    self.lifted = 0;
    self.turned = 0;
    self.bites_left = own_fight.bites[gain_of(scene.player)];
    self.bites_done = 0;
    self.begins(.bites);
}

fn finds_nobody(self: *Casket) void {
    self.drops();
    self.homes();
    self.shuts_empty();
}

fn lays_hold(self: *Casket, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const cone: Cone = .of(player);
    fight_hit.hit_objects_where(scene, .heavy, cone, Cone.meets);
    self.hands[0].open = 0.1;
    switch (self.aims[0]) {
        .nobody => return self.finds_nobody(),
        // nailed to its post: the hand tears at it
        .dummy => {
            const left = fixed.to_float(dummy_at)[0] < feet_of(player)[0];
            const harm = own_fight.bite_damage(gain) * own_fight.bites[gain];
            fight_hit.hit_dummy(scene, if (left) -1 else 1, harm, .heavy);
            CasketDin.grips(scene);
            return self.finds_nobody();
        },
        .mob => |i| {
            const far = far_from(cone.him, its_feet(scene, i));
            const slips_away = 16;
            const gone = far > nailed_box.reach[gain] + slips_away;
            if (gone or !can_lift(scene, i) or !foe.takes(scene, i)) return self.finds_nobody();
            self.has = i;
            // where the way in begins
            self.hands[0].from = self.hands[0].tip;
            scene.juice.shake = @max(scene.juice.shake, 2);
            CasketDin.grips(scene);
        },
    }
}

// from the front it goes round him, on the side of the box
fn brings_in(self: *Casket, scene: Scene, tick: u32) void {
    const own = own_fight.fetch;
    const i = self.has orelse return;
    const player = scene.player;
    const hand = &self.hands[0];
    const him = feet_of(player);
    if (!holds(scene, i)) return self.finds_nobody();
    if (tick < own.pulls) return;
    const ticks = own.in - own.pulls;
    const level: f64 = @floatFromInt(self.chest.stands.level);
    const from_front = player.dir == .down;
    const round_him = 10;
    if (tick == own.pulls) {
        CasketDin.draws(scene);
        self.chest.away = 13 + 2 * level;
        const way: Hand.Way = .{
            .ticks = if (from_front) round_him else ticks,
            .ease = .into,
            .open = 0.1,
        };
        hand.reaches(hand.tip, way);
    }
    const inside = self.chest.mouth(2);
    const gone = tick - own.pulls;
    if (from_front and gone == round_him) {
        hand.reaches(hand.tip, .{ .ticks = ticks - round_him, .ease = .line, .open = 0.1 });
    }
    hand.to = if (from_front and gone < round_him)
        .{ him[0] - 24, him[1] - 16 }
    else
        .{ inside[0], inside[1] - 6 };
    const share = @as(f64, @floatFromInt(gone + 1)) / @as(f64, @floatFromInt(ticks));
    const side: f64 = if (player.dir == .left) -1 else 1;
    self.turned = @floatCast(-24 * side * share);
}

/// a hand that has mob i keeps it from everything it wants; false: it is dead or tore loose
fn holds(scene: Scene, i: usize) bool {
    if (!scene.mobs.alive(i)) return false;
    foe.hold(scene, i, scene.mobs.middle(i), 0);
    foe.wind(scene, i, 2);
    return foe.gripped(scene.mobs, i);
}

// mob i as near to `to`, where its feet are wanted, as a tick lets it
fn brings(scene: Scene, i: usize, to: [2]f64, step_px: f64) void {
    const at = its_feet(scene, i);
    const off = [2]f64{ to[0] - at[0], to[1] - at[1] };
    const far = trig.hypot(off[0], off[1]);
    if (far == 0) return;
    const share = @min(1, step_px / far);
    scene.mobs.move(i, narrow(.{ off[0] * share, off[1] * share }), scene.solid);
}

/// where who is in it stands, as if it were not there
fn inside_at(self: *const Casket) [2]f64 {
    const before: f64 = if (self.chest.stands.behind) -1 else 1;
    return .{ self.chest.at[0], self.chest.at[1] + before };
}

fn bites(self: *Casket, context: Context, tick: u32) void {
    const scene = context.scene;
    const own = own_fight.bite;
    const i = self.has orelse return self.shuts_empty();
    if (!holds(scene, i)) {
        self.drops();
        return self.shuts_empty();
    }
    if (tick == 0) self.chest.opens(12, own.shuts, .into);
    if (tick == own.shuts) {
        self.shuts_on(scene, i, .light);
        if (self.has == null) return self.shuts_empty();
    }
    if (tick == own.opens) self.chest.opens(48, 8, .out);
    if (tick + 1 < own.ticks) return;
    self.bites_left -|= 1;
    self.bites_done +|= 1;
    if (self.chews or self.bites_left > 0) return self.begins(.bites);
    self.begins(.spits);
}

// each time it falls to is a blow, held on they get harder
fn shuts_on(self: *Casket, scene: Scene, i: u8, weight: combat.Weight) void {
    const level: usize = self.chest.stands.level;
    const harder = @min(0.6, 0.12 * @as(f64, @floatFromInt(self.bites_done)));
    self.claps(scene, if (self.chews) 1.1 + harder else 1.1);
    CasketDin.bites(scene, self.bites_done);
    const at = narrow(self.chest.at);
    const up: f32 = @floatCast(nailed_box.tall[level - 1] * 0.5);
    scene.parts.burst(.spark, at, up, 5 + level, 2.2, 1.6);
    const harm = own_fight.bite_damage(level - 1);
    // it is seen where his teeth are, half way up
    const teeth = at - @Vector(2, i32){ 0, fixed.from_float(up) };
    _ = fight_hit.hit_mob(scene, i, weight, harm, 2, teeth, null);
    if (scene.mobs.alive(i)) return;
    self.drops();
}

// out ahead of him, stiff with fear; from the front over his shoulder
fn spits(self: *Casket, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const own = own_fight.spit;
    if (tick == 0) self.chest.opens(74, 6, .out);
    if (tick < own.out) {
        const i = self.has orelse return;
        if (!holds(scene, i)) self.drops();
        return;
    }
    if (tick == own.out) {
        // out of the tap he pulls once more
        if (player.mode == .attack and own_fight.act_of(player.move) == .takes) pulls(player);
        if (self.has) |i| self.throws_out(context, i);
        self.drops();
    }
    if (tick == own.lid_falls) self.chest.opens(0, own.ticks - own.lid_falls, .into);
    if (tick < own.ticks) return;
    self.claps(scene, 1);
    CasketDin.shuts(scene);
    self.begins(.waits);
}

/// px before him he comes down
const thrown_px = 52;

fn throws_out(self: *Casket, context: Context, i: u8) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = gain_of(player);
    const him = feet_of(player);
    const way = way_of(player);
    const from = its_feet(scene, i);
    const to = [2]f64{
        him[0] + way[0] * thrown_px,
        him[1] + way[1] * thrown_px * nailed_box.slant,
    };
    const off = [2]f64{ to[0] - from[0], to[1] - from[1] };
    self.tosses.fling(context, i, .{
        .way = fixed.unit_or(narrow(off), .{ fixed.one, 0 }),
        .px = @floatCast(trig.hypot(off[0], off[1])),
        .from = 14,
        .up = 14,
        .ticks = 26,
        .lies = null,
        .harm = Knocks.slam_harm(own_fight.bite_damage(gain)),
        .turns = .quick,
    });
    self.fears(scene, i, own_fight.fears[gain]);
    const at = narrow(self.chest.at);
    scene.parts.burst(.dust, at, 14, 6, 1.4, 0.8);
    if (gain > 0) scene.parts.burst(.gloom, at, 14, 4, 1, 0.8);
    CasketDin.spits(scene);
}

fn fears(_: *const Casket, scene: Scene, i: usize, stacks: u2) void {
    if (!scene.mobs.alive(i)) return;
    const most = Status.max_for(scene.mobs.kind[i], .fearshock);
    scene.statuses.shock(.mob(i), most, stacks);
}

/// px ahead of the box a big one is hauled up to
const before_lid = 24;
/// px a tick it is hauled at most, none where it stands on its own post
const hauls_px = 3.4;
/// ticks after it has a big one that it hauls at it
const draws_after = 4;

/// where it is hauled to
fn at_lid(self: *const Casket, player: *const Player) [2]f64 {
    const at = self.chest.at;
    const level: f64 = @floatFromInt(self.chest.stands.level);
    return switch (player.dir) {
        .right => .{ at[0] + before_lid, at[1] },
        .left => .{ at[0] - before_lid, at[1] },
        .down => .{ at[0], at[1] + 17 },
        .up => .{ at[0], at[1] - 5 - 5 * level },
    };
}

// too big to go in: the arm hauls it up to the box, he makes room for it
fn hauls(self: *Casket, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const own = own_fight.grab;
    const hand = &self.hands[0];
    const i = self.has orelse return self.finds_nobody();
    if (!scene.mobs.alive(i)) return self.finds_nobody();
    const way = way_of(player);
    const at = its_feet(scene, i);
    const grip = [2]f64{ at[0] - 6 * way[0], at[1] - middle_up(scene, i) - 4 };
    if (tick == own.arm_out) {
        hand.comes_out(self.chest.mouth(0), if (player.dir == .down) .left else .up);
        hand.reaches(grip, .{ .ticks = own.has_it - own.arm_out, .ease = .into, .open = 1 });
    }
    hand.to = grip;
    if (tick < own.has_it) return;
    if (tick == own.has_it) {
        const cone: Cone = .of(player);
        fight_hit.hit_objects_where(scene, .heavy, cone, Cone.meets);
        hand.open = 0.1;
        scene.juice.shake = @max(scene.juice.shake, 2);
        CasketDin.grips(scene);
    }
    if (tick == own.has_it + draws_after) CasketDin.draws(scene);
    foe.wind(scene, i, 2);
    if (!scene.mobs.rooted(i)) brings(scene, i, self.at_lid(player), hauls_px);
    if (tick % 4 == 0) scene.parts.burst(.clod, scene.mobs.feet(i), 1, 2, 0.9, 0.9);
    hand.tip = grip;
    const room = @as(f64, own_fight.makes_room) / (own.hauled - own.has_it);
    const aside: [2]f64 = switch (player.dir) {
        .right => .{ -room, room },
        .left => .{ room, room },
        .down => .{ 3.3 * room, 0 },
        .up => .{ room, 0 },
    };
    player.move_by(narrow(aside), scene.solid);
    if (tick + 1 < own.hauled) return;
    hand.goes_home(10);
    self.bites_left = own_fight.bites[gain_of(player)];
    self.bites_done = 0;
    self.begins(.gnaws);
}

fn gnaws(self: *Casket, context: Context, tick: u32) void {
    const scene = context.scene;
    const player = scene.player;
    const own = own_fight.grab;
    const i = self.has orelse return self.shuts_empty();
    if (!scene.mobs.alive(i)) {
        self.drops();
        return self.shuts_empty();
    }
    foe.wind(scene, i, 2);
    if (tick == 0) self.chest.opens(20, own_fight.bite.shuts, .into);
    if (tick == own_fight.bite.shuts) {
        self.shuts_on(scene, i, .light);
        if (self.has == null) return self.shuts_empty();
    }
    if (tick == own.bite_opens) self.chest.opens(56, 8, .out);
    if (tick + 1 < own.bite_ticks) return;
    self.bites_left -|= 1;
    self.bites_done +|= 1;
    if (self.bites_left > 0) return self.begins(.gnaws);
    const out = player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    context.knocks.hurl(scene, i, out, Mobs.push_for(26 * fixed.one), 0);
    self.fears(scene, i, 1);
    self.drops();
    self.shuts_empty();
}

fn slides(self: *Casket, scene: Scene) void {
    const player = scene.player;
    const chest = &self.chest;
    const before = chest.at;
    const far = chest.step(feet_of(player), player.dir, scene.solid);
    self.din.step(scene, far);
    if (self.has) |i| if (self.does == .bites or self.does == .spits) {
        const in_one = 40;
        if (scene.mobs.alive(i)) brings(scene, i, self.inside_at(), in_one);
    };
    if (far < 0.1) return;
    // sods and crumbs behind it, never a line
    const tears_every = 5;
    if (chest.slid - chest.torn >= tears_every) {
        chest.torn = chest.slid;
        const back = [2]f32{ @floatCast(before[0]), @floatCast(before[1] + 1) };
        const now = [2]f32{ @floatCast(chest.at[0]), @floatCast(chest.at[1] + 1) };
        self.sods.tears(back, now);
    }
    if (scene.tick % 8 == 0) scene.parts.burst(.dust, narrow(chest.at), 1, 1, 0.7, 0.3);
}

fn arms_go(self: *Casket, scene: Scene) void {
    for (&self.hands, 0..) |*hand, nth| {
        if (scene.tick % 2 == 0) hand.frame();
        hand.step(self.chest.mouth(nth));
    }
    const i = self.has orelse return;
    if (self.does != .fetches or !scene.mobs.alive(i)) return;
    // he goes where the hand goes, as fast as a body is let; the rest his picture makes up for
    const hand = &self.hands[0];
    const foot = self.inside_at()[1];
    const share = @as(f64, @floatFromInt(self.ticks -| own_fight.fetch.pulls)) /
        (own_fight.fetch.in - own_fight.fetch.pulls);
    const at = its_feet(scene, i);
    // his feet never run ahead of the hand that has him
    const hangs = hand.tip[1] + middle_up(scene, i) + 2;
    const to = [2]f64{ hand.tip[0], @max(hangs, number.mix(at[1], foot, @min(1, share))) };
    const quick = 12;
    brings(scene, i, to, quick);
    self.lifted = @floatCast(to[1] - hangs);
}

/// what no body keeps up with is made up for as he is drawn
pub fn after_mobs(self: *Casket, context: Context) void {
    self.apart = .{ 0, 0 };
    const i = self.has orelse return;
    const to = switch (self.does) {
        .fetches => [2]f64{ self.hands[0].tip[0], its_feet(context.scene, i)[1] },
        .bites, .spits => self.inside_at(),
        .waits, .reaches, .hauls, .gnaws, .shuts => return,
    };
    if (self.does == .fetches and self.ticks <= own_fight.fetch.pulls) return;
    const at = its_feet(context.scene, i);
    self.apart = .{ @floatCast(to[0] - at[0]), @floatCast(to[1] - at[1]) };
}

fn comes_down(self: *Casket, scene: Scene) void {
    var landed = self.tosses.step(scene).iterator(.{});
    while (landed.next()) |i| {
        scene.parts.burst(.dust, scene.mobs.feet(i), 1, 4, 1, 0.3);
        scene.juice.shake = @max(scene.juice.shake, 2);
    }
}

/// mob i is between the box and its lid
pub fn is_in(self: *const Casket, i: usize) bool {
    const in = self.does == .bites or self.does == .spits;
    return in and self.has != null and self.has.? == i;
}

/// px mob i is off the ground: in its hand or thrown out
pub fn height(self: *const Casket, i: usize, tick: u32) f32 {
    if (!self.awake) return 0;
    if (self.has) |had| if (had == i) return self.lifted;
    return self.tosses.height(i, tick);
}

/// px off from where mob i stands it is drawn
pub fn apart_of(self: *const Casket, i: usize) [2]f32 {
    const had = self.has orelse return .{ 0, 0 };
    return if (had == i) self.apart else .{ 0, 0 };
}

/// how far mob i is turned over in its hand, in turns
pub fn turn_of(self: *const Casket, i: usize) ?f32 {
    const had = self.has orelse return null;
    return if (had == i and self.does == .fetches) self.turned / 360 else null;
}

test {
    _ = Chest;
    _ = Hand;
    _ = Nails;
    _ = @import("test_casket.zig");
    _ = @import("test_casket_heard.zig");
}
