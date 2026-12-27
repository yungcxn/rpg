//! the dragon: his speeds and gauge, the body drawn out of the store, how far his strips take him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const form_pack = @import("form_pack");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const Kit = @import("../../audio/Kit.zig");
const Player = @import("../../Player.zig");
const art_player = @import("../../art/player.zig");
const stored = @import("../../art/base/stored.zig");
const dragon_pack = @import("../../art/form/dragon/pack.zig");

const Tables = dragon_pack.Tables;
pub const Him = Tables.Of(.him);

// the sheet holds no cell of him: what still asks for one gets the human's
pub const row: Form = .{
    // shortcut: no weapon yet, his attack keys do nothing (dragon-weapons-game)
    .weapon = null,
    .armed = false,
    .look = art_player.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(0.95),
    .run = fixed.sub(1.8),
    // a px: his strip says how many of them a tick of the glide goes
    .dash = fixed.one,
    .dash_cost = 4,
    .dash_goes = .glides,
    .idle_ticks = 60,
    .drain = health.part,
    .can_parry = false,
    .lantern = false,
    .digs = false,
    .kit = &kit,
};

// shortcut: he changes as the human stands, until his change is drawn (dragon-morph)
const levels = [1]Form.Cells{.{
    .look = art_player.look,
    .morph = art_player.look.idle.get(.down),
}};

// shortcut: the human's sounds, until his own are picked (dragon-morph)
const kit: Kit = .{};

/// tenths of a blow his hide keeps off, by his body's level (the user 2026-12-27: his body gives
/// passives only)
const hide = [dragon_pack.levels]u16{ 0, 1, 2 };

/// what his hide leaves of a blow, a scratch stays one
pub fn through_hide(player: *const Player, harm: u16) u16 {
    const tenths = hide[body_level(player) - 1];
    return @intCast((@as(u32, harm) * (10 - tenths) + 9) / 10);
}

// shortcut: the wolf's levels, until his tree has a twig for his body (dragon-morph)
pub fn body_level(player: *const Player) u2 {
    return @intCast(std.math.clamp(player.scariness, 1, dragon_pack.levels));
}

pub fn facing(player: *const Player) form_pack.Facing {
    return switch (player.dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

pub const Shown = struct {
    move: Him.Move,
    strip: form_pack.Strip,
    at: u8,
    tick: u32,

    pub fn frame(self: Shown) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    /// the frame came up with this tick
    pub fn began(self: Shown) bool {
        return self.tick == 0 or Tables.frame_at(self.strip, self.tick - 1) != self.at;
    }

    pub fn hit(self: Shown) ?Him.Hit {
        return Him.blow(self.frame());
    }
};

pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    if (player.flinching()) return posed(player, .hurt, player.dragon.since_struck);
    return switch (player.mode) {
        .walk => looped(player, .walk, player.mode_ticks),
        .run => looped(player, .run, player.mode_ticks),
        .roll => posed(player, .skim, player.mode_ticks),
        .idle, .attack, .swap, .morph => stands(player),
    };
}

// what brought him to a stand plays out as long as he then stands
fn stands(player: *const Player) Shown {
    const dragon = &player.dragon;
    if (dragon.since_struck < ticks_of(player, .hurt)) {
        return posed(player, .hurt, dragon.since_struck);
    }
    if (dragon.halts and player.since_run <= ticks_of(player, .halt)) {
        return posed(player, .halt, player.since_run -| 1);
    }
    const sinks = ticks_of(player, .sinks);
    if (dragon.sunk > sinks) return looped(player, .tired, dragon.sunk - sinks);
    if (dragon.sunk > 0) return posed(player, .sinks, dragon.sunk - 1);
    if (dragon.risen < ticks_of(player, .rises)) return posed(player, .rises, dragon.risen);
    return looped(player, .idle, player.mode_ticks);
}

fn ticks_of(player: *const Player, move: Him.Move) u16 {
    return Him.ticks(move, body_level(player), facing(player));
}

fn posed(player: *const Player, move: Him.Move, tick: u32) Shown {
    const strip = Him.strip(move, body_level(player), facing(player));
    return .{ .move = move, .strip = strip, .at = Tables.frame_at(strip, tick), .tick = tick };
}

fn looped(player: *const Player, move: Him.Move, tick: u32) Shown {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const round: f64 = @floatFromInt(ticks_of(player, move));
    const ticks: f64 = @floatFromInt(tick);
    return posed(player, move, @intFromFloat(ticks - @floor(ticks / round) * round));
}

/// the frames of his walk or run a knuckle comes down on
pub fn contacts(player: *const Player) [2]u8 {
    const strip = Him.strip(
        if (player.mode == .run) .run else .walk,
        body_level(player),
        facing(player),
    );
    var out: [2]u8 = .{ 0, 0 };
    var found: usize = 0;
    for (Tables.frames[strip.first..][0..strip.count], 0..) |*frame, at| {
        if (Him.blow(frame) != .step) continue;
        out[found] = @intCast(at);
        found += 1;
        if (found == out.len) break;
    }
    return out;
}

/// ticks his low glide takes with its landing, the longer the older he is
pub fn glide_ticks(player: *const Player) u16 {
    return ticks_of(player, .skim);
}

/// subpixels his strip carries him ahead this tick: the glide, and where he brakes
pub fn ahead(player: *const Player) i32 {
    const now = shown(player);
    if (now.move != .skim and now.move != .halt) return 0;
    const frame = now.frame();
    const go: f32 = @floatFromInt(@as(i32, frame.go) * fixed.one);
    const tenths: f32 = @floatFromInt(10 * @as(u32, frame.ticks));
    return @intFromFloat(@round(go / tenths));
}

pub fn flips(player: *const Player) bool {
    return player.dir == .left;
}

/// his body in the coat asked for, with his feet where the figure `placed` stands
pub fn sprite(player: *const Player, placed: layout.Sprite, coat: dragon_pack.Coat) layout.Sprite {
    const frame = shown(player).frame();
    var room: [dragon_pack.most_pairs]dragon_pack.Pair = undefined;
    const body = dragon_pack.pairs(frame, &room)[0];
    const piece = switch (coat) {
        .day => body.day,
        .night => body.night,
    };
    return placed_piece(piece, stored.stand(placed), frame.lift, flips(player));
}

/// a piece of a frame `lift` px over the ground point `at`: his shadow stays down there
pub fn placed_piece(piece: form_pack.Piece, at: [2]f32, lift: u8, flip: bool) layout.Sprite {
    const raised = [2]f32{ at[0], at[1] - @as(f32, @floatFromInt(lift)) };
    const drawn = stored.standing(raised, @intCast(piece.body), piece.foot, flip);
    return if (lift == 0) drawn else stored.aloft(drawn, lift);
}

test {
    _ = @import("test_dragon.zig");
    _ = dragon_pack;
}
