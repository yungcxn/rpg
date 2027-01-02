//! how the player's body is drawn: strip, frame, facing, pose, blade art, the sprite between ticks

const fight_form_cyborg = @import("../fight/form/cyborg.zig");
const load = @import("../fight/form/cyborg/load.zig");
const Body = @import("../art/form/cyborg/Body.zig");
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../fight/combat.zig");
const class = @import("../fight/class.zig");
const fight_form_vampire = @import("../fight/form/vampire.zig");
const quick = @import("engine:quick.zig");
const Player = @import("../Player.zig");
const Pose = @import("Pose.zig");
const wield = @import("wield.zig");
const player_form_alien = @import("form/alien.zig");
const player_form_pirate = @import("form/pirate.zig");
const player_form_cyborg = @import("form/cyborg.zig");
const player_form_wolf = @import("form/wolf.zig");
const player_form_cyborg_change = @import("form/cyborg/change.zig");
const player_form_alien_change = @import("form/alien/change.zig");
const player_form_zombie = @import("form/zombie.zig");
const player_form_dragon = @import("form/dragon.zig");
const art_form_vampire = @import("../art/form/vampire.zig");
const art_player = @import("../art/player.zig");
const player_pack = @import("../art/player/pack.zig");
const stored = @import("../art/base/stored.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");

// a knock this hard flashes the hurt body
const flash_knock = fixed.sub(2.0);

pub fn strip(player: *const Player) SheetStrip {
    if (player.mode == .morph) {
        if (player.drawn_id() == .cyborg) return player_form_cyborg_change.shown(player).strip;
        const cells = player.cells();
        return cells.morph orelse cells.look.idle.get(.down);
    }
    const look = held_look(player);
    if (player.grip) |held| {
        if (held.kneels and player.form == .human) return art_player.lift.get(player.dir);
        return (if (held.flash) look.hurt_flash else look.hurt).get(player.dir);
    }
    if (loading(player)) |body| return body.strips.get(player.dir);
    if (player.flinching() and !stands_firm(player)) {
        const flash = @reduce(.Add, @abs(player.knock)) > flash_knock;
        return (if (flash) look.hurt_flash else look.hurt).get(player.dir);
    }
    return switch (player.mode) {
        .idle => (if (holds_cat(player)) art_player.kitty.idle_body else look.idle).get(player.dir),
        .walk => (if (holds_cat(player)) art_player.kitty.move_body else look.move).get(player.dir),
        .run => running(player, player.dir),
        .roll => look.roll.get(player.dir),
        .attack => if (player.shape().arms)
            arm_strip(player)
        else
            attack_strip(player, player.spec()),
        .swap => look.idle.get(player.dir),
        .morph => unreachable,
    };
}

/// his run toward `dir` with what he carries
pub fn running(player: *const Player, dir: SheetStrip.Dir) SheetStrip {
    const runs = if (holds_cat(player)) art_player.kitty.run_body else held_look(player).run;
    return runs.get(dir);
}

// Ebur's bow carried in hand: its bodies per level stand in for the look's
fn held_look(player: *const Player) *const SheetStrip.Look {
    if (player.fighter() == .ebur) return &art_player.ebur.in_hand[player.gain];
    return &player.cells().look;
}

// Kittygun's cat in the arms: its bodies stand in for the look's
fn holds_cat(player: *const Player) bool {
    return player.fighter() == .kittygun and !player.niche.cat_out;
}

/// the facing drawn: the body's own, or the quarter a round move has turned to (from the facing
/// clockwise back to it, as the rake strikes)
pub fn shown_dir(player: *const Player) SheetStrip.Dir {
    if (player.mode != .attack) return player.dir;
    if (player.arms.looks) |dir| return dir;
    if (wield.facing(player)) |dir| return dir;
    const move_spec = player.spec();
    return turned(player, move_spec, Pose.poses.getPtrConst(move_spec.motion).rounds);
}

fn turned(player: *const Player, move_spec: combat.Spec, rounds: u8) SheetStrip.Dir {
    if (rounds == 0 or !move_spec.out(player.mode_ticks)) return player.dir;
    const clockwise = [_]SheetStrip.Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(SheetStrip.Dir, &clockwise, player.dir).?;
    const passed = player.mode_ticks - move_spec.windup;
    const quarters = (passed * 4 * rounds + move_spec.active / 2) / move_spec.active;
    return clockwise[(from + quarters) % 4];
}

// an arm's own body for the move; none drawn yet: he stands
fn arm_strip(player: *const Player) SheetStrip {
    const shown = arm_body(player) orelse return player.shape().look.idle.get(player.dir);
    return shown.strips.get(shown_dir(player));
}

/// the body under an arm that shows its load over him; null: he shows no load now
pub fn loading(player: *const Player) ?*const Body {
    if (player.grip != null or player.flinching()) return null;
    if (stance_of(player)) |body| return switch (player.mode) {
        .idle, .walk, .run => body,
        .roll, .attack, .morph, .swap => null,
    };
    if (player.arms.charge < load.shown_from) return null;
    return switch (player.mode) {
        .idle, .walk, .run => {
            const bodies = fight_form_cyborg.loads.get(player.in_hand() orelse return null);
            return (bodies orelse return null)[player.charge_stage()];
        },
        .roll, .attack, .morph, .swap => null,
    };
}

// a blow his arm stopped pushes him, he keeps the stance it gives him
fn stands_firm(player: *const Player) bool {
    return player.mode == .attack and stance_of(player) != null;
}

// the body the arm's system puts in place of his own
fn stance_of(player: *const Player) ?*const Body {
    if (player.arms.stance == .none or !player.shape().arms) return null;
    return fight_form_cyborg.stance_body(player.in_hand() orelse return null, player.arms.stance);
}

fn arm_body(player: *const Player) ?*const Body {
    if (stance_of(player)) |body| return body;
    const arm = player.in_hand() orelse return null;
    const shown = fight_form_cyborg.shown(arm, player.move, player.gain) orelse return null;
    return shown.body;
}

fn attack_strip(player: *const Player, move_spec: combat.Spec) SheetStrip {
    if (wield.shown(player)) |shown| return switch (shown.body) {
        .blow => |blow| art_player.arcs.getPtrConst(blow.arc).get(player.dir),
        .walks => held_look(player).move.get(player.dir),
        .runs => held_look(player).run.get(player.dir),
        .carries => art_player.carry.get(player.dir),
    };
    const move_pose = Pose.poses.getPtrConst(move_spec.motion);
    const own = player.cells().bodies.getPtrConst(move_spec.motion).*;
    if (is_taut(player)) if (move_pose.taut) |wide| return wide.get(player.dir);
    const levels = move_pose.levels;
    const by_level = if (levels.len > 0) levels[@min(player.gain, levels.len - 1)] else null;
    const strips = by_level orelse own orelse move_pose.body;
    const body = strips.get(turned(player, move_spec, move_pose.rounds));
    return if (move_pose.leveled) art_player.ebur.leveled(body, player.gain) else body;
}

/// the light of a body drawn per level (Ebur's bow, in a move or carried) over the figure
/// `placed`, its shimmer around it; none at the first level
pub fn glow(player: *const Player, placed: layout.Sprite) ?layout.Sprite {
    if (player.gain == 0 or player.grip != null or player.flinching()) return null;
    const lit_body = switch (player.mode) {
        .attack => pose(player).leveled and wield.shown(player) == null,
        .idle, .walk, .run => player.fighter() == .ebur,
        .roll, .morph, .swap => false,
    };
    return if (lit_body) lit(on_sheet(player, placed)) else null;
}

/// the glow strip's sprite over a leveled bow sprite
pub fn lit(bow: layout.Sprite) layout.Sprite {
    var light: layout.Cell = @bitCast(bow.cell);
    light.ty += art_player.ebur.glow_rows;
    light.glow = true;
    var out = bow;
    out.cell = @bitCast(light);
    return out;
}

pub fn pose(player: *const Player) *const Pose {
    return Pose.poses.getPtrConst(player.spec().motion);
}

pub fn blade_block(player: *const Player) art_player.sword.Source {
    const move_spec = player.spec();
    const blade = blade_class(player);
    const whirling = player.mode == .attack and move_spec.whirling(player.mode_ticks);
    if (whirling) if (art_player.sword.whirl(blade)) |whirl| return whirl;
    return art_player.sword.block(blade, Pose.poses.getPtrConst(move_spec.motion).arc);
}

pub fn blade_class(player: *const Player) u8 {
    return blade_rows.get(player.fighter());
}

// each class's blade art row: its own by name, a scroll the hedgecutter's, the rest the claws'
const blade_rows = blk: {
    @setEvalBranchQuota(4000);
    var rows: std.EnumArray(combat.Weapon, u8) = .initFill(art_player.sword.claws);
    for (std.enums.values(combat.Weapon)) |weapon| {
        const name = if (class.is_scroll(weapon)) "hedgecutter" else @tagName(weapon);
        for (art_player.sword.weapons, 0..) |row, i| {
            if (std.mem.eql(u8, row, name)) rows.set(weapon, i);
        }
    }
    break :blk rows;
};

pub fn off_blade(player: *const Player) ?art_player.sword.Source {
    if (player.fighter() != .shears) return null;
    return art_player.sword.off_hand(pose(player).arc);
}

/// the fighter draws its own blade art (its level looks and hits), not a borrowed one
pub fn draws_own_blade(weapon: combat.Weapon) bool {
    return class.by_weapon.getPtrConst(weapon).kind == .blade;
}

// the move's own crescent, when its class has one drawn
pub fn smeared(player: *const Player) ?art_player.sword.Source {
    const move_spec = player.spec();
    return art_player.sword.smeared(blade_class(player), move_spec.smear);
}

/// the frames of the walk or run shown that a foot comes down on
pub fn contacts(player: *const Player) [2]u8 {
    if (player.form == .wolf) return player_form_wolf.contacts(player);
    if (player.form == .zombie) return player_form_zombie.contacts(player);
    if (player.form == .dragon) return player_form_dragon.contacts(player);
    return player.shape().look.steps;
}

pub fn frame(player: *const Player) u32 {
    return switch (player.drawn_id()) {
        .pirate => player_form_pirate.shown(player).at,
        .wolf => player_form_wolf.shown(player).at,
        .alien => player_form_alien.shown(player).at,
        .zombie => player_form_zombie.shown(player).at,
        .dragon => player_form_dragon.shown(player).at,
        .human, .cyborg, .vampire => frame_of(player, strip(player)),
    };
}

/// the foot of a walk's or a run's stride that is down, for the plants it brushes
pub fn stride_half(player: *const Player) u1 {
    const frames = switch (player.drawn_id()) {
        .pirate => player_form_pirate.shown(player).strip.count,
        .wolf => player_form_wolf.shown(player).strip.count,
        .alien => player_form_alien.shown(player).strip.count,
        .zombie => player_form_zombie.shown(player).strip.count,
        .dragon => player_form_dragon.shown(player).strip.count,
        .human, .cyborg, .vampire => strip(player).frames,
    };
    return @intFromBool(frame(player) * 2 >= frames);
}

fn frame_of(player: *const Player, body: SheetStrip) u32 {
    const load_body = loading(player);
    if (load_body) |shown| switch (player.mode) {
        .walk, .run => {},
        .idle, .roll, .attack, .morph, .swap => return shown.beats[0].frame,
    };
    const per: u32 = if (load_body) |shown| shown.beats[0].ticks else switch (player.mode) {
        .idle, .swap => player.shape().idle_ticks,
        .walk => Player.walk_frame_ticks,
        .run => Player.run_frame_ticks,
        .roll => return player.mode_ticks * body.frames / player.rolling.ticks,
        .attack => {
            if (player.shape().arms) {
                const shown = arm_body(player) orelse return 0;
                return timed(shown.beats, shown.loops, player.mode_ticks);
            }
            if (wield.shown(player)) |shown| return switch (shown.body) {
                .blow => |blow| blow.frame,
                .walks => stride: {
                    const paces = player.niche.run_ticks / Player.walk_frame_ticks;
                    break :stride quick.split(paces, body.frames).rest;
                },
                .carries, .runs => |at| quick.split(at, body.frames).rest,
            };
            const move_spec = player.spec();
            const move_pose = Pose.poses.getPtrConst(move_spec.motion);
            if (move_pose.beats.len > 0) {
                return timed(move_pose.beats, move_pose.loops, player.mode_ticks);
            }
            if (move_pose.pulses) return pulsed(player, move_pose);
            if (!move_pose.strides) {
                const at = combat.phase(move_spec, player.mode_ticks);
                if (move_pose.chews and at >= 1) return chewed(player, move_pose, at);
                if (at == 0 and move_pose.windup_frames > 1) {
                    // the k-th frame once k shares of the wind up have passed
                    const scaled = player.mode_ticks * move_pose.windup_frames;
                    var drawn_to: u32 = 0;
                    for (1..move_pose.windup_frames) |k| {
                        drawn_to += @intFromBool(scaled >= k * move_spec.windup);
                    }
                    return move_pose.frames[0] + drawn_to;
                }
                return move_pose.frames[at];
            }
            if (player.niche.run_ticks == 0) return 0;
            const stride_frames = body.frames - 1;
            return 1 + player.niche.run_ticks / Player.run_frame_ticks % stride_frames;
        },
        .morph => {
            if (player.drawn_id() == .cyborg) return player_form_cyborg_change.shown(player).at;
            if (player.change_beats()) |beats| {
                return beats[SheetStrip.beat_at(beats, player.mode_ticks -| 1)].frame;
            }
            const frames = body.frames;
            const index = player.mode_ticks * frames / player.morph_len();
            return if (player.morph_to == .human) frames - 1 - index else index;
        },
    };
    const runs_loaded = load_body != null and player.mode == .run;
    const quicker = player.mode_ticks * Player.walk_frame_ticks / Player.run_frame_ticks;
    const ticks = if (runs_loaded) quicker else player.mode_ticks;
    return (ticks / per) % body.frames;
}

// the frame of a pose's beats at a tick of its move, the last `loops` of them going round
fn timed(beats: []const SheetStrip.Beat, loops: u8, ticks: u32) u32 {
    const once = SheetStrip.ticks_of(beats[0 .. beats.len - loops]);
    const round = SheetStrip.ticks_of(beats) - once;
    var at = ticks;
    // a hold goes round a few dozen times at most: cheaper than a divide
    if (round > 0) while (at >= once + round) : (at -= round) {};
    return beats[SheetStrip.beat_at(beats, at)].frame;
}

test "a stance shows its own first frame as he stands, and goes round as he walks" {
    const t = @import("std").testing;
    var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
    player.form = .cyborg;
    player.arms.held = .wheel;
    for ([_]fight_form_cyborg.Stance{ .leads, .stands, .backs, .sidles, .caught }) |stance| {
        player.arms.stance = stance;
        const body = fight_form_cyborg.stance_body(.wheel, stance).?;
        player.mode = .idle;
        for ([_]u32{ 0, 30, 200 }) |ticks| {
            player.mode_ticks = ticks;
            try t.expectEqual(body.beats[0].frame, frame(&player));
        }
        player.mode = .walk;
        player.mode_ticks = body.beats[0].ticks;
        try t.expectEqual(1, frame(&player));
    }
}

test "timed: a pose's beats run once, then its last ones go round" {
    const t = @import("std").testing;
    const beats = [_]SheetStrip.Beat{
        .{ .frame = 4, .ticks = 3 }, .{ .frame = 1, .ticks = 2 }, .{ .frame = 2, .ticks = 2 },
    };
    for ([_]u32{ 4, 4, 4, 1, 1, 2, 2, 1, 1, 2 }, 0..) |frame_now, ticks| {
        const at: u32 = @intCast(ticks);
        try t.expectEqual(frame_now, timed(&beats, 2, at));
    }
    try t.expectEqual(@as(u32, 2), timed(&beats, 0, 90));
}

// a held channel: the rise for its first ticks, then the pulse in turn; the settle once let go
const rise_ticks = 8;
const pulse_ticks = 8;

fn is_taut(player: *const Player) bool {
    return player.niche.taut and player.move == .charge;
}

fn pulsed(player: *const Player, move_pose: *const Pose) u32 {
    if (is_taut(player)) return 0;
    if (player.move != .charge) return move_pose.frames[3];
    const pressed = class.spec(player.fighter(), player.charge_from);
    const held = player.mode_ticks -| pressed.windup;
    if (held < rise_ticks) return move_pose.frames[0];
    return move_pose.frames[1] + held / pulse_ticks % 2;
}

// a bite past its wind up: the leap until it clings, then the bites in turn through the out
// part, the kick off and the crouch; a miss lands in the crouch
fn chewed(player: *const Player, move_pose: *const Pose, at: u32) u32 {
    if (at >= 3) return move_pose.frames[at];
    if (player.niche.clings) {
        return move_pose.frames[2] + @intFromBool(fight_form_vampire.sunk(player.mode_ticks));
    }
    const into = player.mode_ticks - player.spec().windup;
    if (into < fight_form_vampire.leap_ticks) return move_pose.frames[1];
    return move_pose.frames[4];
}

pub fn sprite(player: *const Player) layout.Sprite {
    return sprite_at(player, 1);
}

pub fn sprite_at(player: *const Player, alpha: f32) layout.Sprite {
    const at = player.drawn_at(alpha);
    const aside = player.arms.aside;
    const shaken = player_form_cyborg_change.aside(player) +
        player_form_alien_change.aside(player);

    return cell.sprite(
        at[0] + aside[0] + shaken - overhang(player),
        at[1] + aside[1],
        body_cell(player).cell,
        player.drawn_form().tiles_wide,
        2,
    );
}

// a cell of the sheet and its tiles; a body of the store has none (`drawn` places it)
const BodyCell = struct { cell: u32, w: u8, h: u8 };

// the body's cell on the sheet: a strip's own, the vampire's where his level's png was laid
fn body_cell(player: *const Player) BodyCell {
    switch (player.drawn_id()) {
        .pirate, .wolf, .alien, .zombie, .dragon => return .{ .cell = cell.empty, .w = 1, .h = 2 },
        .human, .cyborg, .vampire => {},
    }
    const body = strip(player);
    const source = body.cell(frame_of(player, body));
    if (player.drawn_id() != .vampire) return .{ .cell = source, .w = body.w, .h = body.h };
    const placed = art_form_vampire.on_sheet(player.coat_index(), source);
    return .{ .cell = placed.cell, .w = placed.w, .h = art_form_vampire.Placed.h };
}

pub fn overhang(player: *const Player) f32 {
    return @as(
        f32,
        @floatFromInt(player.drawn_form().tiles_wide - 1),
    ) * layout.tile_px / 2;
}

pub fn drawn(
    player: *const Player,
    placed: layout.Sprite,
) layout.Sprite {
    return switch (player.drawn_id()) {
        .pirate => player_form_pirate.sprite(player, placed),
        .wolf => player_form_wolf.sprite(player, placed),
        // the seam takes the man in his own coat
        .alien => if (player_form_alien_change.man(player)) |man|
            worn(player, man.strip.cell(man.at), placed) orelse placed
        else
            player_form_alien.sprite(player, placed),
        .zombie => player_form_zombie.sprite(player, placed),
        .dragon => player_form_dragon.sprite(player, placed, .day),
        // out of the cyborg's arm and into it the man wears his own coat
        .human => worn(player, shown_cell(player), placed) orelse on_sheet(player, placed),
        .cyborg => worn(player, shown_cell(player), placed) orelse
            player_form_cyborg.sprite(player, shown_cell(player), placed) orelse
            on_sheet(player, placed),
        .vampire => on_sheet(player, placed),
    };
}

/// him as his weapons read him: the cyborg by the sheet's frame, whatever level of him is drawn
/// there, its hands are the same (px bodies checks it)
pub fn framed(player: *const Player, placed: layout.Sprite) layout.Sprite {
    const worn_level = player.drawn_id() == .cyborg and player_form_cyborg.is_worn(player);
    return if (worn_level) on_sheet(player, placed) else drawn(player, placed);
}

/// the human's body of a sheet cell in the coat of his level, standing where the figure `placed`
/// does; null: the cell is none of his (a form's change)
pub fn worn(player: *const Player, sheet_cell: u32, placed: layout.Sprite) ?layout.Sprite {
    const tile: layout.Cell = @bitCast(sheet_cell);
    const body = player_pack.table.shown(player.level, .{ tile.tx, tile.ty }) orelse return null;
    return stored.standing(stored.stand(placed), body.body, body.foot, tile.flip);
}

/// the sheet cell of the frame shown
pub fn shown_cell(player: *const Player) u32 {
    const body = strip(player);
    return body.cell(frame_of(player, body));
}

/// how far the coat moves his hands out, and the blades in them, in the frame shown
pub fn reach(player: *const Player) player_pack.Reach {
    if (player.drawn_id() != .human) return .{};
    const tile: layout.Cell = @bitCast(shown_cell(player));
    const body = player_pack.table.shown(player.level, .{ tile.tx, tile.ty }) orelse return .{};
    return body.reach;
}

/// the body as the sheet has it, over the figure `placed`: a level's coat aside
pub fn on_sheet(player: *const Player, placed: layout.Sprite) layout.Sprite {
    const body = body_cell(player);
    const size: layout.Size = @bitCast(placed.size);
    const dx =
        @as(f32, @floatFromInt(@as(i32, body.w) - size.w)) * layout.tile_px / 2;
    const dy = @as(f32, @floatFromInt(@as(i32, body.h) - size.h)) * layout.tile_px;
    return cell.sprite(placed.x - dx, placed.y - dy, placed.cell, body.w, body.h);
}

/// the marks of the vampire's body as drawn now
pub fn marks(player: *const Player) *const art_form_vampire.Marks {
    const body = strip(player);
    return art_form_vampire.marks(body, frame_of(player, body));
}

/// where a mark (px in his cell, as facing right) stands on the world, `body` his drawn sprite
pub fn marked(player: *const Player, body: layout.Sprite, px: [2]u8) [2]f32 {
    const size: layout.Size = @bitCast(body.size);
    const cell_px = art_form_vampire.cell_px;
    const half = @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2;
    const bottom = body.y + @as(f32, @floatFromInt(size.h)) * layout.tile_px;
    const across: f32 = @floatFromInt(if (player.dir == .left) cell_px - 1 - px[0] else px[0]);
    const down: f32 = @floatFromInt(px[1]);
    return .{ body.x + half - cell_px / 2 + across, bottom - cell_px + down };
}
