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
const alien_arms = @import("../../fight/form/alien/arms.zig");
const form_pack = @import("form_pack");
const player_form_alien_mantis = @import("alien/mantis.zig");
const player_form_alien_lure = @import("alien/lure.zig");
const player_form_alien_colony = @import("alien/colony.zig");
const player_form_alien_plumb = @import("alien/plumb.zig");
const player_form_alien_shard = @import("alien/shard.zig");
const player_form_alien_nerve = @import("alien/nerve.zig");
const stored = @import("../../art/base/stored.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const player_form_alien_change = @import("alien/change.zig");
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
// his change is drawn px by px (form/alien/change.zig)
const levels = [1]Form.Cells{.{
    .look = art_player.look,
    .morph = art_player.look.idle.get(.down),
}};

// his leap sings itself (system/weapon/RedArms/Pipes.zig)
pub const kit: Kit = .{ .roll = .{ .gain = 0 } };

const Tables = alien_pack.Tables;
const Arms = Tables.Of(.arms);

/// one of his frames: `strip` in the pack's list, the one shown
pub const Shown = struct {
    set: fight_form_alien.Set,
    /// what moves his limbs, null: they are in his picture
    limbed: ?Arms.Move,
    level: u2,
    facing: form_pack.Facing,
    strip: form_pack.Strip,
    at: u8,
    /// the layer that is him in a sheet of the Shard's, each has its own
    body: u8 = 0,

    pub fn frame(self: Shown) *const Tables.Frame {
        return &Tables.frames[self.strip.first + self.at];
    }

    /// Red Arms' arms and legs in frame `at` of it
    pub fn limbs(self: Shown, at: usize) alien_limbs.Frame {
        return alien_limbs.frame(self.limbed.?, self.level, self.facing, at);
    }
};

/// his weapon's level, and so his body's
pub fn level(player: *const Player) u2 {
    // the gain is the man's weapon's until he is the alien
    if (player.form != .alien) return player.alien.held_level();
    return @min(player.gain + 1, alien_pack.levels);
}

pub fn shown(player: *const Player) Shown {
    return switch (player.alien.held.set) {
        .arms => limbed(player),
        .mantis => player_form_alien_mantis.shown(player),
        .lure => player_form_alien_lure.shown(player),
        .colony => player_form_alien_colony.shown(player),
        .plumb => player_form_alien_plumb.shown(player),
        .shard => player_form_alien_shard.shown(player),
        .nerve => player_form_alien_nerve.shown(player),
    };
}

/// subpixels the frame shown carries him ahead this tick; null: his weapon goes at an even pace
pub fn ahead(player: *const Player) ?i32 {
    switch (player.alien.held.set) {
        .arms => return null,
        .mantis => {},
        // their gaits are drawn at the even pace
        .lure, .colony, .plumb => if (player.mode == .walk or player.mode == .run) return null,
        .shard => {
            if (player.mode == .walk or player.mode == .run) return null;
            if (player.alien.shard.drives) |far| return far;
        },
        // but for his dash he goes at an even pace
        .nerve => if (player.mode != .roll) return null,
    }
    const now = shown(player).frame();
    const go: f32 = @floatFromInt(@as(i32, now.go) * fixed.one);
    const tenths: f32 = @floatFromInt(10 * @as(u32, now.ticks));
    return @intFromFloat(@round(go / tenths));
}

fn limbed(player: *const Player) Shown {
    if (player.grip != null) return posed(player, Arms, .hurt, 0);
    if (player.flinching()) return posed(player, Arms, .hurt, player.reeled -| 1);
    return switch (player.mode) {
        .idle => rests(player),
        .walk => looped(player, Arms, .walk),
        .run => looped(player, Arms, .run),
        .roll => posed(player, Arms, .dash, dashed(player)),
        .attack => {
            const now = alien_arms.pose(player.move, player.mode_ticks, player.gain);
            return posed(player, Arms, now.move, now.tick);
        },
        .swap => posed(player, Arms, .idle, 0),
        .morph => posed(player, Arms, .idle, stood(player, ticks_of(player, .idle))),
    };
}

/// the tick of his rest, `whole` long: out of the seam he stands so that the change ends as it
/// begins
pub fn stood(player: *const Player, whole: u32) u32 {
    if (player_form_alien_change.is_back(player)) return 0;
    return whole -| (player_form_alien_change.into_ticks -| player.mode_ticks);
}

// a dash and a run come to rest in frames of their own as long as he then stands
fn rests(player: *const Player) Shown {
    const since_roll = player.since_roll;
    if (since_roll < ticks_of(player, .land)) return posed(player, Arms, .land, since_roll);
    const halts = player.since_run <= ticks_of(player, .halt);
    if (halts) return posed(player, Arms, .halt, player.since_run -| 1);
    return looped(player, Arms, if (player.tired) .tired else .idle);
}

pub fn facing(player: *const Player) form_pack.Facing {
    return switch (player.dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

fn ticks_of(player: *const Player, move: Arms.Move) u16 {
    return Arms.ticks(move, level(player), facing(player));
}

pub fn posed(player: *const Player, comptime Strips: type, move: Strips.Move, tick: u32) Shown {
    const strip = Strips.strip(move, level(player), facing(player));
    return .{
        .set = player.alien.held.set,
        .limbed = if (Strips == Arms) move else null,
        .level = level(player),
        .facing = facing(player),
        .strip = strip,
        .at = Tables.frame_at(strip, tick),
    };
}

pub fn looped(player: *const Player, comptime Strips: type, move: Strips.Move) Shown {
    const whole = Strips.ticks(move, level(player), facing(player));
    return posed(player, Strips, move, round_of(player.mode_ticks, whole));
}

/// `tick` round and round through `whole`
pub fn round_of(tick: u32, whole: u16) u32 {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const round: f64 = @floatFromInt(whole);
    const ticks: f64 = @floatFromInt(tick);
    return @intFromFloat(ticks - @floor(ticks / round) * round);
}

fn dashed(player: *const Player) u32 {
    const share = @as(f32, @floatFromInt(player.mode_ticks)) /
        @as(f32, @floatFromInt(player.rolling.ticks));
    return @intFromFloat(share * @as(f32, @floatFromInt(ticks_of(player, .dash))));
}

/// the picture of him himself, without what is before or behind him; null: none
pub fn body_of(now: Shown) ?form_pack.Piece {
    for (Tables.pieces(now.frame())) |piece| {
        const own = switch (now.set) {
            .arms, .lure, .colony, .nerve => true,
            .mantis => piece.layer == mantis_body,
            .plumb => piece.layer == plumb_body or piece.layer == plumb_trunk,
            .shard => piece.layer == now.body,
        };
        if (own) return piece;
    }
    return null;
}
const mantis_body = Tables.layer_named(.mantis, "body").?;
// in pieces his trunk is the figure, the others hang round it
const plumb_body = Tables.layer_named(.plumb, "body").?;
const plumb_trunk = Tables.layer_named(.plumb, "trunk").?;

/// his body with his feet where the figure `placed` stands
pub fn sprite(player: *const Player, placed: layout.Sprite) layout.Sprite {
    const now = shown(player);
    const frame = now.frame();
    const body = body_of(now);
    // unseen he is drawn px by px
    const veiled = player.form == .alien and player.alien.mantis.veil > 0;
    if (body == null or veiled or player_form_alien_change.hidden(player)) {
        var none = placed;
        none.cell = cell.empty;
        return none;
    }
    var drawn = stored.standing(
        stored.stand(placed),
        @intCast(body.?.body),
        body.?.foot,
        player.dir == .left,
    );
    if (now.set == .nerve) drawn.x += player_form_alien_nerve.trembles(player);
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

test "with every weapon of his he gets ahead as he walks and runs" {
    const t = std.testing;
    for (std.enums.values(fight_form_alien.Set)) |set| for (1..alien_pack.levels + 1) |worn| {
        var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
        player.form = .alien;
        player.alien.held.set = set;
        player.alien.held.levels.set(set, @intCast(worn));
        player.gain = @intCast(worn - 1);
        for ([_]Player.Mode{ .walk, .run }) |mode| {
            player.mode = mode;
            var gone: i32 = 0;
            for (0..48) |tick| {
                player.mode_ticks = @intCast(tick);
                gone += ahead(&player) orelse row.walk;
            }
            try t.expect(gone > 24 * fixed.one);
        }
    };
}

test {
    _ = player_form_alien_mantis;
    _ = player_form_alien_lure;
    _ = player_form_alien_colony;
    _ = player_form_alien_shard;
    _ = @import("../../art/form/alien/test_limb.zig");
    _ = @import("../../art/form/alien/test_rig.zig");
    _ = @import("../../art/form/alien/lure/test_pen.zig");
    _ = player_form_alien_nerve;
    _ = @import("../../art/form/alien/test_nerve_pen.zig");
    _ = @import("../../art/form/alien/NerveCanvas.zig");
    _ = @import("../../art/form/alien/Filament.zig");
    _ = @import("../../art/form/alien/Unseen.zig");
    _ = @import("../../art/form/alien/test_plumb_pen.zig");
    _ = @import("../../art/form/alien/plumb_frames.zig");
    _ = @import("../../art/form/alien/scales.zig");
    _ = @import("../../art/form/alien/shard_numbers.zig");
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
