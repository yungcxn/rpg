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
const base_sheet = @import("../../art/base/sheet.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");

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
// shortcut: he changes as the human stands, until his change is drawn (pirate-morph)
const levels = [1]Form.Cells{.{ .look = stand_in, .morph = stand_in.idle.get(.down) }};

pub const kit: Kit = .{};

/// the frames a stride's feet come down on, the same in every hat's walk and run
pub const steps = [2]u8{ 0, 4 };

/// one of his frames in the pack's lists: `strip` from `first` on, the one shown
pub const Shown = struct {
    strip: pirate_pack.Strip,
    at: u8,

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
    if (player.flinching()) return posed(player, .hurt, player.reeled -| 1);
    return switch (player.mode) {
        .idle => if (landing(player))
            posed(player, .land, player.since_roll)
        else
            looped(player, if (player.tired) .tired else .idle),
        .walk => looped(player, gait(player, .walk, .walk_slung)),
        .run => looped(player, gait(player, .run, .run_slung)),
        .roll => dashing(player),
        .attack => {
            const gain = level(player) - 1;
            const ticks = player.mode_ticks;
            const pose = fight_form_pirate.pose(player.hats.set, player.move, gain, ticks);
            return posed(player, pose.move, pose.tick);
        },
        .morph => posed(player, .idle, 0),
        .swap => posed(player, .swap, player.mode_ticks),
    };
}

// the dash comes to rest in its own frames as long as he then stands
fn landing(player: *const Player) bool {
    return player.since_roll < ticks_of(strip_of(player, .land));
}

// the heavy anchor hangs over his shoulder where it is not dragged
fn gait(player: *const Player, plain: pirate_pack.Move, slung: pirate_pack.Move) pirate_pack.Move {
    return if (player.hats.set == .navy and level(player) == 1) slung else plain;
}

fn dashing(player: *const Player) Shown {
    // away from the way he looks he hops back, the flag before him
    const back = @reduce(.Add, player.roll_vel * player.dir.way()) < 0;
    const strip = strip_of(player, if (back and player.hats.set == .tricorn) .hop else .dash);
    // the frame whose share of the dash has begun, counted up: no divide
    const passed = player.mode_ticks * strip.count;
    var at: u8 = 0;
    while (at + 1 < strip.count and (at + 1) * @as(u32, player.rolling.ticks) <= passed) at += 1;
    return .{ .strip = strip, .at = at };
}

fn strip_of(player: *const Player, move: pirate_pack.Move) pirate_pack.Strip {
    return pirate_pack.table.strip(player.hats.set, level(player), move, facing(player.dir));
}

fn posed(player: *const Player, move: pirate_pack.Move, tick: u32) Shown {
    const strip = strip_of(player, move);
    var end: u32 = 0;
    for (pirate_pack.table.ticks[strip.first..][0..strip.count], 0..) |ticks, i| {
        end += ticks;
        if (tick < end) return .{ .strip = strip, .at = @intCast(i) };
    }
    return .{ .strip = strip, .at = strip.count - 1 };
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

/// what his sword hand holds: where the fist is from his feet, px, the angle on the screen (0
/// right, 90 down), how much of the length shows, whether it lies behind him
pub const Grip = struct { fist: [2]f64, degrees: f64, long: f64, behind: bool };

/// null: that hand is empty or not seen
pub fn grip(player: *const Player) ?Grip {
    const table = &pirate_pack.table;
    const frame = shown(player).frame();
    const angle = table.angle[frame];
    const hand = table.hand[frame];
    if (angle == pirate_pack.empty or std.mem.eql(i8, &hand, &pirate_pack.gone)) return null;
    const left = player.dir == .left;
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
    const frame = shown(player).frame();
    const at = stand(placed);
    const table = &pirate_pack.table;
    return standing(at, table.body[frame], table.foot[frame], player.dir == .left);
}

/// the ground point a figure's feet stand on
pub fn stand(placed: layout.Sprite) [2]f32 {
    const size: layout.Size = @bitCast(placed.size);
    return .{
        placed.x + @as(f32, @floatFromInt(@as(u32, size.w) * layout.tile_px)) / 2,
        placed.y + @as(f32, @floatFromInt(@as(u32, size.h) * layout.tile_px)),
    };
}

/// the ground point his feet stand on with his body at `pos`
pub fn ground(pos: @Vector(2, i32)) [2]f32 {
    const corner = fixed.px_float(pos);
    return .{ corner[0] + layout.tile_px / 2, corner[1] + 2 * layout.tile_px };
}

/// the store's `body` with its feet at `at`
pub fn standing(at: [2]f32, body: u16, foot: [2]i8, flip: bool) layout.Sprite {
    const box = base_sheet.bodies.bodies[body];
    const feet_x: i5 = @intCast(if (flip) -foot[0] else foot[0]);
    const half_w = @as(f32, @floatFromInt(@as(u32, box.w) * layout.tile_px)) / 2;
    const h: f32 = @floatFromInt(@as(u32, box.h) * layout.tile_px);
    var out = layout.body_sprite(
        at[0] - @as(f32, @floatFromInt(feet_x)) - half_w,
        at[1] + @as(f32, @floatFromInt(foot[1])) - h,
        body,
        box.w,
        box.h,
    );
    var cell: layout.Cell = @bitCast(out.cell);
    cell.flip = flip;
    out.cell = @bitCast(cell);
    var size: layout.Size = @bitCast(out.size);
    size.feet_x = feet_x;
    size.feet_up = @intCast(foot[1]);
    out.size = @bitCast(size);
    return out;
}

test {
    _ = @import("test_pirate.zig");
}
