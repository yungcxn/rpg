//! the pirate: his speeds and gauge, a hat a weapon, and the body drawn out of the store

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const player_pace = @import("../pace.zig");
const Kit = @import("../../audio/Kit.zig");
const Player = @import("../../Player.zig");
const art_player = @import("../../art/player.zig");
const pirate_pack = @import("../../art/form/pirate/pack.zig");
const stored = @import("../../art/base/stored.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const fight_form_pirate_anchor = @import("../../fight/form/pirate/anchor.zig");
const fight_form_pirate_cutlass = @import("../../fight/form/pirate/cutlass.zig");
const fight_form_pirate_captain = @import("../../fight/form/pirate/captain.zig");
const recipe = @import("recipe");
const Mixer = @import("engine:audio/Mixer.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const pirate_change = @import("../../art/form/pirate/change.zig");
const player_form_pirate_under = @import("pirate/under.zig");

// the sheet holds no cell of him: what still asks for one gets the human's
pub const row: Form = .{
    .weapon = .flag,
    .sets = .pirate,
    .look = stand_in,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(1.1),
    .run = fixed.sub(2.0),
    .dash = fixed.sub(3.0),
    .dash_cost = 4,
    .dash_goes = .under,
    .idle_ticks = player_pace.idle_frame_ticks,
    .drain = health.part,
    .can_parry = false,
    .lantern = false,
    .digs = false,
    .kit = &kit,
};

const stand_in = blk: {
    var look = art_player.look;
    look.steps = steps;
    break :blk look;
};
// the man in his change is drawn out of the store (view/form/pirate/under.zig)
const levels = [1]Form.Cells{.{ .look = stand_in, .morph = stand_in.idle.get(.down) }};

// his dash is heard where it happens (system/form/pirate/Under.zig)
pub const kit: Kit = .{
    .step = .initDefault(.{}, .{ .grass = .{ .feet = &tread, .gain = tread_gain } }),
    .roll = .{ .gain = 0 },
};
const tread = [2][2]recipe.Id{
    .{ .pirate_walk_boot1, .pirate_walk_boot2 },
    .{ .pirate_walk_run1, .pirate_walk_run2 },
};
const tread_gain = Mixer.gain_of(0.46);

/// the frames a stride's feet come down on, the same in every hat's walk and run
pub const steps = [2]u8{ 0, 4 };

/// one of his frames in the pack's lists: `strip` from `first` on, the one shown
pub const Shown = struct {
    strip: pirate_pack.Strip,
    at: u8,
    // the way this body looks: the gun's turn and leap show him from other sides
    dir: SheetStrip.Dir,
    move: pirate_pack.Move,
    // ticks into that strip
    tick: u32,

    pub fn frame(self: Shown) usize {
        return @as(usize, self.strip.first) + self.at;
    }
};

pub fn facing(dir: SheetStrip.Dir) pirate_pack.Facing {
    return switch (dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

/// his weapon's level, and so his body's
pub fn level(player: *const Player) u2 {
    return @max(1, player.hats.levels.get(player.hats.set));
}

/// what he shows now; a change of form shows him standing
pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    // torn off the hold he shows how
    const tears = player.mode == .attack and player.move == fight_form_pirate_anchor.torn;
    if (player.flinching() and !tears) return posed(player, .hurt, player.reeled -| 1);
    if (player.mode != .roll) {
        if (player_form_pirate_under.skim_frame(player)) |at| return skimming(player, at);
    }
    return switch (player.mode) {
        .idle => standing(player),
        .walk => looped(player, gait(player, .walk, .walk_slung)),
        .run => looped(player, gait(player, .run, .run_slung)),
        .roll => skimming(player, 0),
        .attack => fighting(player, player.mode_ticks),
        .morph => changing(player),
        .swap => posed(player, .swap, player.mode_ticks),
    };
}

// in the frames he is the man he stands there unseen
fn changing(player: *const Player) Shown {
    const way = player_form_pirate_under.way(player);
    const at = pirate_change.shown(way, player_form_pirate_under.change_frame(player)).body;
    const move: pirate_pack.Move = if (way == .into) .rise else .drown;
    return switch (at) {
        .pirate => |frame| framed(player, move, frame),
        .man, .under => posed(player, .idle, 0),
    };
}

fn framed(player: *const Player, move: pirate_pack.Move, at: u8) Shown {
    const strip = strip_of(player, move);
    return .{ .strip = strip, .at = at, .dir = player.dir, .move = move, .tick = at * 2 };
}

fn standing(player: *const Player) Shown {
    if (homing(player)) |ticks| return posed(player, .home, ticks);
    return looped(player, if (player.tired) .tired else .idle);
}

/// what he shows `ticks` into the move he is in
pub fn fighting(player: *const Player, ticks: u32) Shown {
    const drives = player.move == fight_form_pirate_anchor.drives and player.hats.set == .navy;
    // at the first level it has to be home before it goes down again
    if (drives and ticks == 0) if (homing(player)) |gone| return posed(player, .home, gone);
    if (player.hats.set == .feather) {
        const shows = player.niche.cutlass;
        const pose = fight_form_pirate_cutlass.pose(player.move, ticks, player.dir, shows);
        return posed_to(player, pose.move, pose.tick, pose.dir);
    }
    if (player.hats.set == .scarf) {
        const shows = player.niche.captain;
        const pose = fight_form_pirate_captain.pose(player.move, ticks, player.dir, shows);
        return posed_to(player, pose.move, pose.tick, pose.dir);
    }
    const gain = level(player) - 1;
    const pose = fight_form_pirate.pose(player.hats.set, player.move, gain, ticks, .{
        .dir = player.dir,
        .was = player.niche.turned_from orelse player.dir,
        .stage = player.niche.loads,
    });
    const tick = if (pose.move == .steer) player.niche.anchor.steer else pose.tick;
    return posed_to(player, pose.move, tick, pose.dir);
}

// ticks the anchor is on its way back to him
fn homing(player: *const Player) ?u8 {
    return if (player.hats.set == .navy) player.niche.anchor.home else null;
}

// the heavy anchor hangs over his shoulder where it is not dragged
fn gait(player: *const Player, plain: pirate_pack.Move, slung: pirate_pack.Move) pirate_pack.Move {
    return if (player.hats.set == .navy and level(player) == 1) slung else plain;
}

// through the dash and up out of it
fn skimming(player: *const Player, at: u8) Shown {
    const back = player_form_pirate_under.goes_back(player);
    const move: pirate_pack.Move = if (back) .skim_back else .skim;
    return framed(player, move, player_form_pirate_under.skim_frame(player) orelse at);
}

fn strip_of(player: *const Player, move: pirate_pack.Move) pirate_pack.Strip {
    return pirate_pack.table.strip(player.hats.set, level(player), move, facing(player.dir));
}

fn posed(player: *const Player, move: pirate_pack.Move, tick: u32) Shown {
    return posed_to(player, move, tick, player.dir);
}

/// `tick` ticks into a strip of his that looks `dir`
pub fn posed_to(
    player: *const Player,
    move: pirate_pack.Move,
    tick: u32,
    dir: SheetStrip.Dir,
) Shown {
    const strip = pirate_pack.table.strip(player.hats.set, level(player), move, facing(dir));
    var out: Shown = .{
        .strip = strip,
        .at = strip.count - 1,
        .dir = dir,
        .move = move,
        .tick = tick,
    };
    var end: u32 = 0;
    for (pirate_pack.table.ticks[strip.first..][0..strip.count], 0..) |ticks, i| {
        end += ticks;
        if (tick >= end) continue;
        out.at = @intCast(i);
        break;
    }
    return out;
}

fn looped(player: *const Player, move: pirate_pack.Move) Shown {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const round: f64 = @floatFromInt(ticks_of(strip_of(player, move)));
    const ticks: f64 = @floatFromInt(player.mode_ticks);
    return posed(player, move, @intFromFloat(ticks - @floor(ticks / round) * round));
}

fn ticks_of(strip: pirate_pack.Strip) u32 {
    var sum: u32 = 0;
    for (pirate_pack.table.ticks[strip.first..][0..strip.count]) |ticks| sum += ticks;
    return sum;
}

/// px on the screen from his feet to his sword hand, holding something or not
pub fn fist(one: Shown) [2]f32 {
    const hand = pirate_pack.table.hand[one.frame()];
    // no body of the anchor hides it
    if (std.mem.eql(i8, &hand, &pirate_pack.gone)) return .{ 0, -8 };
    const x: f32 = @floatFromInt(hand[0]);
    return .{ if (one.dir == .left) -x else x, @floatFromInt(hand[1]) };
}

/// what his sword hand holds: where the fist is from his feet, px, the angle on the screen (0
/// right, 90 down), how much of the length shows, whether it lies behind him
pub const Grip = struct { fist: [2]f64, degrees: f64, long: f64, behind: bool };

/// null: that hand is empty or not seen
pub fn grip(player: *const Player) ?Grip {
    return gripped(player, shown(player));
}

/// what it holds as he shows `one`
pub fn gripped(player: *const Player, one: Shown) ?Grip {
    const table = &pirate_pack.table;
    const frame = one.frame();
    const angle = table.angle[frame];
    const hand = table.hand[frame];
    if (angle == pirate_pack.empty or std.mem.eql(i8, &hand, &pirate_pack.gone)) return null;
    const left = one.dir == .left;
    const x: f64 = @floatFromInt(hand[0]);
    const degrees: f64 = @floatFromInt(angle);
    const shown_share = @as(f64, @floatFromInt(table.long[frame])) / 100;
    return .{
        .fist = .{ if (left) -x else x, @floatFromInt(hand[1]) },
        .degrees = if (left) 180 - degrees else degrees,
        .long = shown_share * shortened(player, degrees),
        .behind = table.flags[frame] & @backingInt(pirate_pack.Flag.behind) != 0,
    };
}

// from the side the marks hold the pole's angle on the screen, not how much of it shows: a turn
// laid down onto the ground is shorter where it comes towards us
fn shortened(player: *const Player, degrees: f64) f64 {
    if (player.dir == .up or player.dir == .down) return 1;
    const squeezed = 1 - 0.66 * lying(player);
    const aim = std.math.degreesToRadians(degrees);
    const across = trig.cos(aim);
    const down = trig.sin(aim) / squeezed;
    return 1 / @sqrt(across * across + down * down);
}

// how far the flag's round lies on the ground, 0 to 1: it eases there and back
fn lying(player: *const Player) f64 {
    if (player.mode != .attack or player.hats.set != .tricorn) return 0;
    const frame = player.mode_ticks / 2;
    if (player.move == .light1) {
        return 0.55 * if (frame < 14) 1 - rest_of(frame -| 3) else rest_of(frame - 13);
    }
    if (player.move == .light3) {
        return if (frame < 17) 1 - rest_of(frame + 1) else rest_of(frame - 16);
    }
    // the third level's point comes out of the round
    return if (player.move == .light4 and player.gain == 2) rest_of(frame + 1) else 0;
}

// what is left of a way after `frames`, each goes .55 of the rest
fn rest_of(frames: u32) f64 {
    const table = comptime table: {
        var out: [12]f64 = undefined;
        for (&out, 0..) |*left, i| left.* = std.math.pow(f64, 0.45, i);
        break :table out;
    };
    return if (frames < table.len) table[frames] else 0;
}

/// his body with his feet where the figure `placed` stands
pub fn sprite(player: *const Player, placed: layout.Sprite) layout.Sprite {
    const one = shown(player);
    const frame = one.frame();
    const at = stored.stand(placed);
    const table = &pirate_pack.table;
    return stored.standing(at, table.body[frame], table.foot[frame], one.dir == .left);
}

/// the ground point his feet stand on with his body at `pos`
pub fn ground(pos: @Vector(2, i32)) [2]f32 {
    const corner = fixed.px_float(pos);
    return .{ corner[0] + layout.tile_px / 2, corner[1] + 2 * layout.tile_px };
}

test {
    _ = @import("test_pirate.zig");
}
