//! the pirate's cutlass and pistols in the run: his blade, the coin, the volley, the x on each foe

/// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
blade: Blade = .{},
/// the tick each hand last fired, 0 his sword hand, 1 the other; null: not in this press
fired_at: [2]?u32 = @splat(null),
/// degrees on the screen that hand's pistol is held to, 0 right, 90 down; null: as the marks say
aims: [2]?f32 = @splat(null),
swept: Swept = .{},
/// the silk off his hilt, from the second level on, stepped once a strip frame
silk: Silk = .{},
/// from his thumb until his first draw, or until it is struck away
flip: ?Flip = null,
/// from the known face until the blade is back in his hand
volley: ?Volley = null,
brands: Brands = .{},
marks: Litter = .{},
airs: Airs = .{},
tosses: Tosses = .{},
doomed: Doomed.List = @splat(.{}),
// a grave about to open
rim: ?ball_hits.Rim = null,
din: CutlassDin = .{},

// whom the running light has found, and what its blade met
press: two_hands.Press = .{},
// the move and tick acted on last: tells one begun anew and a tick his slowed body stood still
seen: ?Seen = null,
// the way he looked on the last tick, and when he last turned round on his heel
looked: ?SheetStrip.Dir = null,
turned_at: ?u32 = null,
// the coin was struck away, or he off the hilt: the blade is still to be pulled
owes_pull: bool = false,
// the swap key pressed while the blade is off his hand: he changes hats once he has it
swap_waits: bool = false,
swap_held: bool = false,

const Cutlass = @This();

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_cutlass = @import("../../fight/form/pirate/cutlass.zig");
const Player = @import("../../Player.zig");
const Blade = @import("Cutlass/Blade.zig");
const Swept = @import("Cutlass/Swept.zig");
const Flip = @import("Cutlass/Flip.zig");
const Volley = @import("Cutlass/Volley.zig");
const Brands = @import("Cutlass/Brands.zig");
const CutlassDin = @import("Cutlass/Din.zig");
const Litter = @import("Cutlass/Litter.zig");
const Airs = @import("Cutlass/Airs.zig");
const Tosses = @import("Tosses.zig");
const Doomed = @import("Doomed.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const BladeInHands = @import("Cutlass/BladeInHands.zig");
const two_hands = @import("Cutlass/two_hands.zig");
const coin_volley = @import("Cutlass/coin_volley.zig");
pub const ball_hits = @import("Cutlass/ball_hits.zig");
const cutlass_blade = @import("../../art/form/pirate/pistol/cutlass_blade.zig");
const firearm = @import("../../art/form/pirate/pistol/firearm.zig");
const living = @import("../../art/form/pirate/pistol/living.zig");
const Blaze = @import("../../art/form/pirate/pistol/Blaze.zig");
const Silk = @import("../../art/form/pirate/pistol/Silk.zig");

const Seen = struct { move: combat.Move, ticks: u32 };

/// a respawn or a change of worlds: nothing of it left over
pub fn reset(self: *Cutlass, context: Context) void {
    if (!self.awake) return;
    const scene = context.scene;
    self.put_away(scene);
    self.marks.end(scene.tick);
    self.airs.end(scene.tick);
    self.tosses.clear();
    Doomed.clear(&self.doomed);
    self.swept.count = 0;
    self.rim = null;
    self.din.hushes();
    self.awake = false;
}

pub fn step(self: *Cutlass, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const carries = player.form == .pirate and context.held == .cutlass and player.mode != .morph;
    if (!self.awake and !carries) return;
    self.din.step(scene);
    _ = self.tosses.step(scene);
    Doomed.step(&self.doomed, scene);
    ball_hits.shoves(self, context);
    if (carries) {
        if (self.looked) |was| if (player.dir == was.opposite()) {
            self.turned_at = scene.tick;
        };
        self.acts(context);
        self.looked = player.dir;
        self.hears_swap(scene);
        player.niche.cutlass.away = self.is_away();
        if (scene.tick % 2 == 0) self.sheds(scene);
    } else self.put_away(scene);
    self.awake = carries or self.lives(scene.tick);
}

// another hat, another form: blade, coin and volley are gone with him
fn put_away(self: *Cutlass, scene: Scene) void {
    if (self.volley) |*volley| for (volley.order[0..volley.count]) |i| {
        self.brands.of[i].hot_at = Brands.never;
    };
    self.volley = null;
    self.flip = null;
    self.blade = .{};
    self.fired_at = @splat(null);
    self.aims = @splat(null);
    self.silk.count = 0;
    self.press = .{};
    self.looked = null;
    self.seen = null;
    self.owes_pull = false;
    self.swap_waits = false;
    scene.player.niche.cutlass = .{};
}

// something of it is still seen, whatever he holds by now
fn lives(self: *const Cutlass, tick: u32) bool {
    if (Doomed.any(&self.doomed) or self.swept.since(tick) != null) return true;
    if (self.din.any_waits()) return true;
    for (&self.tosses.list) |*toss| if (toss.live) return true;
    return self.marks.any(tick) or self.airs.any(tick);
}

fn is_away(self: *const Cutlass) bool {
    return self.blade.where != .hand or self.flip != null or self.volley != null;
}

fn deed_of(player: *const Player) fight_form_pirate_cutlass.Deed {
    return if (player.mode == .attack) fight_form_pirate_cutlass.deeds.get(player.move) else .none;
}

fn acts(self: *Cutlass, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    if (self.volley != null and self.goes_on(scene)) return;
    var deed = deed_of(player);
    if (deed == .volley and self.volley == null) {
        // a change of worlds took it from him
        player.set_mode(.idle);
        deed = .none;
    }
    if (deed != .throw) self.breaks_off(scene, deed);
    if (deed_of(player) == .none) {
        self.seen = null;
        return;
    }
    const fresh = if (self.seen) |last| fresh: {
        if (last.move == player.move and last.ticks == player.mode_ticks) return self.stands();
        break :fresh last.move != player.move or player.mode_ticks < last.ticks;
    } else true;
    if (fresh) self.begins(scene);
    switch (deed_of(player)) {
        .none => return,
        .light1, .light2, .light3, .holds, .lets_go, .about => {
            if (self.ends_hold(scene)) return;
            two_hands.goes(self, context);
        },
        .throw => {
            two_hands.strides(scene);
            coin_volley.throws(self, scene);
        },
        .volley => coin_volley.volleys(self, context),
        .pull, .catches => {
            two_hands.strides(scene);
            coin_volley.takes_back(self, scene);
        },
    }
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
}

// slowed, his body stands still this tick: all that goes by its ticks waits with it
fn stands(self: *Cutlass) void {
    if (self.flip) |*flip| flip.thrown_at += 1;
    if (self.blade.where == .loose) self.blade.since += 1;
    if (self.volley) |*volley| {
        volley.since += 1;
        volley.due += 1;
        for (&volley.flying) |*slot| if (slot.*) |*ball| {
            ball.due += 1;
        };
    }
}

// true: a mob has him in its grip, the volley waits. torn out of it he shoots on
fn goes_on(self: *Cutlass, scene: Scene) bool {
    const player = scene.player;
    const volley = &self.volley.?;
    switch (volley.phase) {
        .draws, .shoots, .ends => {},
        .pulls, .catches => return false,
    }
    if (player.grip != null or player.ledge_hop != null) {
        self.stands();
        return true;
    }
    if (deed_of(player) == .volley) return false;
    player.set_mode(.attack);
    const move = if (volley.whirls)
        fight_form_pirate_cutlass.whirl
    else
        fight_form_pirate_cutlass.hip;
    player.follow(move);
    return false;
}

// he is out of the throw or off the hilt before the blade is in his hand
fn breaks_off(self: *Cutlass, scene: Scene, deed: fight_form_pirate_cutlass.Deed) void {
    const player = scene.player;
    if (deed == .volley or deed == .pull or deed == .catches) {
        self.owes_pull = false;
        return;
    }
    if (self.flip != null) {
        coin_volley.loses_coin(self, scene);
        self.owes_pull = true;
    }
    if (self.volley) |*volley| {
        // struck as he pulls he has to pull again
        self.owes_pull = volley.phase == .pulls;
        self.volley = null;
    }
    if (self.blade.where == .hand) return;
    const comes_along = !self.owes_pull or player.mode == .roll or player.mode == .swap;
    if (comes_along or self.blade.where == .loose) {
        self.blade = .{};
        self.owes_pull = false;
        return;
    }
    if (player.grip != null or player.flinching() or player.ledge_hop != null) return;
    player.set_mode(.attack);
    player.follow(fight_form_pirate_cutlass.pull);
    self.owes_pull = false;
}

fn begins(self: *Cutlass, scene: Scene) void {
    self.aims = if (self.volley == null) @splat(null) else self.aims;
    two_hands.begins(self, scene);
    switch (deed_of(scene.player)) {
        .light1, .light2, .light3, .about => self.din.says(scene, .press),
        .throw => self.din.says(scene, .ready),
        .none, .holds, .lets_go, .volley, .pull, .catches => {},
    }
}

// the held light ends between two cuts: let go, out of breath, or for another press
fn ends_hold(self: *Cutlass, scene: Scene) bool {
    const player = scene.player;
    if (player.move != fight_form_pirate_cutlass.holds) return false;
    const done = fight_form_pirate_cutlass.between_cuts(player.mode_ticks) orelse return false;
    const presses = player.buffered == .roll or player.buffered == .heavy;
    if (presses and scene.vitals.stamina > 0) {
        // the press is his own to take, on the next tick
        player.set_mode(.idle);
        self.seen = null;
        return true;
    }
    if (player.hold and scene.vitals.stamina > 0) return false;
    player.niche.cutlass.second = done == 2;
    player.follow(fight_form_pirate_cutlass.lets_go);
    self.seen = null;
    return true;
}

fn hears_swap(self: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const down = scene.held.contains(.swap);
    defer self.swap_held = down;
    // his own rules went first this tick and still saw it away
    if (self.is_away() or player.niche.cutlass.away) {
        self.swap_waits = self.swap_waits or (down and !self.swap_held);
    } else if (self.swap_waits and player.mode != .attack and player.mode != .roll) {
        self.swap_waits = false;
        player.swap_again = true;
    }
}

/// a place on the screen as the state keeps it: the ground under it, px over that
pub fn spot(hands: *const BladeInHands, at: [2]f64) Flip.Spot {
    return .{
        .at = .{ @floatCast(at[0]), @floatCast(hands.feet[1] - BladeInHands.soles_px) },
        .up = @floatCast(hands.feet[1] - at[1]),
    };
}

// once a strip frame: the silk goes with him, small things come off him and who burns
fn sheds(self: *Cutlass, scene: Scene) void {
    const player = scene.player;
    const frame = scene.tick / 2;
    self.burns(scene, frame);
    const hands = BladeInHands.of(player, self, scene.tick) orelse return;
    const level = player.gain + 1;
    const knot = Silk.tied(hands.hands[0], hands.feet[1], hands.left);
    self.silk.step(level, knot, hands.left, frame);
    switch (player.mode) {
        .idle, .walk, .run => {},
        .roll, .attack, .morph, .swap => return,
    }
    if (player.grip != null or player.flinching() or self.is_away()) return;
    for (std.enums.values(living.Kind)) |kind| {
        if (!living.due(kind, level, frame)) continue;
        const from: Flip.Spot = switch (kind) {
            .puff => self.mouth_of(&hands) orelse continue,
            .feather => end: {
                const end = self.silk.end();
                break :end spot(&hands, .{ end[0], hands.feet[1] - end[1] });
            },
            .ember, .ash => ahead: {
                const off: f64 = if (hands.left) -5 else 5;
                const hand = hands.hands[1];
                break :ahead spot(&hands, .{ hand[0] + off, hand[1] - 4 });
            },
            .coin => spot(&hands, if (hands.cutlass) |blade|
                cutlass_blade.point(blade, cutlass_blade.lengths[level - 1])
            else
                continue),
        };
        self.airs.leave(scene.tick, .{
            .kind = .{ .his = kind },
            .left = hands.left,
            .at = from.at,
            .up = from.up,
        });
    }
}

fn mouth_of(_: *const Cutlass, hands: *const BladeInHands) ?Flip.Spot {
    return if (hands.pistols[1]) |gun| spot(hands, firearm.mouth(gun)) else null;
}

fn burns(self: *Cutlass, scene: Scene, frame: u32) void {
    const mobs = scene.mobs;
    if (frame % Blaze.every != 0) return;
    for (self.brands.of[0..mobs.n], 0..) |*brand, i| {
        if (brand.kept_at == Brands.never or !mobs.alive(i) or mobs.asleep(i)) continue;
        if (!ball_hits.wears_x(scene, i)) continue;
        const at = ball_hits.spot_of(self, scene, i);
        self.airs.leave(scene.tick, .{ .kind = .ember, .at = at.at, .up = at.up });
    }
}

/// a mark of his in the world, `wait` ticks from now, at his level and along his look unless said
pub fn leaves(self: *Cutlass, scene: Scene, wait: u32, one: Litter.Mark) void {
    var left = one;
    left.level = scene.player.gain + 1;
    const own = switch (one.what) {
        .thrown, .plates => true,
        .dropped => |how| how == .struck,
        .bark, .bolt, .bite, .scar, .part, .spray, .split, .pay, .grave => false,
        .broken, .gold, .gust, .earth => false,
    };
    if (!own) left.look = scene.player.dir;
    self.marks.leave(scene.tick, wait, left);
}

test {
    _ = @import("test_cutlass.zig");
    _ = @import("test_cutlass_heard.zig");
    _ = @import("Cutlass/BladeInHands.zig");
}
