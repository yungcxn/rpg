//! the werewolf: his speeds and gauge, the body drawn out of the store, and his sounds

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const Player = @import("../../Player.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const WolfStand = @import("../../fight/form/wolf/Stand.zig");
const FightFormWolfChange = @import("../../fight/form/wolf/Change.zig");
const Kit = @import("../../audio/Kit.zig");
const art_player = @import("../../art/player.zig");
const stored = @import("../../art/base/stored.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const Mixer = @import("engine:audio/Mixer.zig");

// the sheet holds no cell of him: what still asks for one gets the human's
pub const row: Form = .{
    .weapon = .claws,
    .sets = .wolf,
    .look = stand_in,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = fixed.sub(1.4),
    .run = fixed.sub(2.4),
    // 60 px in his dash's ticks, as it is drawn
    .dash = fixed.sub(60.0 / 22.0),
    .dash_ticks = 22,
    .dash_cost = 3,
    .idle_ticks = 60,
    .drain = health.part,
    .can_parry = false,
    .lantern = false,
    .digs = true,
    .kit = &kit,
};

const stand_in = blk: {
    var look = art_player.look;
    look.steps = steps;
    break :blk look;
};
const levels = [1]Form.Cells{.{ .look = stand_in, .morph = stand_in.idle.get(.down) }};

/// the frames his paws come down on: walking left and right, galloping the front two, the hind
const steps = [2]u8{ 0, 5 };
const gallop = [2]u8{ 1, 6 };

pub fn contacts(player: *const Player) [2]u8 {
    return if (player.mode == .run) gallop else steps;
}

/// one of his frames: `strip` of a sheet, the one shown
pub const Shown = struct {
    sheet: wolf_pack.Sheet,
    strip: wolf_pack.Strip,
    at: u8,
    own_layer: u8,
    /// the level of the weapon he shows in it
    level: u2,
    /// `strip` as his body wears it, null: the body it is drawn with is of his level
    worn: ?wolf_pack.Strip,
    tick: u32,

    /// what the rules read of it: the same whatever his body's level
    pub fn frame(self: Shown) *const wolf_pack.Frame {
        return &wolf_pack.frames[self.strip.first + self.at];
    }

    /// what is seen of it
    pub fn look(self: Shown) wolf_pack.Look {
        const worn = self.worn orelse return self.frame().look();
        return wolf_pack.look_at(worn, self.tick).*;
    }

    /// he himself, null: this frame does not show him
    pub fn body(self: Shown) ?wolf_pack.Piece {
        for (self.look().all()) |piece| {
            if (piece.layer == self.own_layer) return piece;
        }
        return null;
    }
};

fn facing(player: *const Player) wolf_pack.Facing {
    if (player.mode == .morph) return .right;
    return switch (player.dir) {
        .down => .down,
        .up => .up,
        .right, .left => .right,
    };
}

/// drawn mirrored
pub fn mirrored(player: *const Player) bool {
    return if (player.mode == .morph) player.beast.left else player.dir == .left;
}

/// his body's level: how he looks, how long he stays the wolf, his change into him
pub fn body_level(player: *const Player) u2 {
    return @intCast(std.math.clamp(player.scariness, 1, wolf_pack.levels));
}

/// the level of the weapon he holds: all it does and all that is seen and heard of it
fn weapon_level(player: *const Player) u2 {
    return @min(player.gain + 1, wolf_pack.levels);
}

pub fn shown(player: *const Player) Shown {
    if (player.mode == .morph) {
        return at_tick(.morph, change(player), body_level(player), player, player.mode_ticks -| 1);
    }
    if (changes(player)) return flash(player) orelse shown_changing(player);
    return switch (player.beast.held.set) {
        .tree => shown_treed(player),
        inline .claws, .night, .jaw, .bone, .howl, .ring => |set| shown_with(
            fight_form_wolf.files.get(set),
            player,
            player.move,
            player.beast.how,
        ),
    };
}

/// one weapon leaves him, another comes
pub fn changes(player: *const Player) bool {
    return player.mode == .swap and !flinches(player);
}

/// the weapon he has is on him, not still on its way in the change
pub fn wears(player: *const Player) bool {
    const under_way = &player.beast.change;
    if (player.mode != .swap) return true;
    if (under_way.half == .off) return player.beast.held.set == under_way.from;
    const seen_at = FightFormWolfChange.seen_at(under_way.to, player.beast.held.levels);
    return player.mode_ticks >= seen_at;
}

/// him in his change of weapon, no flash over him
pub fn shown_changing(player: *const Player) Shown {
    const under_way = &player.beast.change;
    const level = under_way.level(player.beast.held.levels);
    return at_tick(.swap, under_way.strip(), level, player, player.mode_ticks);
}

// white, he and what is on him, as it drives into him or out of him
fn flash(player: *const Player) ?Shown {
    const under_way = &player.beast.change;
    const lit = under_way.flash(player.mode_ticks) orelse return null;
    const level = under_way.level(player.beast.held.levels);
    return at_tick(.swapfx, lit.strip, level, player, lit.tick);
}

// where his tree stands or lies somewhere he has nothing in his mouth, his claws come out to
// swipe: the tree's blow, its damage and its length go by the tree's level, so do they
fn shown_treed(player: *const Player) Shown {
    const tree = fight_form_wolf.files.get(.tree);
    const strikes = player.mode == .attack and !flinches(player);
    if (strikes and player.move == tree.swipes) {
        return shown_with(fight_form_wolf.files.get(.claws), player, .light1, .{});
    }
    if (strikes or player.beast.how.tree == .held) {
        return shown_with(tree, player, player.move, player.beast.how);
    }
    const Bare = wolf_pack.Of(.base);
    return switch (gait_of(player)) {
        inline else => |gait| in_gait(.base, @field(Bare.Move, @tagName(gait)), player),
    };
}

fn change(player: *const Player) wolf_pack.Of(.morph).Move {
    return if (player.morph_to == .human) .back else .in;
}

/// ticks his change takes: into him the longer the higher his level
pub fn change_ticks(player: *const Player) u32 {
    return wolf_pack.Of(.morph).ticks(change(player), body_level(player), .right);
}

/// ticks the man walks out of the hide at the end of the way back, and how far before his feet he
/// is drawn with `left` of them to go: he comes from behind it
pub const steps_out = 13;
const out_from = fixed.sub(3);

pub fn still_in(left: u32) @Vector(2, i32) {
    const pictures = 12;
    const share: i32 = @intCast(@min(left -| 2, pictures));
    return .{ 0, -@divTrunc(out_from * share, pictures) };
}

// `level`: the weapon's, or his body's in a sheet of his own
fn at_tick(
    comptime sheet: wolf_pack.Sheet,
    move: wolf_pack.Of(sheet).Move,
    level: u2,
    player: *const Player,
    tick: u32,
) Shown {
    const Strips = wolf_pack.Of(sheet);
    const side = facing(player);
    const strip = Strips.strip(move, level, side);
    return .{
        .sheet = sheet,
        .strip = strip,
        .at = wolf_pack.frame_at(strip, tick),
        .own_layer = comptime wolf_pack.layer_named(sheet, wolf_pack.own_layer).?,
        .level = level,
        .worn = Strips.worn(move, level, body_level(player), side),
        .tick = tick,
    };
}

// `File`: his weapon's fight file, it names the strips of its own sheet
fn shown_with(
    comptime File: type,
    player: *const Player,
    move: combat.Move,
    how: WolfStand,
) Shown {
    if (player.mode == .attack and !flinches(player)) {
        const pose = File.pose(move, how, player.landed, player.mode_ticks, player.gain);
        return at_tick(File.sheet, pose.move, weapon_level(player), player, pose.tick);
    }
    const rest_sheet = if (@hasDecl(File, "rest_sheet")) File.rest_sheet else File.sheet;
    return in_gait(rest_sheet, File.stance(gait_of(player), how), player);
}

// out of a move: the strip `move` of `sheet`, as far as his gait is
fn in_gait(
    comptime sheet: wolf_pack.Sheet,
    move: wolf_pack.Of(sheet).Move,
    player: *const Player,
) Shown {
    // bare he is his body alone
    const level = if (sheet == .base) body_level(player) else weapon_level(player);
    const whole = wolf_pack.Of(sheet).ticks(move, level, facing(player));
    const tick: u32 = switch (gait_of(player)) {
        .idle, .tired, .walk, .run => looped(player.mode_ticks, whole),
        .dash => dashed(player, whole),
        .land => player.since_roll,
        .halt => player.since_run -| 1,
        .hurt => player.reeled -| 1,
    };
    return at_tick(sheet, move, level, player, tick);
}

fn flinches(player: *const Player) bool {
    return player.grip != null or player.flinching();
}

fn gait_of(player: *const Player) wolf_pack.Gait {
    if (flinches(player)) return .hurt;
    return switch (player.mode) {
        .walk => .walk,
        .run => .run,
        .roll => .dash,
        .idle => {
            if (player.since_roll < land_ticks) return .land;
            if (player.beast.halts and player.since_run <= halt_ticks) return .halt;
            return if (player.tired) .tired else .idle;
        },
        .attack, .swap, .morph => .idle,
    };
}
// the same in every sheet, level and facing (test)
const land_ticks = 16;
const halt_ticks = 32;

fn looped(ticks: u32, whole: u32) u32 {
    // floats: the release lib takes no runtime integer divide, exact for every u32 of ticks
    const round: f64 = @floatFromInt(whole);
    const passed: f64 = @floatFromInt(ticks);
    return @intFromFloat(passed - @floor(passed / round) * round);
}

fn dashed(player: *const Player, whole: u32) u32 {
    const share = @as(f32, @floatFromInt(player.mode_ticks)) /
        @as(f32, @floatFromInt(player.rolling.ticks));
    return @intFromFloat(share * @as(f32, @floatFromInt(whole)));
}

/// subpixels his strip carries him ahead this tick
pub fn ahead(player: *const Player) i32 {
    if (flinches(player)) return 0;
    const frame = shown(player).frame();
    const go: f32 = @floatFromInt(@as(i32, frame.go) * fixed.one);
    const tenths: f32 = @floatFromInt(10 * @as(u32, frame.ticks));
    const by_strip: i32 = @intFromFloat(@round(go / tenths));
    return by_strip + walks_up(player);
}

// back to the bone he buried and into who he shoves, his steps are drawn on the spot
fn walks_up(player: *const Player) i32 {
    if (player.mode != .attack) return 0;
    return switch (player.beast.held.set) {
        inline .bone, .ring => |set| fight_form_wolf.files.get(set).walks(
            player.move,
            player.mode_ticks,
            player.gain,
        ),
        .claws, .night, .jaw, .tree, .howl => 0,
    };
}

/// px he is off the ground in the frame shown
pub fn lift(player: *const Player) u8 {
    return shown(player).frame().lift;
}

// him in his own night, only the first body has pictures of it: later he is black there
const dark_layer = wolf_pack.layer_named(.night, "dark").?;

// px to a side
fn trembles(player: *const Player) f32 {
    if (player.beast.held.set != .howl or player.mode != .attack or flinches(player)) return 0;
    const howl = fight_form_wolf.files.get(.howl);
    return howl.trembles(player.move, player.beast.how, player.mode_ticks, player.gain);
}

/// his body with his feet where the figure `placed` stands
pub fn sprite(player: *const Player, placed: layout.Sprite) layout.Sprite {
    const now = shown(player);
    var at = stored.stand(placed);
    at[0] += trembles(player);
    const dark = player.beast.dark and player.mode != .morph and now.sheet != .swapfx;
    if (dark and now.sheet == .night) for (now.look().all()) |piece| {
        if (piece.layer == dark_layer) return cell.unlit(worn_piece(player, piece, at));
    };
    const piece = now.body() orelse {
        var none = placed;
        none.cell = cell.empty;
        return none;
    };
    var drawn = worn_piece(player, piece, at);
    // his eyes, teeth and claws shine in the dark; the first body's brown fur would too
    if (body_level(player) > 1) drawn.cell = cell.glowing(drawn.cell);
    return if (dark) cell.unlit(cell.tinted(drawn, @backingInt(palette.Color.ink))) else drawn;
}

/// a piece of him or of what he carries, his feet at `at`: up in a leap its shadow stays down
pub fn worn_piece(player: *const Player, piece: wolf_pack.Piece, at: [2]f32) layout.Sprite {
    return stored.aloft(placed_piece(piece, at, mirrored(player)), lift(player));
}

/// a piece of a frame with his feet at `at`
pub fn placed_piece(piece: wolf_pack.Piece, at: [2]f32, flip: bool) layout.Sprite {
    return stored.standing(at, @intCast(piece.body), piece.foot, flip);
}

// the werewolf, heavy: the human's steps 5 semitones down at full under its paws (shallows
// 6), claws digging in on a turn; claws scrape stone and rip straw; it yelps, pants, breathes;
// his weapons say their blows themselves
pub const kit: Kit = .{
    .step = .init(.{
        .grass = paws(.wolf_paw_grass),
        .path = paws(.wolf_paw_path),
        .sand = paws(.wolf_paw_sand),
        .wood = paws(.wolf_paw_wood),
        .wet = paws(.wolf_paw_wet),
        .shallow = .{
            .pitch = Mixer.pitch_of(-6),
            .gain = paw_step,
            .layer = .wolf_paw_wet,
        },
    }),
    .step_on_land = true,
    .roll = .{
        .pitch = Mixer.pitch_of(-3),
        .gain = Kit.under_layer,
        .layer = .wolf_scrabble,
    },
    .hop = .{ .pitch = Mixer.pitch_of(-5) },
    .hit = .init(.{
        .mob = .{},
        .rock = .{ .own = .wolf_scrape },
        .dummy = .{ .gain = Kit.under_layer, .layer = .wolf_rip },
        .bush = .{ .gain = Kit.under_layer, .layer = .wolf_rip },
    }),
    .hurt = .{ .own = .wolf_yelp },
    .hurt_last = .wolf_whine,
    .tired = .{ .own = .wolf_pant },
    .breath = .{ .wolf_breath_in, .wolf_breath_out },
    .pants_after_run = true,
    .torn = .wolf_torn,
    .pivot = .wolf_scrabble,
};
// heavy: the step under the paws at full (the user 2026-12-04 wants it hard)
const paw_step = Mixer.full;

fn paws(layer: recipe.Id) Kit.Cue {
    return .{ .pitch = Mixer.pitch_of(-5), .gain = paw_step, .layer = layer };
}

test {
    _ = @import("test_wolf.zig");
}
