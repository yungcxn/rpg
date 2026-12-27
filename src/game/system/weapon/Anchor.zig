//! the pirate's anchor in the run: where it is, its chain, the ground it tears, whom it throws

// it was in his hands since the last reset: only then anything here can be live
awake: bool = false,
// it was his weapon on the last tick
carried: bool = false,
iron: Whereabouts = .{},
/// set while it is under the grass
dive: ?Dive = null,
/// the chain from his hand to the ring or the hump, a short one while it stands at his back; none
/// while it is not in his hands
rope: ?Rope = null,
/// links by his hands that are lit, three for each blow that lands or stage, and since when
lit: u2 = 0,
lit_at: u32 = 0,
/// what comes off it all the time, its puddle; none while it is not in his hands
shed: Drips = .{},
// a flag, not an optional: to empty one of 1.4 KB is a call
sheds: bool = false,
/// the big one its last blow met: it trembles for `shaken_frames` strip frames
shaken: ?Shaken = null,
track: Furrows = .{},
marks: Breaks = .{},
tosses: Tosses = .{},
doomed: Doomed.List = @splat(.{}),

/// what it is about, and for how many ticks already
phase: Phase = .back,
age: u32 = 0,
// where its ring truly is, whatever the bodies' marks make of it on the screen: field px, px over
// it, degrees on the field and up
ground: [2]f32 = .{ 0, 0 },
high: f32 = 0,
yaw: f32 = 0,
pitch: f32 = -90,
// the same as its phase began
from: Lies = .{},
// how it hung as the swing began
hung: fight_form_pirate_anchor.Held = .{ .yaw = 0, .pitch = -90, .chain = 3 },
// ticks it lies out there, ticks he stands
rest: u16 = 0,
stood: u16 = 0,
// px of chain he has out while he drags it
chain: f32 = 0,
// where it goes into the ground
sinks_to: [2]f32 = .{ 0, 0 },
// the stage it springs with
charged: u2 = 1,
// at the first level it comes home from a spring before it goes down again
owes_home: bool = false,
// the swap key pressed in a hold: he changes hats once it has sprung
swap_waits: bool = false,
swap_held: bool = false,
// px across the field a jerk has taken him along
pull: f32 = 0,
// whom the running press has met, whom its flukes bring along
press: impacts.Press = .{},
hooked: Mobs.Set = .empty,
// the wave the whirl of the third level ends in: its next break, where it left
wave: ?Wave = null,
seen: ?Seen = null,
// what `sight.zig` has shown last, for the way from there on
shown: Shown = .{},
// his sword hand: on the field, over it
fist_at: [2]f32 = .{ 0, 0 },
fist_up: f32 = 0,
furrow: ?Furrow = null,
din: AnchorDin = .{},

const Anchor = @This();

const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_anchor = @import("../../fight/form/pirate/anchor.zig");
const input_control = @import("../../input/control.zig");
const Player = @import("../../Player.zig");
const health = @import("../../player/health.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Whereabouts = @import("Anchor/Whereabouts.zig");
const Dive = @import("Anchor/Dive.zig");
const Furrows = @import("Anchor/Furrows.zig");
const Breaks = @import("Anchor/Breaks.zig");
const Frame = @import("Anchor/Frame.zig");
const Wave = @import("Anchor/Wave.zig");
const AnchorDin = @import("Anchor/Din.zig");
const impacts = @import("Anchor/impacts.zig");
const swim = @import("Anchor/swim.zig");
const leads = @import("Anchor/leads.zig");
const showing = @import("Anchor/showing.zig");
const strokes = @import("Anchor/strokes.zig");
const Tosses = @import("Tosses.zig");
const Doomed = @import("Doomed.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Drips = @import("../../art/form/pirate/anchor/Drips.zig");
const Rope = @import("../../art/form/pirate/anchor/Rope.zig");

const Swing = fight_form_pirate_anchor.Swing;
const Haul = fight_form_pirate_anchor.Haul;
const Over = fight_form_pirate_anchor.Over;
const End = fight_form_pirate_anchor.End;
const Home = fight_form_pirate_anchor.Home;
const Sink = fight_form_pirate_anchor.Sink;
const Spring = fight_form_pirate_anchor.Spring;
const Drive = fight_form_pirate_anchor.Drive;
const Whirl = fight_form_pirate_anchor.Whirl;

pub const Phase = enum {
    /// at his back
    back,
    /// out of his hands: the first and the third light, the whirl
    swings,
    /// pulled in over the grass, the second light
    hauled,
    /// let out of the whirl: it digs in or flies out
    flung,
    /// comes down where it was as he lost it
    falls,
    lies,
    /// over his hat back behind him
    home,
    /// up on its crown out of the tow
    stands,
    towed,
    /// over his shoulder, the first level's
    slung,
    /// lifted and thrust down
    sinks,
    under,
    /// let go, it swells
    spring,
    risen,
    /// given up under the grass: the hump goes down, it strikes nobody
    flat,
};

pub const Lies = struct { ground: [2]f32 = .{ 0, 0 }, high: f32 = 0, yaw: f32 = 0, pitch: f32 = 0 };
pub const Shown = struct {
    phase: Phase = .back,
    marked: bool = false,
    screen: [2]f32 = .{ 0, 0 },
    slip: [2]f32 = .{ 0, 0 },
    /// degrees about its shank it has yet to turn, hanging and lying
    spin: f32 = 0,
    roll: f64 = 0,
    since: u8 = 0,
};
/// `tick`: when it was struck
const Shaken = struct { mob: u8, tick: u32 };
pub const shaken_frames = 5;
const Seen = struct { move: combat.Move, ticks: u32 };
/// what it tears on one way: where the last rip ended, how many there are and their px
pub const Furrow = struct { to: [2]f32, run: u32 = 0, gone: u32 = 0 };

// ticks he stands before he sets it up out of the tow: a turn on his heel is none
const stands_after = 6;
const falls_ticks = 12;
/// farther from him it is another place he came to: it is with him there
const left_behind_px = 200;

/// a respawn or a change of worlds: nothing of it left over
pub fn reset(self: *Anchor, context: Context) void {
    if (!self.awake) return;
    self.track.clear();
    self.marks.clear();
    self.tosses.clear();
    Doomed.clear(&self.doomed);
    self.dive = null;
    self.wave = null;
    self.put_away();
    self.din = .{};
    self.awake = false;
    self.carried = false;
    context.scene.player.niche.anchor = .{};
}

pub fn step(self: *Anchor, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const carries = player.form == .pirate and context.held == .anchor and player.mode != .morph;
    if (!self.awake and !carries) return;
    if (carries and !self.carried and self.phase != .flat)
        leads.stands_back(self, scene, .of(player));
    self.carried = carries and self.phase != .flat;
    _ = self.tosses.step(scene);
    AnchorDin.breaks(scene, &self.doomed);
    Doomed.step(&self.doomed, scene);
    if (self.wave) |*wave| if (!wave.step(self, context)) {
        self.wave = null;
    };
    const lost = !carries or self.phase == .flat;
    if (lost) self.given_up(scene) else {
        self.hears_swap(scene);
        if (away(self, player)) self.comes_along(scene);
        self.decides(context);
        showing.takes_hand(self, player, .of(player));
        leads.goes(self, context, .of(player));
        strokes.strikes(self, context, .of(player));
        showing.step(self, scene, .of(player));
        strokes.breaks_ground(self, scene, .of(player));
        self.din.step(self, scene);
        self.age += 1;
    }
    self.din.after(scene);
    self.awake = carries or self.lives(scene.tick) or self.din.waits();
}

fn away(self: *const Anchor, player: *const Player) bool {
    const feet = fixed.px_float(player.feet_middle());
    const off = [2]f32{ self.ground[0] - feet[0], self.ground[1] - feet[1] };
    return @abs(off[0]) > left_behind_px or @abs(off[1]) > left_behind_px;
}

// out of the ground too, wherever that was
fn comes_along(self: *Anchor, scene: Scene) void {
    if (self.dive) |*dive| swim.let_off(scene, dive.riders);
    self.dive = null;
    leads.stands_back(self, scene, .of(scene.player));
}

// something of it is still seen, whatever he holds by now
fn lives(self: *const Anchor, tick: u32) bool {
    if (self.dive != null or self.wave != null or Doomed.any(&self.doomed)) return true;
    for (&self.tosses.list) |*toss| if (toss.live) return true;
    return self.track.any(tick) or self.marks.any(tick);
}

/// px foe i is off the ground by it: thrown, on the hump, tipped back
pub fn lift_of(self: *const Anchor, mobs: *const Mobs, i: usize, gain: usize, tick: u32) f32 {
    const thrown = self.tosses.height(i, tick);
    const dive = if (self.dive) |*one| one else return thrown;
    if (dive.tips == @as(u8, @intCast(i)))
        return 0.5 * @as(f32, @floatFromInt(@min(12, dive.tipping)));
    if (!dive.riders.isSet(i)) return thrown;
    return @max(thrown, swim.rides_up * dive.hump * swim.over(self, mobs, i, gain));
}

// another hat, another form: out of the ground it never comes again, the rest is gone with him
fn given_up(self: *Anchor, scene: Scene) void {
    scene.player.niche.anchor = .{};
    const dive = if (self.dive) |*one| one else return self.put_away();
    self.seen = null;
    self.swap_waits = false;
    self.rope = null;
    self.lit = 0;
    if (self.phase != .flat) {
        swim.let_off(scene, dive.riders);
        dive.riders = .empty;
        dive.tips = null;
        dive.swell = 0;
        self.turns_to(.flat);
        self.from.high = dive.hump;
    }
    self.age += 1;
    dive.hump = self.from.high * (1 - fight_form_pirate_anchor.done(self.age - 1, 0, 16));
    if (self.age < Drive.flat_ticks) return;
    self.dive = null;
    self.put_away();
}

fn put_away(self: *Anchor) void {
    self.phase = .back;
    self.age = 0;
    self.iron = .{};
    self.shown = .{};
    self.rope = null;
    self.sheds = false;
    self.shaken = null;
    self.lit = 0;
    self.seen = null;
    self.furrow = null;
    self.owes_home = false;
    self.swap_waits = false;
}

// pressed while he holds it down the change of hats is not lost
fn hears_swap(self: *Anchor, scene: Scene) void {
    const player = scene.player;
    const down = scene.held.contains(.swap);
    defer self.swap_held = down;
    const rises = self.phase == .risen and self.age < Spring.ticks;
    const holds = rises or self.dive != null or self.phase == .sinks;
    if (holds) {
        self.swap_waits = self.swap_waits or (down and !self.swap_held);
    } else if (self.swap_waits and player.mode != .attack and player.mode != .roll) {
        self.swap_waits = false;
        player.swap_again = true;
    }
}

pub fn turns_to(self: *Anchor, phase: Phase) void {
    self.phase = phase;
    self.age = 0;
    self.from = .{
        .ground = self.ground,
        .high = self.high,
        .yaw = self.yaw,
        .pitch = self.pitch,
    };
}

fn decides(self: *Anchor, context: Context) void {
    const player = context.scene.player;
    const fights_on = player.mode == .attack and
        fight_form_pirate_anchor.deeds.get(player.move) != .none;
    if (fights_on) return self.fights(context);
    self.seen = null;
    switch (self.phase) {
        .under => self.loses_hold(context),
        .spring, .flat => {},
        .swings, .sinks => self.turns_to(.falls),
        .hauled, .flung => self.turns_to(.lies),
        .back, .falls, .lies, .home, .stands, .towed, .slung, .risen => {},
    }
    if (player.mode == .roll) return self.dashes();
    const moves = player.mode == .walk or player.mode == .run;
    const calm = (player.mode == .idle or player.mode == .swap) and player.grip == null and
        !player.flinching() and !player.tired and player.ledge_hop == null;
    self.stood = if (moves) 0 else self.stood +| 1;
    switch (self.phase) {
        .risen => if (self.age >= Spring.ticks) {
            if (moves) self.follows(player) else self.turns_to(if (calm) .home else .falls);
        },
        .falls, .lies => {
            if (moves) return self.follows(player);
            if (self.phase == .falls and self.age >= falls_ticks) self.turns_to(.lies);
            if (calm and self.rest >= fight_form_pirate_anchor.rests_for) self.turns_to(.home);
        },
        .home => if (moves and self.age < Home.free_from) {
            self.follows(player);
        } else if (self.age >= Home.ticks) {
            self.owes_home = false;
            if (moves) self.follows(player) else self.turns_to(.back);
        },
        .stands => if (moves) {
            self.follows(player);
        } else if (self.age >= Home.stands) self.turns_to(.back),
        .towed, .slung => {
            if (moves) return self.follows(player);
            if (calm and self.stood > stands_after) self.turns_to(.stands);
        },
        .back => if (moves) self.follows(player),
        .swings, .hauled, .flung, .sinks, .under, .spring, .flat => {},
    }
}

fn dashes(self: *Anchor) void {
    self.stood = 0;
    // it ends its own way first
    const rises = self.phase == .risen and self.age < Spring.ticks;
    if (self.dive == null and self.phase != .towed and !rises) self.tows();
}

// the first level's hangs over his shoulder, the others he drags
fn follows(self: *Anchor, player: *const Player) void {
    self.owes_home = false;
    if (player.gain > 0) return if (self.phase != .towed) self.tows();
    if (self.phase != .slung) self.turns_to(.slung);
}

fn tows(self: *Anchor) void {
    self.owes_home = false;
    self.turns_to(.towed);
    self.chain = 0;
}

// a blow tears him off it, it springs where it is; off it any other way it springs by itself
fn loses_hold(self: *Anchor, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    // a tick of it may have passed since the blow
    const cool = scene.vitals.hurt_cool;
    const struck_now = cool == health.hurt_ticks or cool == health.hurt_ticks - 1;
    const on_foot = player.mode != .roll and player.mode != .swap;
    const falls_free = on_foot and player.grip == null and player.ledge_hop == null;
    if (!struck_now or !falls_free) return self.lets_go(scene);
    player.set_mode(.attack);
    player.follow(fight_form_pirate_anchor.torn);
    player.buffered = .none;
    if (@reduce(.Or, player.knock != @as(@Vector(2, i32), .{ 0, 0 })))
        player.dir = SheetStrip.facing(player.knock);
    self.seen = .{ .move = player.move, .ticks = 0 };
    self.din.jerks_at(self, scene);
}

fn lets_go(self: *Anchor, scene: Scene) void {
    const dive = &self.dive.?;
    self.charged = dive.stage;
    dive.speed = .{ 0, 0 };
    self.hums(4);
    self.turns_to(.spring);
    self.press.anew();
    AnchorDin.lets_go(self, scene);
}

fn fights(self: *Anchor, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    self.stood = 0;
    if (self.phase == .under and player.grip != null) return self.lets_go(scene);
    goes_on(self, player);
    const deed = fight_form_pirate_anchor.deeds.get(player.move);
    const cut = deed == .drive and player.mode_ticks < Sink.breaks and player.buffered == .roll;
    if (cut and scene.vitals.stamina > 0) {
        // the press is his own to take, on the next tick
        player.set_mode(.idle);
        self.seen = null;
        return self.turns_to(.falls);
    }
    if (ends_kept(player) and stick(scene)) return player.set_mode(.idle);
    const fresh = if (self.seen) |last|
        last.move != player.move or player.mode_ticks < last.ticks
    else
        true;
    const in_ground = self.phase == .under or self.phase == .spring;
    if (fresh and in_ground and deed != .spring and deed != .torn) {
        // struck off it he pressed at once: that begins when it has sprung out of the ground
        if (self.phase == .under) self.lets_go(scene);
        player.mode_ticks = 0;
        self.seen = null;
        return;
    }
    if (fresh and deed == .drive and self.comes_home_first(player)) return;
    if (fresh) self.begins(scene);
    strides(scene);
    self.seen = .{ .move = player.move, .ticks = player.mode_ticks };
}

// moves of his that go on into others by themselves
fn goes_on(self: *Anchor, player: *Player) void {
    const gain = player.gain;
    const ticks = player.mode_ticks;
    switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .swing => if (ticks == Swing.goes_round and player.hold) {
            player.follow(fight_form_pirate_anchor.whirls);
            player.hold = true;
        },
        .whirl => if (ticks > 0 and Whirl.points_ahead(gain, ticks - 1)) {
            const over = ticks >= Whirl.turned(gain);
            if (over or !player.hold) player.follow(fight_form_pirate_anchor.ends);
        },
        .torn => if (ticks >= fight_form_pirate_anchor.torn_ticks) {
            swim.faces(self, player);
            player.follow(fight_form_pirate_anchor.springs);
        },
        .none, .haul, .over, .end, .drive, .spring => {},
    }
}

fn comes_home_first(self: *Anchor, player: *Player) bool {
    const owes = player.gain == 0 and self.owes_home;
    if (!owes) return false;
    switch (self.phase) {
        // struck as it sprang it fell where it was
        .risen, .falls, .lies => self.turns_to(.home),
        .home => {},
        .back, .swings, .hauled, .flung, .stands, .towed, .slung => return false,
        .sinks, .under, .spring, .flat => return false,
    }
    if (self.age >= Home.ticks) {
        self.owes_home = false;
        self.turns_to(.back);
        return false;
    }
    player.mode_ticks = 0;
    self.seen = null;
    return true;
}

// a light is over but its last pose, there the stick is his again
fn ends_kept(player: *const Player) bool {
    const ticks: u32 = switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .swing => Swing.ticks,
        .haul => Haul.ticks,
        .over => Over.ticks,
        .end => End.ticks(player.gain),
        .none, .whirl, .drive, .spring, .torn => return false,
    };
    return player.mode_ticks >= ticks;
}

fn stick(scene: Scene) bool {
    return input_control.axis(scene.held, .empty, .left, .right) != 0 or
        input_control.axis(scene.held, .empty, .up, .down) != 0;
}

fn begins(self: *Anchor, scene: Scene) void {
    const player = scene.player;
    const frame: Frame = .of(player);
    self.press.anew();
    self.owes_home = false;
    switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .swing, .over => {
            self.hung = leads.hangs(self, frame);
            self.turns_to(.swings);
        },
        .whirl => self.turns_to(.swings),
        .haul => {
            self.hooked = .empty;
            self.turns_to(.hauled);
        },
        .end => self.turns_to(.flung),
        .drive => {
            const lay = self.phase == .lies;
            if (lay) player.mode_ticks = Sink.lifted_from;
            self.sinks_to = leads.sinks_to(self, scene, frame, lay);
            self.pull = 0;
            self.turns_to(.sinks);
        },
        .spring => if (self.phase == .under) self.lets_go(scene),
        .none, .torn => {},
    }
    AnchorDin.begins(self, scene);
}

// the px this tick of the move takes him along his look
fn strides(scene: Scene) void {
    const player = scene.player;
    const ticks = player.mode_ticks;
    if (ticks == 0) return;
    const now = fight_form_pirate_anchor.way(player.move, player.gain, ticks);
    const gone_px = now - fight_form_pirate_anchor.way(player.move, player.gain, ticks - 1);
    leads.takes_along(scene, gone_px);
}

pub fn hums(self: *Anchor, px: f64) void {
    if (self.rope) |*rope| rope.hum = px;
}

/// three more links by his hands light up: a blow has landed, on however many
pub fn lights_up(self: *Anchor, scene: Scene) void {
    if (!self.carried or (self.lit > 0 and self.lit_at == scene.tick)) return;
    self.lit = @min(self.lit + @as(u3, 1), 3);
    self.lit_at = scene.tick;
    self.leaves(scene, 0, .{ .kind = .links, .at = self.fist_at, .up = self.fist_up });
}

/// what it breaks, `wait` ticks from now; the level is his
pub fn leaves(self: *Anchor, scene: Scene, wait: u32, mark: Breaks.Mark) void {
    var one = mark;
    one.level = scene.player.gain + 1;
    self.marks.leave(scene.tick, wait, one);
}

test {
    _ = Whereabouts;
    _ = Dive;
    _ = Furrows;
    _ = Breaks;
    _ = Frame;
    _ = impacts;
    _ = @import("test_anchor.zig");
    _ = @import("test_anchor_heard.zig");
}
