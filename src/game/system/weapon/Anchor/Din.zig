//! the anchor heard: its set's words on the ticks of what is seen, what hums while he holds it

const Din = @This();

/// whom the iron met on this tick, and where: however many, it is one sound
met: enum { nobody, small, big } = .nobody,
met_x: i32 = 0,
struck_at: ?u32 = null,
// blows, jerks and links so far: repeats take turns
blows: u8 = 0,
jerks: u8 = 0,
links: u8 = 0,
// the tick a guard it broke falls open, the tick the wreck goes down again, and where
opens_at: ?u32 = null,
opens_x: i32 = 0,
wreck_at: ?u32 = null,
wreck_x: i32 = 0,
// where its ring was a tick ago, px drawn since the last link and how many until the next
was: [2]f32 = .{ 0, 0 },
drawn: f32 = 0,
until_link: f32 = 0,

const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Rng = @import("engine:Rng.zig");
const fight_form_pirate_anchor = @import("../../../fight/form/pirate/anchor.zig");
const Scene = @import("../../Scene.zig");
const arm_sound = @import("../arm_sound.zig");
const foe = @import("../foe.zig");
const Doomed = @import("../Doomed.zig");
const Anchor = @import("../Anchor.zig");
const Frame = @import("Frame.zig");

const Swing = fight_form_pirate_anchor.Swing;
const Haul = fight_form_pirate_anchor.Haul;
const Over = fight_form_pirate_anchor.Over;
const Home = fight_form_pirate_anchor.Home;
const Sink = fight_form_pirate_anchor.Sink;
const Drive = fight_form_pirate_anchor.Drive;
const Whirl = fight_form_pirate_anchor.Whirl;

const set = "anchor_";
const set_gain = arm_sound.set_gain;

/// what he winds up or holds under the grass; the earth it ploughs there
pub const his_slot = 0;
pub const run_slot = 1;

// the chain is out after the throw; the flukes bite; it comes to him, before a chained light can
// begin and swallow it
const snatched_at = Swing.reaches + 6;
const digs_at = 12;
const stops_at = Haul.ticks - 2;
// a pass is loudest so long after it begins: as the iron comes round
const pass_ahead = 7;
/// the first level digs in as it is let go, the others plough a little later
pub fn deed_at(gain: usize) u32 {
    return if (gain == 0) 0 else 4;
}

// ticks from the blow until the foe falls open, from the third stage's burst until its wreck sinks
const opens_after = 18;
const wreck_after = 50;
const falls_flat = 11;
const slung_at = 16;
// ticks in which a second one met is the same blow
const anew_after = 8;
// px it is over where it stands from which it comes down hard behind him
const high_px = 8;
const lands_behind = 10;

const link_px = [2]f32{ 45, 95 };
const link_salt = 0x11a7;
// px a tick over that it was thrown or came to another place
const most_drawn = 8;

// the last stage has no next one: what it does it has done after so many ticks
const last_stage_ticks = 80;
const stage_bends = [fight_form_pirate_anchor.levels]f32{ 1, 1, 2 };
const last_swells = 0.4;

/// `nth`: how many of it came before, repeats take turns
fn say(scene: Scene, comptime word: []const u8, nth: usize, x: i32) void {
    const sound = arm_sound.id(set ++ word, scene.player.gain, nth);
    scene.play_pitched(sound, x, set_gain, arm_sound.pitch(nth));
}

fn say_there(anchor: *const Anchor, scene: Scene, comptime word: []const u8) void {
    say(scene, word, 0, fixed.from_float(anchor.ground[0]));
}

/// foe i struck; `was_open`: its guard was down already
pub fn hits(din: *Din, scene: Scene, i: usize, was_open: bool) void {
    const x = scene.mobs.middle(i)[0];
    if (din.met == .nobody) din.met_x = x;
    const big = !foe.light(scene.mobs, i);
    if (big) din.met = .big else if (din.met == .nobody) din.met = .small;
    if (!big or was_open or !scene.mobs.alive(i) or !scene.mobs.open(i)) return;
    din.opens_at = scene.tick + opens_after;
    din.opens_x = x;
}

/// a move of his has begun
pub fn begins(anchor: *const Anchor, scene: Scene) void {
    switch (fight_form_pirate_anchor.deeds.get(scene.player.move)) {
        .swing => say_there(anchor, scene, "wind"),
        .haul => say_there(anchor, scene, "grip"),
        .drive => say_there(anchor, scene, "lift"),
        // up over him it is held, a dash cuts it
        .over, .whirl, .end, .spring, .torn, .none => {},
    }
}

pub fn jerks_at(din: *Din, anchor: *const Anchor, scene: Scene) void {
    say(scene, "jerk", din.jerks, fixed.from_float(anchor.ground[0]));
    din.jerks +%= 1;
}

pub fn strains(anchor: *const Anchor, scene: Scene) void {
    say_there(anchor, scene, "taut");
}

/// from below on the big one it has come under
pub fn knocks(anchor: *const Anchor, scene: Scene) void {
    say_there(anchor, scene, "tap");
}

pub fn lets_go(anchor: *const Anchor, scene: Scene) void {
    say_there(anchor, scene, "go");
}

/// louder than whom it meets: they are not heard beside it
pub fn bursts(din: *Din, scene: Scene, stage: u2, at: [2]f32) void {
    const x = fixed.from_float(at[0]);
    din.met = .nobody;
    if (stage == 1) return say(scene, "burst1", 0, x);
    if (stage == 2) return say(scene, "burst2", 0, x);
    say(scene, "burst3", 0, x);
    din.wreck_at = scene.tick + wreck_after;
    din.wreck_x = x;
}

/// break `nth` of the wave the third level's whirl ends in
pub fn waves(scene: Scene, nth: usize, at: [2]f32) void {
    const x = fixed.from_float(at[0]);
    switch (nth) {
        0 => say(scene, "wave1", 0, x),
        1 => say(scene, "wave2", 0, x),
        2 => say(scene, "wave3", 0, x),
        else => say(scene, "wave4", 0, x),
    }
}

/// each tick it is his, once it is where it shall be and has struck
pub fn step(din: *Din, anchor: *const Anchor, scene: Scene) void {
    comes_and_lies(anchor, scene);
    din.links_drawn(anchor, scene);
    holds(anchor, scene);
    // slowed he stands in the same tick of his move once more
    if (scene.player.mode == .attack and !scene.player.lags) din.moves(anchor, scene);
}

/// each tick, whatever he holds by now: the blow, what comes of it later
pub fn after(din: *Din, scene: Scene) void {
    const met = din.met != .nobody;
    din.met = .nobody;
    const beside = if (din.struck_at) |tick| scene.tick -| tick < anew_after else false;
    if (met and !beside) {
        din.struck_at = scene.tick;
        say(scene, "hit", din.blows, din.met_x);
        din.blows +%= 1;
    }
    if (din.opens_at) |tick| if (scene.tick >= tick) {
        din.opens_at = null;
        say(scene, "open", 0, din.opens_x);
    };
    if (din.wreck_at) |tick| if (scene.tick >= tick) {
        din.wreck_at = null;
        say(scene, "down", 0, din.wreck_x);
    };
}

/// something of its last blow is still to be heard
pub fn waits(din: *const Din) bool {
    return din.opens_at != null or din.wreck_at != null;
}

/// a small one that flew felled breaks on this tick
pub fn breaks(scene: Scene, list: *const Doomed.List) void {
    for (list) |*one| {
        if (!one.live or scene.tick < one.due or !scene.mobs.shield[one.mob].hot()) continue;
        return say(scene, "open", 0, scene.mobs.middle(one.mob)[0]);
    }
}

fn moves(din: *Din, anchor: *const Anchor, scene: Scene) void {
    switch (anchor.phase) {
        .swings, .hauled, .flung, .lies, .sinks => {},
        .back, .falls, .home, .stands, .towed, .slung, .under, .spring, .risen, .flat => return,
    }
    const player = scene.player;
    const gain = player.gain;
    const ticks = player.mode_ticks;
    switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .swing => if (ticks == Swing.flies) {
            say_there(anchor, scene, "throw");
        } else if (ticks == snatched_at) say_there(anchor, scene, "snatch"),
        .haul => switch (ticks) {
            digs_at => say_there(anchor, scene, "dig"),
            Haul.from => say_there(anchor, scene, "tear"),
            stops_at => say_there(anchor, scene, "stop"),
            else => {},
        },
        .over => if (ticks == Over.falls) {
            say_there(anchor, scene, "fall");
        } else if (ticks == Over.lands) din.lands(anchor, scene),
        .whirl => if (passes(gain, ticks)) |nth| {
            say(scene, "pass", nth, fixed.from_float(anchor.ground[0]));
        },
        .end => if (ticks == deed_at(gain)) switch (gain) {
            0 => say_there(anchor, scene, "deed1"),
            1 => say_there(anchor, scene, "deed2"),
            else => say_there(anchor, scene, "deed3"),
        },
        .drive => if (ticks == Sink.breaks) say_there(anchor, scene, "sink"),
        .none, .spring, .torn => {},
    }
}

// a big one under it has the great blow for itself, else the ground has it
fn lands(din: *Din, anchor: *const Anchor, scene: Scene) void {
    if (din.met != .big) return say_there(anchor, scene, "bite");
    say(scene, "hit_great", 0, din.met_x);
    din.met = .nobody;
    din.struck_at = scene.tick;
}

// each half round it is by him: the how manieth that begins on this tick
fn passes(gain: usize, ticks: u32) ?usize {
    const now = half_rounds(gain, ticks + pass_ahead);
    return if (now > half_rounds(gain, ticks + pass_ahead - 1)) now - 1 else null;
}

fn half_rounds(gain: usize, ticks: u32) usize {
    return @intFromFloat(-@min(0, @floor(Whirl.held(gain, ticks).yaw / 180)));
}

fn comes_and_lies(anchor: *const Anchor, scene: Scene) void {
    const first = scene.player.gain == 0;
    const age = anchor.age;
    switch (anchor.phase) {
        .home => switch (age) {
            0 => say_there(anchor, scene, "fly"),
            Home.lands => say_there(anchor, scene, "land"),
            Home.ticks - 1 => say_there(anchor, scene, "lie"),
            else => {},
        },
        .falls => if (age == falls_flat) say_there(anchor, scene, "lie"),
        // up on its crown the chain hangs; the first level's is set down off his shoulder
        .stands => if (age == Home.stands - 1) {
            if (first) say_there(anchor, scene, "lie") else say_there(anchor, scene, "hung");
        },
        .slung => if (age == slung_at) say_there(anchor, scene, "hung"),
        .towed => {
            const stood = fight_form_pirate_anchor.long[scene.player.gain];
            const from_above = anchor.from.high > stood + high_px;
            if (from_above and age == lands_behind) say_there(anchor, scene, "lie");
        },
        .back, .swings, .hauled, .flung, .lies, .sinks, .under, .spring, .risen, .flat => {},
    }
}

// a link now and then as it comes along behind him, none while he stands
fn links_drawn(din: *Din, anchor: *const Anchor, scene: Scene) void {
    const px = Frame.long(Frame.plane(din.was, anchor.ground));
    din.was = anchor.ground;
    if (anchor.phase != .towed) return;
    din.drawn += @min(px, most_drawn);
    if (din.drawn < din.until_link) return;
    say(scene, "tow", din.links, fixed.from_float(anchor.ground[0]));
    din.links +%= 1;
    din.drawn = 0;
    const roll: f32 = @floatFromInt(Rng.hash(scene.tick, link_salt) % 256);
    din.until_link = link_px[0] + (link_px[1] - link_px[0]) * roll / 256;
}

// stated every tick, not stated it is cut: so is a wind up he dashes out of
fn holds(anchor: *const Anchor, scene: Scene) void {
    const player = scene.player;
    if (player.mode != .attack) return;
    const gain = player.gain;
    switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        // held on it winds up from the first tick for the whirl
        .swing => if (player.hold and player.mode_ticks < Swing.goes_round) {
            winds(scene, arm_sound.id(set ++ "reel", gain, 0));
        },
        .whirl => winds(scene, arm_sound.id(set ++ "reel", gain, 0)),
        .over => if (player.mode_ticks < Over.lands) {
            winds(scene, arm_sound.id(set ++ "raise", gain, 0));
        },
        .drive => if (anchor.phase == .under) hums(anchor, scene),
        .none, .haul, .end, .spring, .torn => {},
    }
}

fn winds(scene: Scene, sound: recipe.Id) void {
    scene.sounds.held[his_slot] = .{ .head = @backingInt(sound), .gain = set_gain };
}

// the bell of the stage, then its hum, tighter until the next; the earth as fast as it goes
fn hums(anchor: *const Anchor, scene: Scene) void {
    const dive = &anchor.dive.?;
    const gain = scene.player.gain;
    const bell, const hum = switch (dive.stage) {
        0, 1 => .{
            arm_sound.id(set ++ "stage1", gain, 0),
            arm_sound.id(set ++ "stage1_hold", gain, 0),
        },
        2 => .{
            arm_sound.id(set ++ "stage2", gain, 0),
            arm_sound.id(set ++ "stage2_hold", gain, 0),
        },
        3 => .{
            arm_sound.id(set ++ "stage3", gain, 0),
            arm_sound.id(set ++ "stage3_hold", gain, 0),
        },
    };
    const nth = dive.stage -| 1;
    const last = dive.stage == fight_form_pirate_anchor.levels;
    const whole = if (last) last_stage_ticks else Drive.opens[nth + 1] - Drive.opens[nth];
    const share = @min(1, @as(f32, @floatFromInt(scene.tick -| dive.staged_at)) /
        @as(f32, @floatFromInt(whole)));
    const swells = if (last) 1 + last_swells * share else 1;
    const pan = scene.pan_at(fixed.from_float(anchor.ground[0]));
    scene.sounds.held[his_slot] = .{
        .head = @backingInt(bell),
        .loop = @backingInt(hum),
        .gain = Mixer.gain_of(swells * set_gain / Mixer.full),
        .pan = pan,
        .pitch = Mixer.pitch_of(stage_bends[nth] * share),
    };

    const speed = Frame.long(.{ dive.speed[0], dive.speed[1] * Frame.deep });
    const runs = @min(1, speed / Drive.pace[gain]);
    if (runs < 0.05) return;
    scene.sounds.held[run_slot] = .{
        .loop = @backingInt(arm_sound.id(set ++ "run_hold", gain, 0)),
        .gain = Mixer.gain_of(runs * set_gain / Mixer.full),
        .pan = pan,
    };
}
