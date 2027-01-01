//! the zombie: his speeds and gauge, the body drawn out of the store, how far his strips take him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const form_pack = @import("form_pack");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const Kit = @import("../../audio/Kit.zig");
const Player = @import("../../Player.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const art_player = @import("../../art/player.zig");
const stored = @import("../../art/base/stored.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");
const fight_form_zombie = @import("../../fight/form/zombie.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const player_form_zombie_door = @import("zombie/door.zig");
const player_form_zombie_shovel = @import("zombie/shovel.zig");
const player_form_zombie_telly = @import("zombie/telly.zig");
const player_form_zombie_arm = @import("zombie/arm.zig");
const player_form_zombie_irons = @import("zombie/irons.zig");
const player_form_zombie_gallows = @import("zombie/gallows.zig");
const player_form_zombie_candelabra = @import("zombie/candelabra.zig");
const player_form_zombie_plough = @import("zombie/plough.zig");
const player_form_zombie_casket = @import("zombie/casket.zig");
const player_form_zombie_old_wound = @import("zombie/old_wound.zig");
const places = @import("../../art/form/zombie/places.zig");
const sunk_sword = @import("../../art/form/zombie/sunk_sword.zig");

const Tables = zombie_pack.Tables;
pub const Him = Tables.Of(.him);
pub const Steel = Tables.Of(.himsteel);
const lurch = fight_form_zombie.lurch;

// the sheet holds no cell of him: what still asks for one gets the human's
pub const row: Form = .{
    .weapon = .driven,
    .sets = .zombie,
    .look = stand_in,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(20.0 / 24.0),
    .run = fixed.sub(28.0 / 18.0),
    // a px: his strip says how many of them a tick of the lurch goes
    .dash = fixed.one,
    .dash_ticks = lurch.ticks,
    .dash_cost = 4,
    .dash_goes = .falls,
    .idle_ticks = 60,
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
// his change is pictures of its own: zombie/old_wound.zig
const levels = [1]Form.Cells{.{ .look = stand_in, .morph = art_player.look.idle.get(.down) }};

const kit: Kit = .{ .roll = .{ .gain = 0 }, .cries = &cries, .gasps = &gasps };
const cries: Kit.Cries = .{
    .blow = .{
        .{ .zombie_blow_1, .zombie_blow_2, .zombie_blow_3 },
        .{ .zombie_blow_1_b, .zombie_blow_2_b, .zombie_blow_3_b },
    },
    .last = .{ .zombie_last_great_1, .zombie_last_great_2, .zombie_last_great_3 },
    // as all of his (system/form/zombie/own_sounds.zig)
    .gain = Mixer.gain_of(0.65),
};

// out of breath the hole whistles, seldom (the user 2026-12-31: "really rare")
const gasps: Kit.Gasps = .{
    .sounds = .{
        .{ .zombie_tired_1, .zombie_tired_2, .zombie_tired_3 },
        .{ .zombie_tired_1_b, .zombie_tired_2_b, .zombie_tired_3_b },
    },
    .every = 15 * 60,
    .gain = cries.gain,
};

/// the frames his feet come down on: the good one's quick step, the other as it is pulled up
const steps = [2]u8{ 4, 11 };
const leaps = [2]u8{ 2, 7 };

pub fn contacts(player: *const Player) [2]u8 {
    return if (player.mode == .run) leaps else steps;
}

pub const Shown = struct {
    /// a move of his own, null: one of the weapon he has
    move: ?Him.Move,
    sheet: places.Sheet = .him,
    level: u2,
    facing: form_pack.Facing,
    strip: form_pack.Strip,
    at: u8,
    tick: u32,

    pub fn frame(self: Shown) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    /// the picture of the sword in his back at that tick, as it sits in him at rest; null: a move
    /// of the sword's, none is drawn of it
    pub fn at_rest(self: Shown, level: u2) ?*const Tables.Frame {
        const same: Steel.Move = switch (self.move orelse return null) {
            inline else => |move| @field(Steel.Move, @tagName(move)),
        };
        const strip = Steel.strip(same, level, self.facing);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.tick)];
    }
};

/// the same strip at an earlier tick of it
pub fn earlier(now: Shown, tick: u32) Shown {
    var out = now;
    out.tick = tick;
    out.at = Tables.frame_at(now.strip, tick);
    return out;
}

/// the sword as it goes through him now
pub fn blade(player: *const Player, now: Shown, tick: u64) sunk_sword.Now {
    const first = switch (now.sheet) {
        .him => first_of(Him, now.level),
        .sword => first_of(driven.Strips, now.level),
        .door => first_of(player_form_zombie_door.Body, now.level),
        .shovel => first_of(player_form_zombie_shovel.Body, now.level),
        .telly => first_of(player_form_zombie_telly.Body, now.level),
        .arm => first_of(player_form_zombie_arm.Body, now.level),
        .irons => first_of(player_form_zombie_irons.Body, now.level),
        .gallows => first_of(player_form_zombie_gallows.Body, now.level),
        .candle => first_of(player_form_zombie_candelabra.Body, now.level),
        .plough => first_of(player_form_zombie_plough.Body, now.level),
        .box => first_of(player_form_zombie_casket.Body, now.level),
    };
    const place = places.row(now.sheet, now.level, now.strip.first + now.at - first);
    return .{
        .level = sword_level(player),
        .facing = looks(player, now),
        .place = .{
            .at = place.at,
            .lean = place.lean,
            .turn = place.turn,
            .high = place.high,
            .dug = place.dug,
            .notch = place.notch,
            .stood = place.stood,
            .sheer = place.sheer,
        },
        .out = player.zombie.out,
        .hot = player.zombie.gleams > 0,
        .clock = @truncate(tick / 2),
    };
}

// the first frame of a sheet's level: its strips lie one after the other
pub fn first_of(comptime Strips: type, level: u2) u16 {
    const first = comptime blk: {
        @setEvalBranchQuota(100_000);
        var out: [zombie_pack.levels]u16 = @splat(std.math.maxInt(u16));
        for (&out, 1..) |*least, own| for (std.enums.values(Strips.Move)) |move| {
            for (std.enums.values(form_pack.Facing)) |side| {
                const strip = Strips.strip(move, own, side);
                if (strip.count > 0) least.* = @min(least.*, strip.first);
            }
        };
        break :blk out;
    };
    return first[level - 1];
}

pub fn sword_level(player: *const Player) u2 {
    return player.zombie.held.levels.get(.sword);
}

pub fn body_level(player: *const Player) u2 {
    return player.zombie.body;
}

pub fn facing(player: *const Player) form_pack.Facing {
    return switch (player.dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    if (player.fighter() == .door) if (player_form_zombie_door.shown(player)) |his| return his;
    if (player.fighter() == .shovel) return player_form_zombie_shovel.shown(player);
    if (player.fighter() == .telly) if (player_form_zombie_telly.shown(player)) |his| return his;
    if (player.fighter() == .arm) return player_form_zombie_arm.shown(player);
    if (player.fighter() == .irons) if (player_form_zombie_irons.shown(player)) |his| return his;
    if (player.fighter() == .gallows) return player_form_zombie_gallows.shown(player);
    if (player.fighter() == .candelabra) return player_form_zombie_candelabra.shown(player);
    if (player.fighter() == .plough) return player_form_zombie_plough.shown(player);
    if (player.fighter() == .casket) if (player_form_zombie_casket.shown(player)) |his| return his;
    return switch (player.mode) {
        .walk => looped(player, .walk),
        .run => looped(player, .run),
        .roll => if (player.mode_ticks < lurch.falls)
            posed(player, .dash, player.mode_ticks)
        else
            posed(player, .land, player.mode_ticks - lurch.falls),
        .attack => fights(player),
        .idle, .swap, .morph => stands(player),
    };
}

fn fights(player: *const Player) Shown {
    const pose = driven.pose(player.move, player.mode_ticks, player.gain);
    const strip = driven.Strips.strip(pose.move, body_level(player), facing(player));
    return .{
        .move = null,
        .sheet = .sword,
        .level = body_level(player),
        .facing = facing(player),
        .strip = strip,
        .at = Tables.frame_at(strip, pose.tick),
        .tick = pose.tick,
    };
}

// what brought him to a stand plays out as long as he then stands
fn stands(player: *const Player) Shown {
    const risen = @as(u32, player.since_roll) + lurch.rises;
    if (risen < ticks_of(player, .land)) return posed(player, .land, risen);
    const since_struck = player.zombie.since_struck;
    if (since_struck < ticks_of(player, .hurt)) return posed(player, .hurt, since_struck);
    const halting = player.zombie.halts and player.since_run <= ticks_of(player, .halt);
    if (halting) return posed(player, .halt, player.since_run -| 1);
    return looped(player, if (player.tired) .tired else .idle);
}

/// ticks a blow shows on him as he stands
pub fn hurt_ticks(player: *const Player) u16 {
    return ticks_of(player, .hurt);
}

fn ticks_of(player: *const Player, move: Him.Move) u16 {
    return Him.ticks(move, body_level(player), facing(player));
}

pub fn posed(player: *const Player, move: Him.Move, tick: u32) Shown {
    const strip = Him.strip(move, body_level(player), facing(player));
    return .{
        .move = move,
        .level = body_level(player),
        .facing = facing(player),
        .strip = strip,
        .at = Tables.frame_at(strip, tick),
        .tick = tick,
    };
}

pub fn looped(player: *const Player, move: Him.Move) Shown {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const round: f64 = @floatFromInt(ticks_of(player, move));
    const ticks: f64 = @floatFromInt(player.mode_ticks);
    return posed(player, move, @intFromFloat(ticks - @floor(ticks / round) * round));
}

/// px a tick the frame of that tick of its strip carries him
pub fn gone(now: Shown, tick: u32) f64 {
    const frame = earlier(now, tick).frame();
    const tenths: f64 = @floatFromInt(10 * @as(u32, frame.ticks));
    return @as(f64, @floatFromInt(frame.go)) / tenths;
}

/// subpixels the frame shown carries him ahead this tick
pub fn ahead(player: *const Player) i32 {
    if (player.fighter() == .arm and player_form_zombie_arm.stays(player)) return 0;
    if (player.fighter() == .irons and player_form_zombie_irons.stays(player)) return 0;
    if (player.fighter() == .casket and player.mode == .attack) return 0;
    const frame = shown(player).frame();
    const go: f32 = @floatFromInt(@as(i32, frame.go) * fixed.one);
    const tenths: f32 = @floatFromInt(10 * @as(u32, frame.ticks));
    // who he pushes is heavy
    const pushed: f32 = if (player.zombie.pushes) 0.6 else 1;
    const dragged = if (player.fighter() == .plough) player_form_zombie_plough.pace(player) else 1;
    return @intFromFloat(@round(go * pushed * dragged / tenths));
}

/// the way he looks in the picture shown
fn looks(player: *const Player, now: Shown) form_pack.Facing {
    return switch (now.sheet) {
        .shovel => player_form_zombie_shovel.looks(player),
        .telly => player_form_zombie_telly.looks(player),
        .irons => player_form_zombie_irons.looks(player),
        .gallows => player_form_zombie_gallows.looks(player),
        .candle => player_form_zombie_candelabra.looks(player),
        .plough => player_form_zombie_plough.looks(player),
        .him, .sword, .door, .arm, .box => now.facing,
    };
}

/// the picture shown is turned over; the sword goes through him turned over
pub fn flips(player: *const Player) bool {
    if (player.fighter() == .shovel) return player_form_zombie_shovel.flips(player);
    if (player.fighter() == .telly) return player_form_zombie_telly.flips(player);
    if (player.fighter() == .irons) return player_form_zombie_irons.flips(player);
    if (player.fighter() == .candelabra) return player_form_zombie_candelabra.flips(player);
    if (player.fighter() == .plough) return player_form_zombie_plough.flips(player);
    return player.dir == .left;
}
pub fn sword_flips(player: *const Player) bool {
    if (player.fighter() == .shovel) return player_form_zombie_shovel.looks_left(player);
    if (player.fighter() == .telly) return player_form_zombie_telly.looks_left(player);
    if (player.fighter() == .irons) return player_form_zombie_irons.looks_left(player);
    if (player.fighter() == .gallows) return player_form_zombie_gallows.looks_left(player);
    if (player.fighter() == .candelabra) return player_form_zombie_candelabra.looks_left(player);
    if (player.fighter() == .plough) return player_form_zombie_plough.looks_left(player);
    return player.dir == .left;
}

/// his sheets' layers: the last one only where his hands lie over what he holds
pub const Layer = player_form_zombie_shovel.Body.Layer;

/// a layer of any sheet of his, by its name
pub fn layer(now: Shown, piece: form_pack.Piece) Layer {
    return switch (now.sheet) {
        .him => named_as_his(Him.Layer, piece.layer),
        .shovel => @fromBackingInt(@intCast(piece.layer)),
        .sword => named_as_his(driven.Strips.Layer, piece.layer),
        .door => named_as_his(player_form_zombie_door.Body.Layer, piece.layer),
        .telly => named_as_his(player_form_zombie_telly.Body.Layer, piece.layer),
        .arm => named_as_his(player_form_zombie_arm.Body.Layer, piece.layer),
        .irons => named_as_his(player_form_zombie_irons.Body.Layer, piece.layer),
        .gallows => named_as_his(player_form_zombie_gallows.Body.Layer, piece.layer),
        .candle => named_as_his(player_form_zombie_candelabra.Body.Layer, piece.layer),
        .plough => named_as_his(player_form_zombie_plough.Body.Layer, piece.layer),
        .box => named_as_his(player_form_zombie_casket.Body.Layer, piece.layer),
    };
}

fn named_as_his(comptime Own: type, own: u8) Layer {
    return switch (@as(Own, @fromBackingInt(@intCast(own)))) {
        inline else => |named| @field(Layer, @tagName(named)),
    };
}

// ticks he is white once a blow met him
const flash_ticks = 4;

/// his body with his feet where the figure `placed` stands
pub fn sprite(player: *const Player, placed: layout.Sprite) layout.Sprite {
    const at = stored.stand(placed);
    if (player_form_zombie_old_wound.changes(player)) {
        const himself = player_form_zombie_old_wound.himself(player).*;
        return flashed(player, placed_piece(himself, at, player.dir == .left));
    }
    const now = shown(player);
    for (Tables.pieces(now.frame())) |piece| {
        if (layer(now, piece) != .body) continue;
        return flashed(player, placed_piece(piece, at, flips(player)));
    }
    unreachable;
}

/// a blow has just met him: white between his lines
pub fn flashes(player: *const Player) bool {
    return player.zombie.since_struck < flash_ticks;
}

/// a piece of him, white between its lines as a blow meets him
pub fn flashed(player: *const Player, drawn: layout.Sprite) layout.Sprite {
    return if (flashes(player)) white(drawn) else drawn;
}

/// white between its lines
pub fn white(drawn: layout.Sprite) layout.Sprite {
    var out = drawn;
    var sheet_cell: layout.Cell = @bitCast(drawn.cell);
    sheet_cell.tint = @backingInt(palette.Tint.flash);
    out.cell = @bitCast(sheet_cell);
    return out;
}

/// a piece of a frame with his feet at `at`
pub fn placed_piece(piece: form_pack.Piece, at: [2]f32, flip: bool) layout.Sprite {
    return stored.standing(at, @intCast(piece.body), piece.foot, flip);
}

test {
    _ = @import("test_zombie.zig");
    _ = zombie_pack;
    _ = player_form_zombie_door;
    _ = player_form_zombie_shovel;
    _ = player_form_zombie_telly;
    _ = player_form_zombie_arm;
    _ = player_form_zombie_irons;
    _ = player_form_zombie_gallows;
    _ = player_form_zombie_candelabra;
    _ = player_form_zombie_plough;
    _ = player_form_zombie_casket;
    _ = player_form_zombie_old_wound;
    _ = @import("../../art/form/zombie/lampstand.zig");
    _ = @import("../../art/form/zombie/lampstand_px.zig");
    _ = @import("../../art/form/zombie/ploughshare.zig");
    _ = @import("../../art/form/zombie/ploughshare_px.zig");
    _ = @import("../../art/form/zombie/nailed_box.zig");
    _ = @import("../../art/form/zombie/nailed_box_px.zig");
    _ = @import("../../art/form/zombie/tube_glass.zig");
    _ = @import("../../art/form/zombie/guest.zig");
    _ = @import("../../art/form/zombie/loose_arm.zig");
    _ = @import("../../art/form/zombie/static.zig");
}
