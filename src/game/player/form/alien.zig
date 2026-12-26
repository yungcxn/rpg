//! the alien: his speeds and gauge, and the body drawn out of the store

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const fight_form_alien = @import("../../fight/form/alien.zig");
const player_pace = @import("../pace.zig");
const Kit = @import("../../audio/Kit.zig");
const Player = @import("../../Player.zig");
const art_player = @import("../../art/player.zig");
const alien_pack = @import("../../art/form/alien/pack.zig");
const alien_limbs = @import("../../art/form/alien/limbs.zig");
const stored = @import("../../art/base/stored.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");

// the sheet holds no cell of him: what still asks for one gets the human's
pub const row: Form = .{
    .weapon = .redarms,
    .sets = .alien,
    .look = art_player.look,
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
// shortcut: he changes as the human stands, until his change is drawn (alien-morph)
const levels = [1]Form.Cells{.{
    .look = art_player.look,
    .morph = art_player.look.idle.get(.down),
}};

pub const kit: Kit = .{};

const Tables = alien_pack.Tables;
const Arms = Tables.Of(.arms);

/// one of his frames: `strip` in the pack's list, the one shown
pub const Shown = struct {
    move: Arms.Move,
    level: u2,
    facing: @import("form_pack").Facing,
    strip: @import("form_pack").Strip,
    at: u8,

    pub fn frame(self: Shown) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    /// his arms and legs in frame `at` of it
    pub fn limbs(self: Shown, at: usize) alien_limbs.Frame {
        return alien_limbs.frame(self.move, self.level, self.facing, at);
    }
};

/// his weapon's level, and so his body's
pub fn level(player: *const Player) u2 {
    return @min(player.gain + 1, alien_pack.levels);
}

pub fn shown(player: *const Player) Shown {
    if (player.grip != null) return posed(player, .hurt, 0);
    if (player.flinching()) return posed(player, .hurt, player.reeled -| 1);
    return switch (player.mode) {
        .idle => rests(player),
        .walk => looped(player, .walk),
        .run => looped(player, .run),
        .roll => posed(player, .dash, dashed(player)),
        .attack => strikes(player),
        .swap, .morph => posed(player, .idle, 0),
    };
}

fn strikes(player: *const Player) Shown {
    const now = switch (player.alien.held.set) {
        inline else => |set| fight_form_alien.files.get(set).pose(
            player.move,
            player.mode_ticks,
            player.gain,
        ),
    };
    return posed(player, now.move, now.tick);
}

// a dash and a run come to rest in frames of their own as long as he then stands
fn rests(player: *const Player) Shown {
    if (player.since_roll < ticks_of(player, .land)) return posed(player, .land, player.since_roll);
    const halts = player.since_run <= ticks_of(player, .halt);
    if (halts) return posed(player, .halt, player.since_run -| 1);
    return looped(player, if (player.tired) .tired else .idle);
}

fn facing(player: *const Player) @import("form_pack").Facing {
    return switch (player.dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

fn ticks_of(player: *const Player, move: Arms.Move) u16 {
    return Arms.ticks(move, level(player), facing(player));
}

fn posed(player: *const Player, move: Arms.Move, tick: u32) Shown {
    const strip = Arms.strip(move, level(player), facing(player));
    return .{
        .move = move,
        .level = level(player),
        .facing = facing(player),
        .strip = strip,
        .at = Tables.frame_at(strip, tick),
    };
}

fn looped(player: *const Player, move: Arms.Move) Shown {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const round: f64 = @floatFromInt(ticks_of(player, move));
    const ticks: f64 = @floatFromInt(player.mode_ticks);
    return posed(player, move, @intFromFloat(ticks - @floor(ticks / round) * round));
}

fn dashed(player: *const Player) u32 {
    const share = @as(f32, @floatFromInt(player.mode_ticks)) /
        @as(f32, @floatFromInt(player.rolling.ticks));
    return @intFromFloat(share * @as(f32, @floatFromInt(ticks_of(player, .dash))));
}

/// his body with his feet where the figure `placed` stands
pub fn sprite(player: *const Player, placed: layout.Sprite) layout.Sprite {
    const frame = shown(player).frame();
    const pieces = Tables.pieces(frame);
    if (pieces.len == 0) {
        var none = placed;
        none.cell = cell.empty;
        return none;
    }
    const body = pieces[0];
    const drawn = stored.standing(
        stored.stand(placed),
        @intCast(body.body),
        body.foot,
        player.dir == .left,
    );
    return stored.aloft(drawn, frame.lift);
}

test "every gait of his at every level and side shows him, and goes on through its frames" {
    const t = std.testing;
    for (1..alien_pack.levels + 1) |worn| for (std.enums.values(SheetStrip.Dir)) |dir| {
        var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
        player.form = .alien;
        player.gain = @intCast(worn - 1);
        player.dir = dir;
        for ([_]Player.Mode{ .idle, .walk, .run, .roll }) |mode| {
            player.mode = mode;
            var seen: std.StaticBitSet(256) = .empty;
            const ticks: u32 = if (mode == .roll) player.rolling.ticks else 180;
            for (0..ticks) |tick| {
                player.mode_ticks = @intCast(tick);
                const now = shown(&player);
                try t.expect(Tables.pieces(now.frame()).len == 1);
                seen.set(now.at);
            }
            try t.expect(seen.count() > 5);
        }
    };
}

test {
    _ = @import("../../art/form/alien/test_limb.zig");
    _ = @import("../../art/form/alien/test_rig.zig");
}

test "a run ends in his halt, then he stands" {
    const t = std.testing;
    var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
    player.form = .alien;
    player.since_run = 1;
    const halt = Arms.strip(.halt, 1, facing(&player));
    try t.expectEqual(halt, shown(&player).strip);
    player.since_run = ticks_of(&player, .halt) + 1;
    try t.expectEqual(Arms.strip(.idle, 1, facing(&player)), shown(&player).strip);
}
