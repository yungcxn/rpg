//! the weapon drawn by rule in his blow: his body's frame, the hand, the blade's turn and edge

const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Player = @import("../Player.zig");
const Edge = @import("../fight/Edge.zig");
const class = @import("../fight/class.zig");
const combat = @import("../fight/combat.zig");
const fight_weapon_hedgecutter = @import("../fight/weapon/hedgecutter.zig");
const fight_weapon_bridgebreaker = @import("../fight/weapon/bridgebreaker.zig");
const fight_weapon_ebur = @import("../fight/weapon/ebur.zig");
const BladeBeat = @import("../art/weapon/BladeBeat.zig");
const Cutout = @import("../art/weapon/Cutout.zig");
const Film = @import("../art/weapon/bridgebreaker/Film.zig");
const bridgebreaker_beats = @import("../art/weapon/bridgebreaker/beats.zig");
const Stroke = @import("../art/weapon/hedgecutter/beats.zig").Stroke;
const fight_weapon_moon = @import("../fight/weapon/moon.zig");
const moon_beats = @import("../art/weapon/moon/beats.zig");
const fight_weapon_dreck = @import("../fight/weapon/dreck.zig");
const dreck_beats = @import("../art/weapon/dreck/beats.zig");
const haul = @import("../art/weapon/dreck/haul.zig");
const fight_weapon_reach = @import("../fight/weapon/reach.zig");
const herdpole = @import("../art/weapon/reach/herdpole.zig");
const reach_beats = @import("../art/weapon/reach/beats.zig");
const fight_weapon_fallow = @import("../fight/weapon/fallow.zig");
const fallow_beats = @import("../art/weapon/fallow/beats.zig");
const fallowscythe = @import("../art/weapon/fallowscythe.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

pub const Body = union(enum) {
    blow: struct { arc: SheetStrip.Arc, frame: u8 },
    /// he walks under it
    walks,
    /// a frame of his run
    runs: u8,
    /// both arms before him under a load, a frame of that walk
    carries: u8,
};

pub const Shown = struct {
    body: Body,
    /// on the screen, mirrored as he looks left
    degrees: f64,
    /// px from between his feet, his coat's reach not in it
    hand: [2]f64,
    turned: bool = false,
    bright: f64 = 0,
    /// how far up the blade the stone is, `on` it or lifted back to the hilt
    stone: ?struct { along: f64, on: bool } = null,
    /// he lies over it
    behind: bool = false,
    trembles: bool = false,
    beam: ?Beam = null,
    /// Dreck in the haul: how his body leans, the knife in the foe
    hauls: ?*const haul.Frame = null,
    pole: ?Pole = null,
    /// Fallow's head, off his hand
    scythe: ?fallowscythe.Head = null,
};

/// Shepherd's Reach as it runs through the fist: px to the point, how long it looks from here
pub const Pole = struct { front: f64, share: f64 = 1, turned: bool = false, two: bool = false };

/// the Bridgebreaker as it lies, turns and bends
pub const Beam = struct { pose: Film.Pose, smear: ?Film.Smear = null };

/// the weapon in his hand is drawn by rule, not off the blade store
pub fn is_drawn(player: *const Player) bool {
    const fighter = player.fighter();
    const by_rule = fighter == .hedgecutter or fighter == .bridgebreaker or
        fighter == .moon or fighter == .dreck or fighter == .reach or
        fighter == .fallow;
    return by_rule and player.drawn_id() == .human;
}

/// null: no blow of such a weapon runs
pub fn shown(player: *const Player) ?Shown {
    if (player.fighter() == .ebur) return tips_up(player);
    if (player.mode != .attack or !is_drawn(player)) return null;
    if (player.fighter() == .bridgebreaker) return beamed(player);
    if (player.fighter() == .moon) return stone(player);
    if (player.fighter() == .dreck) return knife(player);
    if (player.fighter() == .reach) return pole(player);
    if (player.fighter() == .fallow) return reaper(player);
    if (player.move == .charge or player.move == .channel) return whets(player);
    const now = (beats(player) orelse return null).at(player.mode_ticks);
    const beat = now.beat;
    // the draw cut whets only what it is drawn through
    const drawn_through = if (player.landed) beat.bright orelse 0 else 0;
    return .{
        .body = .{ .blow = .{ .arc = beat.arc, .frame = beat.frame } },
        .degrees = BladeBeat.faced(player.dir, now.degrees),
        .hand = now.hand(player.dir, .{ 0, 0 }),
        .turned = beat.turned,
        .bright = if (is_bright(player.move)) 1 else @max(player.edge.share(), drawn_through),
        .behind = lies_behind(player.dir, now.degrees, beat.frame),
    };
}

// from a side the second light tips the bow up before him, his arm to it; his own bodies hold it
// level, up and down they draw it as it is
fn tips_up(player: *const Player) ?Shown {
    const sideways = player.dir == .left or player.dir == .right;
    const lofting = player.mode == .attack and player.move == .light2;
    if (!lofting or !sideways or player.drawn_id() != .human) return null;
    const tip = fight_weapon_ebur.tip(player.mode_ticks) orelse return null;
    return .{
        .body = .{ .blow = .{ .arc = .back, .frame = 1 } },
        .degrees = tip.degrees,
        .hand = .{ 9, -18 },
        .behind = true,
    };
}

// the beam's film at this tick, or stood up before him while the heavy is held
fn beamed(player: *const Player) ?Shown {
    const held = player.move == .charge;
    const frame = if (held) bridgebreaker_beats.carried_upright(held_for(player)) else blow: {
        const runs = film(player) orelse return null;
        break :blow runs.at(player.mode_ticks).*;
    };
    const steps = held and player.niche.run_ticks > 0;
    return .{
        .body = switch (frame.body) {
            .blow => |blow| .{ .blow = .{ .arc = blow.arc, .frame = blow.frame } },
            .carries => |at| .{ .carries = if (steps) stride(player) else at },
        },
        .degrees = frame.pose.degrees,
        .hand = .{ frame.pose.at[0], -frame.pose.at[1] },
        .behind = frame.behind and player.dir != .down,
        .trembles = frame.shakes,
        .beam = .{ .pose = frame.pose, .smear = frame.smear },
    };
}

// the moon's stone in its stroke, over him or low behind him while a key is held
fn stone(player: *const Player) ?Shown {
    const view: moon_beats.View = .of(player.dir);
    if (player.move == .charge or player.move == .channel) {
        const ticks = held_for(player);
        const frame: f64 = @floatFromInt(ticks / BladeBeat.film_ticks);
        const full: f64 = @floatFromInt(class.by_weapon.getPtrConst(.moon).charge.full);
        const share = @as(f64, @floatFromInt(ticks)) / full;
        const up = player.move == .charge;
        const arc: SheetStrip.Arc = if (up) .cleave else .reap;
        const low: BladeBeat = .{ .arc = arc, .frame = 0, .ticks = 1 };
        const now: BladeBeat.Now = .{ .beat = &low, .degrees = 0, .lift = 0, .share = 1 };
        return .{
            .body = .{ .blow = .{ .arc = arc, .frame = 0 } },
            .degrees = if (up)
                moon_beats.held_up(view, frame, share)
            else
                moon_beats.held_low(view, frame, share),
            .hand = now.hand(player.dir, .{ 0, 0 }),
            .turned = !up,
            .behind = player.dir != .down,
            .trembles = share >= 1,
        };
    }
    const now = (stone_beats(player) orelse return null).at(player.mode_ticks);
    const beat = now.beat;
    return .{
        .body = .{ .blow = .{ .arc = beat.arc, .frame = beat.frame } },
        .degrees = now.degrees,
        .hand = now.hand(player.dir, .{ 0, 0 }),
        .turned = beat.turned,
        .behind = lies_behind(player.dir, now.degrees, beat.frame),
    };
}

/// the haul under way, null: none
pub fn hauling(player: *const Player) ?haul.Film {
    if (player.mode != .attack or player.fighter() != .dreck) return null;
    if (player.drawn_id() != .human) return null;
    const kind = fight_weapon_dreck.hauls(player.move) orelse return null;
    return haul.of(player.gain, kind, hooked_as(player, kind));
}

/// how he looked at the foe he hauls at now
pub fn hooked_view(player: *const Player) dreck_beats.View {
    const kind = fight_weapon_dreck.hauls(player.move) orelse return .of(player.dir);
    return hooked_as(player, kind);
}

// he has turned his back on it since
fn hooked_as(player: *const Player, kind: haul.Kind) dreck_beats.View {
    const turns = haul.of(player.gain, kind, .side).turns;
    const turned = player.mode_ticks >= turns * BladeBeat.film_ticks;
    return .of(if (turned) player.dir.opposite() else player.dir);
}

fn hauled(reel: haul.Film, player: *const Player) Shown {
    const frame = reel.at(player.mode_ticks);
    return .{
        .body = switch (frame.body) {
            .blow => |blow| .{ .blow = .{ .arc = blow.arc, .frame = blow.frame } },
            .runs => |at| .{ .runs = at },
        },
        .degrees = frame.degrees,
        .hand = .{ frame.hand[0] + @trunc(0.45 * frame.tilt), frame.hand[1] },
        .behind = player.dir == .up,
        .trembles = frame.trembles,
        .hauls = frame,
    };
}

// the knife in its blow, or over his brow in both hands while the heavy is held
fn knife(player: *const Player) ?Shown {
    if (hauling(player)) |reel| return hauled(reel, player);
    if (player.move == .charge) {
        const film_frame = held_for(player) / BladeBeat.film_ticks;
        const rises = @min(1, @as(f64, @floatFromInt(film_frame + 1)) / 5);
        const share = 1 - (1 - rises) * (1 - rises) * (1 - rises);
        const over_brow = dreck_beats.loaded_hand;
        return .{
            .body = .{ .blow = .{ .arc = .swing, .frame = 0 } },
            .degrees = BladeBeat.faced(player.dir, 20 + (dreck_beats.loaded - 20) * share),
            .hand = switch (player.dir) {
                .right, .left => over_brow,
                .down => .{ -3, over_brow[1] + 2 },
                .up => .{ 3, over_brow[1] },
            },
            .behind = player.dir == .up,
            .trembles = player.mode_ticks >= class.by_weapon.getPtrConst(.dreck).charge.full,
        };
    }
    const now = (knife_beats(player) orelse return null).at(player.mode_ticks);
    const beat = now.beat;
    return .{
        .body = .{ .blow = .{ .arc = beat.arc, .frame = beat.frame } },
        .degrees = BladeBeat.faced(player.dir, now.degrees),
        .hand = now.hand(player.dir, .{ 0, 0 }),
        .behind = player.dir == .up,
    };
}

// the pole in its thrust or its fall, level in the run, round him in the held heavy
fn pole(player: *const Player) ?Shown {
    const view: reach_beats.View = .of(player.dir);
    const upright = view != .side;
    const front = herdpole.front[player.gain];
    if (player.move == .charge) return wound_up(player, view, front);
    if (player.move == .charged) return goes_round(player, front);
    const now = (pole_beats(player) orelse return levelled(player, view, front)).at(
        player.mode_ticks,
    );
    const beat = now.beat;
    const back = reach_beats.drawn_back(beat);
    return .{
        .body = .{ .blow = .{ .arc = beat.arc, .frame = beat.frame } },
        .degrees = now.degrees,
        .hand = now.hand(player.dir, .{ 0, 0 }),
        .behind = view == .up or (beat.frame == 0 and !upright),
        .pole = .{
            .front = front - back,
            .share = if (upright) herdpole.upright_share else 1,
            .two = true,
        },
    };
}

// the stance before the run, the run, its hop back: the point ahead
fn levelled(player: *const Player, view: reach_beats.View, front: f64) ?Shown {
    const level = player.move == .reach_level or player.move == .reach_run or
        player.move == .run_hop;
    if (!level) return null;
    const runs = player.move == .reach_run;
    const frame: u8 = if (runs) 1 + level_stride(player) else 0;
    const now: BladeBeat.Now = .{
        .beat = &.{ .arc = .reach_level, .frame = frame, .ticks = 1 },
        .degrees = view.base(),
        .lift = 0,
        .share = 1,
    };
    return .{
        .body = .{ .blow = .{ .arc = .reach_level, .frame = frame } },
        .degrees = now.degrees,
        .hand = now.hand(player.dir, .{ 0, 0 }),
        .behind = view == .up,
        .pole = .{
            .front = front,
            .share = if (view == .side) 1 else herdpole.upright_share,
            .two = true,
        },
    };
}

fn level_stride(player: *const Player) u8 {
    return @intCast(player.niche.run_ticks / Player.run_frame_ticks % 6);
}

// he winds himself up against it: it creeps round behind him, full it trembles
fn wound_up(player: *const Player, view: reach_beats.View, front: f64) Shown {
    const full: f64 = @floatFromInt(class.by_weapon.getPtrConst(.reach).charge.full);
    const share = @min(1, @as(f64, @floatFromInt(held_for(player))) / full);
    const turn = 110 + 70 * (1 - (1 - share) * (1 - share));
    return .{
        .body = .{ .blow = .{ .arc = .reach_rake, .frame = 0 } },
        .degrees = view.base() + turn,
        .hand = low_hand(view.base() + turn),
        .behind = view == .down,
        .trembles = share >= 1,
        .pole = .{ .front = front, .share = if (view == .side) 1 else herdpole.upright_share },
    };
}

/// the pole on its round, seen from a little above: the screen's degrees as he faces right
pub const Turning = struct { degrees: f64, share: f64, hand: [2]f64 };

/// the held heavy's pole `ticks` into its rounds
pub fn turning(dir: SheetStrip.Dir, ticks: u32) Turning {
    const now = reach_beats.Rounds.at(ticks);
    const view: reach_beats.View = .of(dir);
    const ground: Cutout.Turn = .of(now.degrees + view.base());
    const across = ground.cos;
    const down = ground.sin * reach_beats.Rounds.flat(view) - now.up / 40;
    const share = trig.hypot(across, down);
    return .{
        .degrees = trig.atan2(down, across) * 180 / std.math.pi,
        .share = @min(1, share),
        .hand = .{ ground.cos * 6, -8 + ground.sin * 3 },
    };
}

fn low_hand(degrees: f64) [2]f64 {
    const turn: Cutout.Turn = .of(degrees);
    return .{ turn.cos * 6, -7 + turn.sin * 3 };
}

/// the way his body looks as he goes round with the pole, null: as he faces
pub fn facing(player: *const Player) ?SheetStrip.Dir {
    const Rounds = reach_beats.Rounds;
    if (player.mode != .attack or player.move != .charged or !is_drawn(player)) return null;
    if (player.fighter() != .reach or player.mode_ticks < Rounds.windup) return null;
    const now = Rounds.at(player.mode_ticks - Rounds.windup);
    if (now.round == Rounds.count) return null;
    const clockwise = [_]SheetStrip.Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(SheetStrip.Dir, &clockwise, player.dir).?;
    const quarters: usize = @intFromFloat(@round(now.degrees / 90));
    // looking left he is the mirror of him who looks right
    const on = if (player.dir == .left) 4 - quarters % 4 else quarters;
    return clockwise[(from + on) % 4];
}

fn goes_round(player: *const Player, front: f64) Shown {
    const Rounds = reach_beats.Rounds;
    const view: reach_beats.View = .of(player.dir);
    const passed = player.mode_ticks -| Rounds.windup;
    const now = turning(player.dir, passed);
    const at = Rounds.at(passed);
    const begun = player.mode_ticks >= Rounds.windup;
    // his body goes with it, his arms out
    const eases = passed >= Rounds.active + Rounds.recover / 2;
    const waits = !begun or (at.round == Rounds.count and !at.strikes);
    const blow_frame: u8 = if (waits) 0 else 1;
    const frame: u8 = if (passed < Rounds.active) blow_frame else 2 + @as(u8, @intFromBool(eases));
    const ground = Cutout.Turn.of(at.degrees + view.base()).sin;
    return .{
        .body = .{ .blow = .{ .arc = .reach_rake, .frame = frame } },
        .degrees = now.degrees,
        .hand = now.hand,
        .behind = ground < 0.05 and view != .down or ground < -0.3,
        .pole = .{ .front = front, .share = now.share },
    };
}

fn pole_beats(player: *const Player) ?BladeBeat.Move {
    return fight_weapon_reach.drawn(player.move, .of(player.dir));
}

fn knife_beats(player: *const Player) ?BladeBeat.Move {
    // whether anyone is under the wipe is known once it has struck
    const struck = player.mode_ticks >= player.spec().windup;
    const met = player.landed or !struck;
    return fight_weapon_dreck.drawn(player.move, .of(player.dir), met);
}

/// the scythe's beat under way, or wound up behind him while the heavy is held
pub fn scythed(player: *const Player) ?fallow_beats.Now {
    if (player.mode != .attack or player.fighter() != .fallow or !is_drawn(player)) return null;
    if (player.move == .charge) {
        const full = class.by_weapon.getPtrConst(.fallow).charge.full;
        const from = class.spec(.fallow, player.charge_from).windup;
        return fallow_beats.wound(player.gain, held_for(player), full - from, player.dir);
    }
    const move = fight_weapon_fallow.drawn(player.move, player.gain) orelse return null;
    return move.at(player.mode_ticks, player.gain, player.dir);
}

fn reaper(player: *const Player) ?Shown {
    const now = scythed(player) orelse return null;
    const full = class.by_weapon.getPtrConst(.fallow).charge.full;
    return .{
        .body = .{ .blow = .{ .arc = now.beat.arc, .frame = now.beat.frame } },
        .degrees = 0,
        .hand = now.hand,
        .behind = now.behind(player.dir),
        .trembles = now.beat.shakes or (player.move == .charge and player.mode_ticks >= full),
        .scythe = now.head(),
    };
}

fn stone_beats(player: *const Player) ?BladeBeat.Move {
    return fight_weapon_moon.drawn(player.move, .of(player.dir));
}

/// px the blow under way has him off the ground
pub fn lift(player: *const Player) f64 {
    if (player.mode != .attack or !is_drawn(player)) return 0;
    if (film(player)) |runs| return runs.at(player.mode_ticks).lift;
    if (player.fighter() == .fallow) return 0;
    return (beats_of(player) orelse return 0).at(player.mode_ticks).lift;
}

fn beats_of(player: *const Player) ?BladeBeat.Move {
    if (player.fighter() == .moon) return stone_beats(player);
    if (player.fighter() == .dreck) return knife_beats(player);
    if (player.fighter() == .reach) return pole_beats(player);
    return beats(player);
}

fn stride(player: *const Player) u8 {
    return @intCast(player.niche.run_ticks / Player.walk_frame_ticks % 6);
}

/// ticks the heavy is held since it stood up
pub fn held_for(player: *const Player) u32 {
    return player.mode_ticks -| class.spec(player.fighter(), player.charge_from).windup;
}

/// the film of the Bridgebreaker's blow under way
pub fn film(player: *const Player) ?*const Film {
    if (player.mode != .attack or player.fighter() != .bridgebreaker) return null;
    if (player.drawn_id() != .human) return null;
    return fight_weapon_bridgebreaker.drawn(player.move, player.gain);
}

/// px the blow under way carries him ahead in this tick
pub fn step(player: *const Player) f64 {
    if (player.mode != .attack or !is_drawn(player)) return 0;
    if (player.fighter() == .bridgebreaker) {
        // a run and a roll carry their own speed into it (Player.zig carry_on)
        if (player.move == .sprint_attack or player.move == .roll_attack) return 0;
        return (film(player) orelse return 0).step(player.mode_ticks);
    }
    if (hauling(player)) |reel| return reel.at(player.mode_ticks).ahead / BladeBeat.film_ticks;
    if (player.fighter() == .fallow) {
        const move = fight_weapon_fallow.drawn(player.move, player.gain) orelse return 0;
        return move.step(player.mode_ticks);
    }
    return (beats_of(player) orelse return 0).step(player.mode_ticks);
}

pub fn is_bright(move: combat.Move) bool {
    return fight_weapon_hedgecutter.plain(move) != move or move == .charged or move == .channeled;
}

/// the beats of the blow under way
pub fn beats(player: *const Player) ?BladeBeat.Move {
    return fight_weapon_hedgecutter.drawn(player.move, player.gain, player.landed);
}

/// the ticks a stroke of the stone takes in the hold under way, and how many it has run
pub fn stroking(player: *const Player) struct { gap: u32, ticks: u32 } {
    const from = class.spec(player.fighter(), player.charge_from).windup;
    const full = class.by_weapon.getPtrConst(player.fighter()).charge.full;
    return .{ .gap = (full - from) / Edge.whole, .ticks = player.mode_ticks -| from };
}

fn whets(player: *const Player) Shown {
    const time = stroking(player);
    const stroke = Stroke.at(time.ticks, time.gap);
    const walking = player.move == .channel;
    const over = time.ticks -| Stroke.most * time.gap;
    if (stroke.done == Stroke.most and !walking) return drawn_back(player, over);
    const share = player.edge.share();
    const third = 1.0 / @as(f64, Edge.whole);
    const steps = player.niche.run_ticks > 0;
    return .{
        .body = if (steps) .walks else .{
            .blow = .{ .arc = .cleave, .frame = if (stroke.on) 3 else 2 },
        },
        .degrees = BladeBeat.faced(player.dir, stroke.degrees(walking)),
        .hand = held_out(player.dir, stroke.pull, walking),
        .turned = true,
        .bright = @min(1, share + if (stroke.on) stroke.along * third else 0),
        .stone = if (stroke.done == Stroke.most) null else .{
            .along = stroke.along,
            .on = stroke.on,
        },
        .behind = player.dir == .up,
    };
}

// whetted, he winds up for the flat cut and waits
fn drawn_back(player: *const Player, ticks: u32) Shown {
    const wound: BladeBeat.Move = .{ .from = -14, .beats = &.{
        .{
            .arc = .broad_sweep,
            .frame = 0,
            .ticks = 8,
            .degrees = 165,
            .how = .both,
            .turned = true,
        },
        .{
            .arc = .broad_sweep,
            .frame = 0,
            .ticks = 8,
            .degrees = 174,
            .hand = .{ -1, 0 },
            .turned = true,
        },
    } };
    const now = wound.at(ticks);
    return .{
        .body = .{ .blow = .{ .arc = .broad_sweep, .frame = 0 } },
        .degrees = BladeBeat.faced(player.dir, now.degrees),
        .hand = now.hand(player.dir, .{ 0, 0 }),
        .turned = true,
        .bright = 1,
        .behind = lies_behind(player.dir, now.degrees, 0),
        .trembles = ticks >= 8,
    };
}

// the blade lies before him, drawn back under the stone
fn held_out(dir: SheetStrip.Dir, pull: f64, walking: bool) [2]f64 {
    const up: f64 = if (walking) 7 else 5;
    return switch (dir) {
        .right, .left => .{ 9 - 12 * pull, -up },
        .down => .{ -4, -up - 5 * pull },
        .up => .{ 4, -up - 4 + 5 * pull },
    };
}

fn lies_behind(dir: SheetStrip.Dir, degrees: f64, frame: u8) bool {
    const round = degrees - 360 * @floor(degrees / 360);
    return switch (dir) {
        .up => true,
        .down => false,
        .right, .left => frame == 0 or (round > 100 and round < 312),
    };
}

// how it is held: degrees (0 ahead, 90 down), the hand in px from between his feet, as he faces
// right; behind: he covers it
pub const Hold = struct {
    degrees: f64,
    hand: [2]f64,
    behind: bool,
    beam: ?Beam = null,
    pole: ?Pole = null,
    scythe: ?fallowscythe.Head = null,
};
const Held = struct { side: Hold, side_run: Hold, down: Hold, up: Hold };

// low at his side at level 1, over the shoulder from level 2 on (the picked clips' arms scenes;
// they show him from the side, the other facings are the session's)
const hedgecutter = [3]Held{
    .{
        .side = .{ .degrees = 62, .hand = .{ 7, -6 }, .behind = false },
        .side_run = .{ .degrees = 150, .hand = .{ -3, -6 }, .behind = true },
        .down = .{ .degrees = 118, .hand = .{ -7, -6 }, .behind = false },
        .up = .{ .degrees = 62, .hand = .{ 7, -6 }, .behind = true },
    },
    .{
        .side = .{ .degrees = -128, .hand = .{ 2, -8 }, .behind = true },
        .side_run = .{ .degrees = -150, .hand = .{ 0, -8 }, .behind = true },
        .down = .{ .degrees = -118, .hand = .{ -5, -8 }, .behind = true },
        .up = .{ .degrees = -62, .hand = .{ 5, -8 }, .behind = false },
    },
    .{
        .side = .{ .degrees = -146, .hand = .{ 3, -7 }, .behind = true },
        .side_run = .{ .degrees = -160, .hand = .{ 2, -7 }, .behind = true },
        .down = .{ .degrees = -124, .hand = .{ -5, -8 }, .behind = true },
        .up = .{ .degrees = -56, .hand = .{ 5, -8 }, .behind = false },
    },
};

// over his shoulder at every level: it is broad, not long
const moon: Held = .{
    .side = .{ .degrees = -128, .hand = .{ -1, -11 }, .behind = true },
    .side_run = .{ .degrees = -140, .hand = .{ -1, -10 }, .behind = true },
    .down = .{ .degrees = -118, .hand = .{ -5, -9 }, .behind = true },
    .up = .{ .degrees = -62, .hand = .{ 5, -9 }, .behind = false },
};

// lowered before him, his arm out (the picked clip's arms scene; front and back are its heavy's)
const dreck: Held = .{
    .side = .{ .degrees = dreck_beats.carried, .hand = .{ 6, -8 }, .behind = false },
    .side_run = .{ .degrees = 32, .hand = .{ 6, -8 }, .behind = false },
    .down = .{ .degrees = 62, .hand = .{ -7, -7 }, .behind = false },
    .up = .{ .degrees = -60, .hand = .{ 7, -7 }, .behind = true },
};

/// how he carries it between two blows
pub fn at_rest(player: *const Player) Hold {
    if (player.fighter() == .bridgebreaker) return borne(player);
    if (player.fighter() == .reach) return as_staff(player);
    if (player.fighter() == .fallow) return shouldered(player);
    var held = &hedgecutter[player.gain];
    if (player.fighter() == .moon) held = &moon;
    if (player.fighter() == .dreck) held = &dreck;
    const sway = swayed(player);
    var hold = switch (player.dir) {
        .left, .right => if (player.mode == .run) held.side_run else held.side,
        .down => held.down,
        .up => held.up,
    };
    hold.degrees += sway * 3;
    hold.hand[1] += @round(@abs(sway) * 0.6);
    return hold;
}

// a staff beside him that he sets down as he walks, over his shoulder as he runs
fn as_staff(player: *const Player) Hold {
    const long = herdpole.long[player.gain];
    const paced: u32 = switch (player.mode) {
        .walk => player.mode_ticks / Player.walk_frame_ticks % 6,
        .run => player.mode_ticks / Player.run_frame_ticks % 6,
        .idle, .roll, .attack, .swap, .morph => 0,
    };
    if (player.mode == .run) {
        const knocks: f64 = if (paced % 3 == 1) 1 else 0;
        const shoulder: Pole = .{ .front = long * 0.7, .turned = true };
        return switch (player.dir) {
            .right, .left => .{
                .degrees = -152 + knocks * 4,
                .hand = .{ 5, -9 - knocks },
                .behind = true,
                .pole = shoulder,
            },
            .down => .{
                .degrees = -116 - knocks * 3,
                .hand = .{ -4, -8 - knocks },
                .behind = true,
                .pole = shoulder,
            },
            .up => .{
                .degrees = -64 + knocks * 3,
                .hand = .{ 4, -8 - knocks },
                .behind = false,
                .pole = .{ .front = long * 0.7 },
            },
        };
    }
    const walks = player.mode == .walk;
    const leans: f64 = if (paced < 3) 6 else -5;
    const tilt = if (walks) leans else 0;
    const up: f64 = if (walks and (paced == 2 or paced == 3)) 1 else 0;
    const sets_down = paced < 2 or paced == 5;
    const ahead: f64 = if (walks and sets_down) 1 else 0;
    const front = long - herdpole.carried_butt;
    return switch (player.dir) {
        .right, .left => .{
            .degrees = -90 + tilt,
            .hand = .{ 7 + ahead, -8 - up },
            .behind = false,
            .pole = .{ .front = front },
        },
        .down => .{
            .degrees = -90 - tilt * 0.4,
            .hand = .{ -8, -8 - up },
            .behind = false,
            .pole = .{ .front = front, .turned = true },
        },
        .up => .{
            .degrees = -90 + tilt * 0.4,
            .hand = .{ 8, -9 - up },
            .behind = false,
            .pole = .{ .front = front },
        },
    };
}

// on his shoulder, always: it knocks at each step
fn borne(player: *const Player) Hold {
    const paced: ?u32 = switch (player.mode) {
        .walk => player.mode_ticks / Player.walk_frame_ticks % 6,
        .run => player.mode_ticks / Player.run_frame_ticks % 6,
        .idle, .roll, .attack, .swap, .morph => null,
    };
    const bob: f32 = if (paced) |at| ([6]f32{ 0, 1, 1, 0, 1, 1 })[at] else 0;
    const beat: f32 = @floatFromInt(player.mode_ticks / BladeBeat.film_ticks);
    var pose = bridgebreaker_beats.shouldered(player.gain);
    pose.at[1] -= bob;
    pose.degrees += bob * 1.5 + quick.sin(beat * 0.11) * 1.5;
    if (paced != null) pose.bow = 0.6 * quick.sin(beat * 1.1);
    return .{
        .degrees = pose.degrees,
        .hand = .{ pose.at[0], -pose.at[1] },
        .behind = player.dir != .down,
        .beam = .{ .pose = pose },
    };
}

// the scythe as its level is carried: its head dips with the step
fn shouldered(player: *const Player) Hold {
    const held = fallow_beats.carried(player.gain, player.dir);
    const sway = swayed(player);
    var place = held.place;
    place.degrees += sway;
    var hand = held.hand;
    hand[1] += @round(@abs(sway) * 0.6);
    return .{
        .degrees = 0,
        .hand = hand,
        .behind = held.behind,
        .scythe = place.seen(hand),
    };
}

// how far the step swings it, -3 to 3: none while he stands
fn swayed(player: *const Player) f64 {
    const beat_at: f64 = @floatFromInt(player.mode_ticks / BladeBeat.film_ticks);
    return switch (player.mode) {
        .walk => trig.sin(beat_at * 0.55) * 2,
        .run => trig.sin(beat_at * 0.9) * 3,
        .idle, .roll, .attack, .swap, .morph => 0,
    };
}
