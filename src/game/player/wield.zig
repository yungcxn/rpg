//! the weapon drawn by rule in his blow: his body's frame, the hand, the blade's turn and edge

const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Player = @import("../Player.zig");
const Edge = @import("../fight/Edge.zig");
const class = @import("../fight/class.zig");
const combat = @import("../fight/combat.zig");
const fight_weapon_hedgecutter = @import("../fight/weapon/hedgecutter.zig");
const fight_weapon_bridgebreaker = @import("../fight/weapon/bridgebreaker.zig");
const BladeBeat = @import("../art/weapon/BladeBeat.zig");
const Film = @import("../art/weapon/bridgebreaker/Film.zig");
const bridgebreaker_beats = @import("../art/weapon/bridgebreaker/beats.zig");
const Stroke = @import("../art/weapon/hedgecutter/beats.zig").Stroke;
const fight_weapon_moon = @import("../fight/weapon/moon.zig");
const moon_beats = @import("../art/weapon/moon/beats.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

pub const Body = union(enum) {
    blow: struct { arc: SheetStrip.Arc, frame: u8 },
    /// he walks under it
    walks,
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
};

/// the Bridgebreaker as it lies, turns and bends
pub const Beam = struct { pose: Film.Pose, smear: ?Film.Smear = null };

/// the weapon in his hand is drawn by rule, not off the blade store
pub fn is_drawn(player: *const Player) bool {
    const fighter = player.fighter();
    const by_rule = fighter == .hedgecutter or fighter == .bridgebreaker or fighter == .moon;
    return by_rule and player.drawn_id() == .human;
}

/// null: no blow of such a weapon runs
pub fn shown(player: *const Player) ?Shown {
    if (player.mode != .attack or !is_drawn(player)) return null;
    if (player.fighter() == .bridgebreaker) return beamed(player);
    if (player.fighter() == .moon) return stone(player);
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

fn stone_beats(player: *const Player) ?BladeBeat.Move {
    return fight_weapon_moon.drawn(player.move, .of(player.dir));
}

/// px the blow under way has him off the ground
pub fn lift(player: *const Player) f64 {
    if (player.mode != .attack or !is_drawn(player)) return 0;
    if (film(player)) |runs| return runs.at(player.mode_ticks).lift;
    if (player.fighter() != .moon) return 0;
    return (stone_beats(player) orelse return 0).at(player.mode_ticks).lift;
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
    const now = if (player.fighter() == .moon) stone_beats(player) else beats(player);
    return (now orelse return 0).step(player.mode_ticks);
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
pub const Hold = struct { degrees: f64, hand: [2]f64, behind: bool, beam: ?Beam = null };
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

/// how he carries it between two blows
pub fn at_rest(player: *const Player) Hold {
    if (player.fighter() == .bridgebreaker) return borne(player);
    const held = if (player.fighter() == .moon) &moon else &hedgecutter[player.gain];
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

// how far the step swings it, -3 to 3: none while he stands
fn swayed(player: *const Player) f64 {
    const beat_at: f64 = @floatFromInt(player.mode_ticks / BladeBeat.film_ticks);
    return switch (player.mode) {
        .walk => trig.sin(beat_at * 0.55) * 2,
        .run => trig.sin(beat_at * 0.9) * 3,
        .idle, .roll, .attack, .swap, .morph => 0,
    };
}
