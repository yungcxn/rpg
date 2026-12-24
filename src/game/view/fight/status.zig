//! status piles over a mob: a pile per status, its stacks piled upward, over the shield

const fixed = @import("engine:fixed.zig");
const std = @import("std");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const fight_shield = @import("shield.zig");
const view_mob = @import("../mob.zig");
const palette = @import("palette");
const game_fx_particle = @import("../../fx/particle.zig");
const art_fx = @import("../../art/fx.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Status = @import("../../entity/Status.zig");
const game_fight_status = @import("../../fight/status.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const Glove = @import("../../system/weapon/Glove.zig");
const base_ink = @import("../../art/base/ink.zig");
const DotPen = @import("DotPen.zig");
const vampire_ink = @import("../../art/form/vampire/ink.zig");

pub const cells = struct {
    pub const annoying = cell.at(21, 48);
    pub const gunk = cell.at(23, 48);
    pub const burn = cell.at(24, 48);
    pub const charge = cell.at(25, 48);
    pub const clap = cell.at(34, 48);
    pub const hamstrung = cell.at(20, 49);
    // the stun's whirl turning a quarter a frame
    pub const stun = [_]u32{
        cell.at(21, 49), cell.at(22, 49),
        cell.at(23, 49), cell.at(24, 49),
    };
    // the hourglass's snow sand running down
    pub const slow = [_]u32{
        cell.at(25, 49), cell.at(26, 49),
        cell.at(27, 49), cell.at(28, 49),
    };
    // the purple drop's lime bubble rising and popping
    pub const poison = [_]u32{
        cell.at(29, 49), cell.at(30, 49),
        cell.at(31, 49), cell.at(32, 49),
    };
    // the hare gathering and leaping
    pub const agility = [_]u32{ cell.at(33, 49), cell.at(34, 49) };
};

// each stack sits this far over the one under it, the newest whole on top; the piles stand
// side by side `pile_gap_px` apart, `over_px` clear of the plate (or the mob bar) under them
const rise_px = 3;
const pile_gap_px = 1;
const over_px = 2;
// a landing stack drops onto its pile from this high, a px every `drop_ticks`
const drop_px = 2;
const drop_ticks = 2;

// ticks a turning pip shows each of its frames: the whirl, the sand, the bubble, the hare
const turn_ticks = 10;
const sand_ticks = 20;
const bubble_ticks = 12;
const leap_ticks = 8;

fn cell_of(kind: game_fight_status.Kind, tick: u32) ?u32 {
    return switch (kind) {
        .slow => turning(&cells.slow, sand_ticks, tick),
        .annoying => cells.annoying,
        .poison => turning(&cells.poison, bubble_ticks, tick),
        .gunk => cells.gunk,
        .burn => cells.burn,
        .charge => cells.charge,
        .stun => turning(&cells.stun, turn_ticks, tick),
        .clap => cells.clap,
        .hamstrung => cells.hamstrung,
        .agility => turning(&cells.agility, leap_ticks, tick),
        // the player's own: the balm shimmer shows it; the wounds' marks on the body show them
        .mend, .wound => null,
    };
}

fn turning(frames: []const u32, frame_ticks: u32, tick: u32) u32 {
    return frames[tick / frame_ticks % frames.len];
}

fn tint_of(kind: game_fight_status.Kind) palette.Tint {
    return switch (kind) {
        .slow => .cold,
        .poison => .poison,
        .gunk => .grime,
        .burn => .burn,
        .charge => .charge,
        // the rake's wounds blacken it one step (kb/design/forms.txt)
        .wound => .dark,
        // dark only while it stands stunned (`tint`), not for the stacks held after
        .annoying, .mend, .stun, .clap, .hamstrung, .agility => .none,
    };
}

// a mob under several tinting statuses shows each in turn, this many ticks a tint
const tint_ticks = 30;

/// its statuses' tints in turn, none without one
pub fn tint(statuses: *const Status, tick: u32, carrier: Status.Carrier) palette.Tint {
    if (statuses.is_stunned(carrier)) return .dark;
    // paler while its breath is gone
    if (statuses.breath.gone(carrier)) return .cold;
    var shown: [std.enums.values(game_fight_status.Kind).len]palette.Tint = undefined;
    var tints: usize = 0;
    for (std.enums.values(game_fight_status.Kind)) |kind| {
        if (tint_of(kind) == .none or statuses.stacks(carrier, kind) == 0) continue;
        // it lives by them, its own file draws them on it
        if (statuses.armed(carrier, kind)) continue;
        shown[tints] = tint_of(kind);
        tints += 1;
    }
    if (tints == 0) return .none;
    return shown[tick / tint_ticks % tints];
}

/// the sprite in its statuses' tint, snow while `flashed` (a Dreck fill gunked it full)
pub fn tinted(
    statuses: *const Status,
    tick: u32,
    carrier: Status.Carrier,
    flashed: bool,
    sprite: layout.Sprite,
) layout.Sprite {
    const shown: palette.Tint = if (flashed) .flash else tint(statuses, tick, carrier);
    if (shown == .none) return sprite;
    var out = sprite;
    var sheet_cell: layout.Cell = @bitCast(sprite.cell);
    sheet_cell.tint = @backingInt(shown);
    out.cell = @bitCast(sheet_cell);
    return out;
}

// a hamstrung mob limps as it walks or winds up: it sags a px for `limp_sag_ticks` of each
// `limp_beat`, each mob out of step by `limp_phase` ticks
const limp_beat = 14;
const limp_sag_ticks = 4;
const limp_phase = 5;

/// px mob i sags this tick
pub fn limp_dy(
    mob_table: *const Mobs,
    statuses: *const Status,
    tick: u32,
    i: usize,
) f32 {
    if (statuses.stacks(Status.Carrier.mob(i), .hamstrung) == 0) return 0;
    if (!mob_table.walked[i] and mob_table.state[i] != .windup) return 0;
    const beat = (tick + @as(u32, @intCast(i)) * limp_phase) % limp_beat;
    return @floatFromInt(@intFromBool(beat < limp_sag_ticks));
}

// a burning mob's hp: a thin bar the row under the mob bar's, its end draining smoothly (a
// part burnt off shows the end px darker)
fn hp_bar(
    sorted: *Sorted,
    mob_table: *const Mobs,
    statuses: *const Status,
    i: usize,
    key: f32,
) void {
    const carrier = Status.Carrier.mob(i);
    if (statuses.stacks(carrier, .burn) == 0 or statuses.armed(carrier, .burn)) return;
    const hp = @as(f32, @floatFromInt(mob_table.hp[i])) - statuses.burning(carrier);
    const most: f32 = @floatFromInt(mob_table.row(i).hp);
    const fill = @min(view_mob.bar_w * hp / most, view_mob.bar_w);
    const pos = mob_table.drawn_at(i);
    const left = pos[0] + (mob_table.size_px(i) - view_mob.bar_w) / 2 - game_fx_particle.origin[0];
    const kind_top = view_mob.tops.get(mob_table.kind[i]);
    const top = pos[1] + kind_top - view_mob.bar_dy + 1 - game_fx_particle.origin[1];
    for (0..view_mob.bar_w) |column| {
        const at: f32 = @floatFromInt(column);
        const color: palette.Color = color: {
            if (at + 1 <= fill) break :color .red;
            if (at < fill) break :color .wine;
            break :color .ink;
        };
        const sheet_cell = game_fx_particle.shape_cell(.dot, color, color != .ink);
        const dot = view_mob.hud(cell.sprite(left + at, top, sheet_cell, 1, 1));
        sorted.add_keyed(dot, key + key_bias.overhead);
    }
}

// a burning body's flames: a flame a stack standing on it, spread over it, flickering out of
// step, drawn over it
fn flames(
    sorted: *Sorted,
    statuses: *const Status,
    tick: u32,
    carrier: Status.Carrier,
    body: @Vector(4, f32),
    key: f32,
) void {
    const stacks = statuses.stacks(carrier, .burn);
    // an armed one's flames are its own (view/mob/demon.zig)
    if (stacks == 0 or statuses.armed(carrier, .burn)) return;
    for (0..stacks) |flame| {
        const share = (@as(f32, @floatFromInt(flame)) + 0.5) / @as(f32, @floatFromInt(stacks));
        const x = body[0] + body[2] * share - 8;
        const sway: f32 = if ((tick / 6 + flame) % 2 == 0) 0 else 1;
        const y = body[1] + body[3] * flame_down_share - 14 - sway;
        const flicker = tick / flame_frame_ticks + flame * 2 + carrier.place();
        const frame = art_fx.flame[flicker % art_fx.flame.len];
        sorted.add_keyed(
            cell.sprite(@round(x), @round(y), frame, 1, 1),
            key + flame_over,
        );
    }
}

// the rake's wounds on the body as the mockup drew them (kb/design/forms.txt): a short slash a
// wound, its lit end up the cut, a drop running off it to the ground; side by side from the
// body's middle, every other one a little higher, in the mockup's px of a size 32 crab
const wound_from = [2]f32{ -7, -8 };
const wound_step = 5;
const wound_rise = 2;
const crab_size = 32;
const wound_frame_ticks = 2;
const wound_over = 1;

fn wounds(
    sorted: *Sorted,
    mob_table: *const Mobs,
    statuses: *const Status,
    tick: u32,
    i: usize,
    key: f32,
) void {
    const stacks = statuses.stacks(Status.Carrier.mob(i), .wound);
    if (stacks == 0) return;
    const pen = DotPen.bleeding(sorted, key + wound_over, mob_table.row(i).bleeds);
    const scale = mob_table.size_px(i) / crab_size;
    const middle = fixed.float_of(mob_table.middle(i)[0]);
    // the drawn feet (the sprite's sort key) are the mockup's ground
    const ground = key;
    for (0..stacks) |k| {
        const step: f32 = @floatFromInt(k);
        const rise: f32 = if (k % 2 == 1) wound_rise else 0;
        const x = middle + (wound_from[0] + wound_step * step) * scale;
        const y = ground + (wound_from[1] - rise) * scale;
        vampire_ink.wound(pen, x, y, ground, tick / wound_frame_ticks, k);
    }
}

// the flames stand this far down the body, drawn this much over it
const flame_down_share = 0.55;
const flame_over = 2;
const flame_frame_ticks = 5;

// a full clap stack's marks blink faster and faster as its double clap nears: the k-th blink
// at sqrt(k * clap_chirp) ticks into the wait (on and off every 4 ticks by its end)
const clap_chirp = 960;

fn clap_blinked(
    statuses: *const Status,
    kind_of_mob: entity_mob.Kind,
    carrier: Status.Carrier,
) bool {
    const full = statuses.stacks(carrier, .clap) == Status.max_for(kind_of_mob, .clap);
    if (!full) return false;
    const waited: u32 = Glove.clap_wait -| statuses.ends_in(carrier, .clap);
    return waited * waited / clap_chirp % 2 == 1;
}

pub fn add(
    sorted: *Sorted,
    mob_table: *const Mobs,
    statuses: *const Status,
    tick: u32,
    i: usize,
    key: f32,
) void {
    if (!mob_table.alive(i)) return;
    hp_bar(sorted, mob_table, statuses, i, key);
    const body = fixed.box_to_float(mob_table.body_of(i));
    flames(sorted, statuses, tick, .mob(i), body, key);
    wounds(sorted, mob_table, statuses, tick, i, key);
    piles(sorted, mob_table, statuses, tick, i, key + key_bias.overhead);
}

// where the player burns, from his sprite's bottom middle: under the face; his piles' bottom row
const player_body = @Vector(4, f32){ -5, -10, 10, 10 };
const player_over_px = 27;

/// the player's flames and piles, over `figure` as drawn
pub fn add_player(
    sorted: *Sorted,
    statuses: *const Status,
    tick: u32,
    figure: layout.Sprite,
    key: f32,
) void {
    if (statuses.held[@backingInt(Status.Carrier.player)].count() == 0) return;
    const size: layout.Size = @bitCast(figure.size);
    const middle = figure.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2;
    const bottom = figure.y + @as(f32, @floatFromInt(size.h)) * layout.tile_px;
    const standing = @Vector(4, f32){ middle, bottom, 0, 0 };
    flames(sorted, statuses, tick, .player, player_body + standing, key);
    const top = [2]f32{ middle, bottom - player_over_px };
    pile_row(sorted, statuses, tick, .player, top, false, key + key_bias.overhead);
}

// a status's ink box in its tile (the pile's width, its bottom row)
fn ink_of(sheet_cell: u32) base_ink.Tile {
    const at: layout.Cell = @bitCast(sheet_cell);
    return base_ink.tile(at.tx, at.ty);
}

fn piles(
    sorted: *Sorted,
    mob_table: *const Mobs,
    statuses: *const Status,
    tick: u32,
    i: usize,
    key: f32,
) void {
    const shield = fight_shield.middle(mob_table, i);
    const shield_shown = fight_shield.shown(mob_table.shield[i]);
    const under = if (shield_shown)
        shield[1] - fight_shield.half_px
    else
        shield[1] + fight_shield.lift_px;
    const blinked = clap_blinked(statuses, mob_table.kind[i], .mob(i));
    const over = [2]f32{ shield[0], under - over_px - 1 };
    pile_row(sorted, statuses, tick, .mob(i), over, blinked, key);
}

// the carrier's piles side by side, centred over `under` (the x of the middle, the y of the
// bottom row); `clap_off` leaves the clap's marks out, its room kept
fn pile_row(
    sorted: *Sorted,
    statuses: *const Status,
    tick: u32,
    carrier: Status.Carrier,
    under: [2]f32,
    clap_off: bool,
    key: f32,
) void {
    var width: f32 = -pile_gap_px;
    for (std.enums.values(game_fight_status.Kind)) |kind| {
        const sheet_cell = cell_of(kind, tick) orelse continue;
        if (statuses.stacks(carrier, kind) == 0) continue;
        const ink = ink_of(sheet_cell);
        width += @floatFromInt(ink.x1 - ink.x0 + pile_gap_px);
    }
    if (width < 0) return;
    var left = @round(under[0] - width / 2);
    for (std.enums.values(game_fight_status.Kind)) |kind| {
        const sheet_cell = cell_of(kind, tick) orelse continue;
        const stacks = statuses.stacks(carrier, kind);
        if (stacks == 0) continue;
        const ink = ink_of(sheet_cell);
        defer left += @floatFromInt(ink.x1 - ink.x0 + pile_gap_px);
        if (kind == .clap and clap_off) continue;
        const dropping: u8 = drop_px -| statuses.landed_ago(carrier, kind) / drop_ticks;
        for (0..stacks) |stack| {
            const newest = stack + 1 == stacks;
            const raised = @as(f32, @floatFromInt(stack * rise_px)) +
                @as(f32, @floatFromInt(if (newest) dropping else 0));
            const x = left - @as(f32, @floatFromInt(ink.x0));
            const y = under[1] - raised - @as(f32, @floatFromInt(ink.y1 - 1));
            sorted.add_keyed(view_mob.hud(cell.sprite(x, y, sheet_cell, 1, 1)), key);
        }
    }
}

test "a pip per stack, slow, annoying, poison and hamstrung, none for the player's mend" {
    const t = std.testing;
    try t.expectEqual(cells.hamstrung, cell_of(.hamstrung, 0).?);
    try t.expectEqual(cells.slow[0], cell_of(.slow, 0).?);
    try t.expectEqual(cells.annoying, cell_of(.annoying, 0).?);
    try t.expectEqual(cells.poison[0], cell_of(.poison, 0).?);
    try t.expectEqual(null, cell_of(.mend, 0));
}

test "a turning pip shows a frame for its ticks, round and back" {
    const t = std.testing;
    const turns = [_]struct { game_fight_status.Kind, u32, usize }{
        .{ .stun, turn_ticks, cells.stun.len },
        .{ .slow, sand_ticks, cells.slow.len },
        .{ .poison, bubble_ticks, cells.poison.len },
        .{ .agility, leap_ticks, cells.agility.len },
    };
    for (turns) |turn| {
        const kind, const frame_ticks, const frames = turn;
        const first = cell_of(kind, 0).?;
        try t.expectEqual(first, cell_of(kind, frame_ticks - 1).?);
        try t.expect(first != cell_of(kind, frame_ticks).?);
        try t.expectEqual(first, cell_of(kind, frame_ticks * @as(u32, @intCast(frames))).?);
    }
}

test "a turning pip keeps one ink box over its frames, so its pile never jitters" {
    const t = std.testing;
    for ([_][]const u32{ &cells.stun, &cells.slow, &cells.poison, &cells.agility }) |frames| {
        const first = ink_of(frames[0]);
        for (frames[1..]) |frame| {
            const ink = ink_of(frame);
            try t.expectEqual(.{ first.x0, first.x1, first.y1 }, .{ ink.x0, ink.x1, ink.y1 });
        }
    }
}

test "a mob's tint: cold slowed, green poisoned, both in turn, none annoying" {
    const t = std.testing;
    var game = Game.init_plain();
    const carrier = Status.Carrier.mob(0);
    try t.expectEqual(palette.Tint.none, tint(&game.statuses, game.tick, .mob(0)));
    game.statuses.add(carrier, .annoying, 60, 1);
    try t.expectEqual(palette.Tint.none, tint(&game.statuses, game.tick, .mob(0)));
    game.statuses.clear(carrier);
    game.statuses.add(carrier, .slow, 60, 1);
    try t.expectEqual(palette.Tint.cold, tint(&game.statuses, game.tick, .mob(0)));
    game.statuses.add(carrier, .poison, 60, 1);
    var seen: std.EnumSet(palette.Tint) = .empty;
    for (0..2 * tint_ticks) |tick| {
        game.tick = @intCast(tick);
        seen.insert(tint(&game.statuses, game.tick, .mob(0)));
    }
    try t.expect(seen.eql(.initMany(&.{ .cold, .poison })));
    const sheet_cell: layout.Cell = @bitCast(
        tinted(&game.statuses, game.tick, .mob(0), false, view_mob.sprite(&game, 0)).cell,
    );
    try t.expect(sheet_cell.tint != 0);
    const flashed: layout.Cell = @bitCast(
        tinted(&game.statuses, game.tick, .mob(0), true, view_mob.sprite(&game, 0)).cell,
    );
    try t.expectEqual(@backingInt(palette.Tint.flash), flashed.tint);
}

// ticks of one limp beat mob 0 sags
fn sagged(game: *const Game) u32 {
    var ticks: u32 = 0;
    for (0..limp_beat) |tick| {
        ticks += @intFromFloat(limp_dy(&game.mobs, &game.statuses, @intCast(tick), 0));
    }
    return ticks;
}

test "a mob armed by its burn keeps its own colours, another burning one is red" {
    const t = std.testing;
    var statuses: Status = .{};
    const rule = Status.rules.get(.burn);
    statuses.add(.mob(0), .burn, Status.lasts(.demon, .burn, rule.ticks), rule.max);
    statuses.add(.mob(1), .burn, Status.lasts(.ogre, .burn, rule.ticks), rule.max);
    try t.expectEqual(palette.Tint.none, tint(&statuses, 0, .mob(0)));
    try t.expectEqual(palette.Tint.burn, tint(&statuses, 0, .mob(1)));
}

test "a hamstrung mob limps as it walks or winds up, a beat's share of it, standing never" {
    const t = std.testing;
    var game = Game.init_plain();
    game.mobs.walked[0] = true;
    try t.expectEqual(0, sagged(&game));
    game.statuses.add(Status.Carrier.mob(0), .hamstrung, 1, 2);
    try t.expectEqual(limp_sag_ticks, sagged(&game));
    game.mobs.walked[0] = false;
    game.mobs.state[0] = .patrol;
    try t.expectEqual(0, sagged(&game));
    game.mobs.state[0] = .windup;
    try t.expectEqual(limp_sag_ticks, sagged(&game));
}

test "a burning mob's hp bar: red to its hp, the burning px darker, none unburnt" {
    const t = std.testing;
    var game = Game.init_plain();
    const carrier = Status.Carrier.mob(0);
    var buffers: Sorted.Buffers(2 * view_mob.bar_w + 2, 0) = .{};
    var sorted = buffers.sorted();
    hp_bar(&sorted, &game.mobs, &game.statuses, 0, 0);
    try t.expectEqual(0, sorted.n);
    game.statuses.add(carrier, .burn, 600, 3);
    const most = game.mobs.row(0).hp;
    game.mobs.hp[0] = most / 2;
    for (0..30) |_| _ = game.statuses.burn(carrier);
    hp_bar(&sorted, &game.mobs, &game.statuses, 0, 0);
    try t.expectEqual(view_mob.bar_w, sorted.n);
    var reds: usize = 0;
    var wines: usize = 0;
    for (sorted.items[0..sorted.n]) |keyed| {
        reds += @intFromBool(keyed.s.cell == game_fx_particle.shape_cell(.dot, .red, true));
        wines += @intFromBool(keyed.s.cell == game_fx_particle.shape_cell(.dot, .wine, true));
    }
    try t.expect(reds >= 3 and reds <= view_mob.bar_w / 2);
    try t.expect(wines <= 1);
}

test "clap marks: a full stack blinks faster as its wait runs out, a part stack never" {
    const t = std.testing;
    var game = Game.init_plain();
    const carrier = Status.Carrier.mob(0);
    const kind = game.mobs.kind[0];
    const most = Status.max_for(kind, .clap);
    try t.expect(most > 1);
    for (0..most - 1) |_| game.statuses.add(carrier, .clap, 60, most);
    try t.expect(!clap_blinked(&game.statuses, kind, carrier));
    game.statuses.add(carrier, .clap, 60, most);
    game.statuses.pin(carrier, .clap, Glove.clap_wait);
    var out: [Status.capacity]Status.Drop = undefined;
    var toggles = [2]u32{ 0, 0 };
    var was = clap_blinked(&game.statuses, kind, carrier);
    try t.expect(!was);
    for (1..Glove.clap_wait) |waited| {
        _ = game.statuses.tick(&out);
        const now = clap_blinked(&game.statuses, kind, carrier);
        toggles[waited * 2 / Glove.clap_wait] += @intFromBool(now != was);
        was = now;
    }
    try t.expect(toggles[1] > 2 * toggles[0]);
}

// the stun whirl looked recoloured when a tree lower on the screen was drawn over it
test "a mob's pips draw over a world sprite lower on the screen, a tree before it" {
    const t = std.testing;
    var game = Game.init_plain();
    _ = game.statuses.stun(Status.Carrier.mob(0), 3, 3);
    var buffers: Sorted.Buffers(16, 0) = .{};
    var sorted = buffers.sorted();
    const mob_key = game.mobs.drawn_at(0)[1] + game.mobs.size_px(0);
    const tree = cell.sprite(0, mob_key + 400, cell.at(0, 0), 1, 2);
    sorted.add(tree);
    add(&sorted, &game.mobs, &game.statuses, game.tick, 0, mob_key);
    sorted.sort();
    try t.expect(sorted.n > 1);
    try t.expectEqual(tree.cell, sorted.items[0].s.cell);
}

// the sprites of `cell` piles adds for mob 0, in draw order
fn pile_of(game: *const Game, sheet_cell: u32, out: []layout.Sprite) usize {
    var buffers: Sorted.Buffers(16, 0) = .{};
    var sorted = buffers.sorted();
    piles(&sorted, &game.mobs, &game.statuses, game.tick, 0, 0);
    var n: usize = 0;
    for (sorted.items[0..sorted.n]) |item| if (item.s.cell == sheet_cell) {
        out[n] = item.s;
        n += 1;
    };
    return n;
}

test "piles: a stack 3 px over the last, the newest drops onto it, side by side, centred" {
    const t = std.testing;
    var game = Game.init_plain();
    const carrier = Status.Carrier.mob(0);
    var out: [Status.capacity]Status.Drop = undefined;
    game.statuses.add(carrier, .slow, 600, 2);
    game.statuses.add(carrier, .slow, 600, 2);
    game.statuses.add(carrier, .poison, 600, 3);
    for (0..drop_px * drop_ticks) |_| _ = game.statuses.tick(&out);
    const slow_cell = cell_of(.slow, game.tick).?;
    const poison_cell = cell_of(.poison, game.tick).?;
    var slow: [4]layout.Sprite = undefined;
    var poison: [4]layout.Sprite = undefined;
    try t.expectEqual(2, pile_of(&game, slow_cell, &slow));
    try t.expectEqual(1, pile_of(&game, poison_cell, &poison));
    try t.expectEqual(slow[0].x, slow[1].x);
    try t.expectEqual(slow[0].y - rise_px, slow[1].y);
    const slow_ink = ink_of(slow_cell);
    const poison_ink = ink_of(poison_cell);
    const slow_left = slow[0].x + @as(f32, @floatFromInt(slow_ink.x0));
    const poison_left = poison[0].x + @as(f32, @floatFromInt(poison_ink.x0));
    const slow_w: f32 = @floatFromInt(slow_ink.x1 - slow_ink.x0);
    const poison_w: f32 = @floatFromInt(poison_ink.x1 - poison_ink.x0);
    try t.expectEqual(slow_left + slow_w + pile_gap_px, poison_left);
    const middle = fight_shield.middle(&game.mobs, 0)[0];
    try t.expect(@abs((slow_left + poison_left + poison_w) / 2 - middle) <= 1);
    const slow_bottom = slow[0].y + @as(f32, @floatFromInt(slow_ink.y1));
    const poison_bottom = poison[0].y + @as(f32, @floatFromInt(poison_ink.y1));
    try t.expectEqual(slow_bottom, poison_bottom);

    game.statuses.add(carrier, .poison, 600, 3);
    try t.expectEqual(2, pile_of(&game, poison_cell, &poison));
    try t.expectEqual(poison[0].y - rise_px - drop_px, poison[1].y);
    for (0..drop_px * drop_ticks) |_| _ = game.statuses.tick(&out);
    _ = pile_of(&game, poison_cell, &poison);
    try t.expectEqual(poison[0].y - rise_px, poison[1].y);

    game.mobs.shield[0].crack();
    _ = pile_of(&game, slow_cell, &slow);
    const shield_top = fight_shield.middle(&game.mobs, 0)[1] - fight_shield.half_px;
    try t.expectEqual(shield_top - over_px, slow[0].y + @as(f32, @floatFromInt(slow_ink.y1)));
}
