//! the zombie's change, the Old Wound: the sword was in him all along; drawn out again, he lives

const std = @import("std");
const form_pack = @import("form_pack");
const Player = @import("../../../Player.zig");
const player_form_zombie = @import("../zombie.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_pack = @import("../../../art/player/pack.zig");

const Tables = zombie_pack.Tables;
pub const Body = Tables.Of(.change);
pub const Steel = Tables.Of(.changesteel);
pub const Way = Body.Move;

/// ticks a frame of the picked clip stands
pub const frame_ticks = 2;
/// the frames of his ways his chains lie from and are let go at
pub const fettered_at = 26;
pub const let_go_at = 8;

pub fn changes(player: *const Player) bool {
    return player.mode == .morph and player.drawn_id() == .zombie;
}

pub fn way(player: *const Player) Way {
    return if (player.morph_to == .human) .back else .into;
}

/// ticks the change he is in takes
pub fn ticks(player: *const Player) u32 {
    return Body.ticks(
        way(player),
        player_form_zombie.body_level(player),
        player_form_zombie.facing(player),
    );
}

fn tick_of(player: *const Player) u32 {
    return player.mode_ticks -| 1;
}

/// the frame of the clip, from the start of its own way
fn clip_frame(player: *const Player) u32 {
    return tick_of(player) / frame_ticks;
}

/// him, the man he still or again is, his blackthorn
pub fn body(player: *const Player) *const Tables.Frame {
    const strip = Body.strip(
        way(player),
        player_form_zombie.body_level(player),
        player_form_zombie.facing(player),
    );
    return &Tables.frames[strip.first + Tables.frame_at(strip, tick_of(player))];
}

/// the sword, by its own level
pub fn steel(player: *const Player) *const Tables.Frame {
    const same: Steel.Move = switch (way(player)) {
        inline else => |own| @field(Steel.Move, @tagName(own)),
    };
    const strip = Steel.strip(
        same,
        player_form_zombie.sword_level(player),
        player_form_zombie.facing(player),
    );
    return &Tables.frames[strip.first + Tables.frame_at(strip, tick_of(player))];
}

/// the iron is on him: from his knees on, until he draws the sword out
pub fn fettered(player: *const Player) bool {
    const frame = clip_frame(player);
    return switch (way(player)) {
        .into => frame >= fettered_at,
        .back => frame < let_go_at,
    };
}

const men = blk: {
    var out: [player_pack.levels]Body.Layer = undefined;
    for (&out, 1..) |*layer, coat| {
        layer.* = @field(Body.Layer, std.fmt.comptimePrint("man{d}", .{coat}));
    }
    break :blk out;
};

pub const Place = enum { behind, himself, before, nowhere };

/// where a layer of his lies; the man in another coat: nowhere
pub fn place(player: *const Player, layer: u8) Place {
    const named: Body.Layer = @fromBackingInt(@intCast(layer));
    return switch (named) {
        .uthorn => .behind,
        .body => .himself,
        .thorn => .before,
        .man1, .man2, .man3, .man4, .man5 => if (named == men[player.level -| 1])
            .himself
        else
            .nowhere,
    };
}

/// the piece of him the figure is: himself, or the man while nothing of him is there yet
pub fn himself(player: *const Player) *const form_pack.Piece {
    for (Tables.pieces(body(player))) |*piece| {
        if (place(player, piece.layer) == .himself) return piece;
    }
    unreachable;
}

test "body and sword change on one clock, at every level and facing" {
    const t = std.testing;
    for (std.enums.values(Way)) |own| for (std.enums.values(form_pack.Facing)) |facing| {
        const same = std.meta.stringToEnum(Steel.Move, @tagName(own)).?;
        const long = Body.ticks(own, 1, facing);
        try t.expectEqual(@as(u16, if (own == .into) 104 else 64), long);
        for (1..zombie_pack.levels + 1) |level| {
            try t.expectEqual(long, Body.ticks(own, @intCast(level), facing));
            try t.expectEqual(long, Steel.ticks(same, @intCast(level), facing));
        }
    };
}

test "somebody is seen on every frame, in every coat: the man, the zombie or what is between" {
    const t = std.testing;
    const Game = @import("../../../Game.zig");
    var player = Game.init_plain().player;
    player.mode = .morph;
    for ([_]Way{ .into, .back }) |own| for (1..player_pack.levels + 1) |coat| {
        player.form = if (own == .into) .human else .zombie;
        player.morph_to = if (own == .into) .zombie else .human;
        player.level = @intCast(coat);
        for (std.enums.values(@TypeOf(player.dir))) |dir| for (1..ticks(&player) + 1) |tick| {
            player.dir = dir;
            player.mode_ticks = @intCast(tick);
            var seen: usize = 0;
            for (Tables.pieces(body(&player))) |piece| {
                seen += @intFromBool(place(&player, piece.layer) == .himself);
            }
            try t.expect(seen > 0 and seen <= 2);
        };
    };
}
