//! the weapon in his hand: carried in every facing between two blows, turned by its beats in one

const std = @import("std");
const trig = @import("engine:trig.zig");
const Player = @import("../../Player.zig");
const player_look = @import("../../player/look.zig");
const wield = @import("../../player/wield.zig");
const Cutout = @import("../../art/weapon/Cutout.zig");
const art_weapon_hedgecutter = @import("../../art/weapon/hedgecutter.zig");
const moonstone = @import("../../art/weapon/moonstone.zig");
const dreckknife = @import("../../art/weapon/dreckknife.zig");
const herdpole = @import("../../art/weapon/reach/herdpole.zig");
const fallowscythe = @import("../../art/weapon/fallowscythe.zig");
const flying = @import("../../art/weapon/dreck/flying.zig");
const whetstone = @import("../../art/weapon/hedgecutter/whetstone.zig");
const fight_weapon_dreck = @import("../../fight/weapon/dreck.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const key_bias = @import("../key_bias.zig");
const Layer = @import("Layer.zig");
const FightSeen = @import("Seen.zig");
const fight_bridgebreaker = @import("bridgebreaker.zig");

pub const max_sprites = 900;

// the clips' step: a film frame is 2 ticks
const film_ticks = 2;
// his face stays free, px round his feet
const face = [2]i32{ -6, 7 };
const hair = -22;
const feet = [2]f32{ 8, 30 };
// film frames a drop swells at the hemlock scythe's point, and its straw's sway starts over
const drop_frames = 24;
const scythe_turns = 2000;

/// does he carry the weapon of his class drawn by rule now
pub fn shown(seen: FightSeen) bool {
    const player = seen.player;
    if (!wield.is_drawn(player)) return false;
    if (player.grip != null or player.flinching()) return false;
    const hands_full = seen.carry.held != null or seen.carry.hold.lift > 0 or
        seen.carry.hold.throw > 0;
    if (hands_full) return false;
    return switch (player.mode) {
        .idle, .walk, .run => true,
        .attack => wield.shown(player) != null,
        .roll, .swap, .morph => false,
    };
}

// where the weapon is now: degrees on the screen as he faces right or up and down, the hand
const Placed = struct {
    degrees: f64,
    hand: [2]f64,
    behind: bool,
    turned: bool = false,
    bright: f64,
    stone: @FieldType(wield.Shown, "stone") = null,
    body: ?wield.Body = null,
    pole: ?wield.Pole = null,
    scythe: ?fallowscythe.Head = null,
};

fn placed(seen: FightSeen) Placed {
    const player = seen.player;
    if (wield.shown(player)) |blow| {
        const coat = player_look.reach(player).hand;
        const shakes: f64 = if (blow.trembles) @floatFromInt(seen.tick / film_ticks % 2) else 0;
        return .{
            .degrees = blow.degrees,
            .hand = .{
                blow.hand[0] + shakes + @as(f64, @floatFromInt(coat[0])),
                blow.hand[1] + @as(f64, @floatFromInt(coat[1])),
            },
            .behind = blow.behind,
            .turned = blow.turned,
            .bright = blow.bright,
            .stone = blow.stone,
            .body = blow.body,
            .pole = blow.pole,
            .scythe = blow.scythe,
        };
    }
    const rest = wield.at_rest(player);
    return .{
        .degrees = rest.degrees,
        .hand = rest.hand,
        .behind = rest.behind,
        .bright = player.edge.share(),
        .pole = rest.pole,
        .scythe = rest.scythe,
    };
}

pub noinline fn add(sorted: *Sorted, seen: FightSeen, figure: layout.Sprite, feet_key: f32) void {
    if (!shown(seen)) return;
    const player = seen.player;
    if (player.fighter() == .bridgebreaker) return beam(sorted, seen, figure, feet_key);
    const now = placed(seen);
    const upright = player.dir == .down or player.dir == .up;
    const raised = trig.sin(std.math.degreesToRadians(now.degrees)) < 0;
    var cutout: Cutout = undefined;
    cutout.begin();
    const level: u2 = @intCast(seen.blade_look);
    if (player.fighter() == .moon) moonstone.draw(&cutout, .{
        .level = level,
        .degrees = now.degrees,
        .turned = now.turned,
        .share = if (upright) moonstone.foreshortened(now.degrees) else 1,
        .beat = @floatFromInt(seen.tick / film_ticks % moonstone.turns),
    });
    if (player.fighter() == .dreck) dreckknife.draw(&cutout, dirty(seen, level, now));
    if (now.pole) |pole| herdpole.draw(&cutout, .{
        .level = level,
        .degrees = now.degrees,
        .front = pole.front,
        .share = pole.share,
        .turned = pole.turned,
        .two = pole.two,
        .hang = &seen.runs.reach.hang,
    });
    if (player.fighter() == .hedgecutter) art_weapon_hedgecutter.draw(&cutout, .{
        .level = level,
        .degrees = @round(now.degrees),
        .turned = now.turned,
        .bright = now.bright,
        .hangs = upright and raised,
        .beat = @floatFromInt(seen.tick / (2 * film_ticks) % 40),
    });
    if (now.scythe) |head| fallowscythe.draw(&cutout, reaping(seen, level, head, now.hand));
    if (now.stone) |stone| whetstone.draw(&cutout, .{
        .level = level,
        .degrees = now.degrees,
        .along = stone.along,
        .on = stone.on,
        .hand = now.hand,
        .dir = player.dir,
    });

    var layer: Layer = undefined;
    layer.begin(seen.cam);
    var pen = layer.lit_pen();
    const foot = [2]f32{ @round(figure.x) + feet[0], @round(figure.y) + feet[1] };
    if (player.dir == .left) pen.mirror = foot[0] - 0.5;
    // the scythe is drawn round his ground point, its head goes round him
    const hand = if (now.scythe != null) [2]i32{ 0, 0 } else [2]i32{
        @intFromFloat(@round(now.hand[0])), @intFromFloat(@round(now.hand[1])),
    };
    const chin: i32 = if (player.dir == .down and player.mode == .attack) -5 else -10;
    // the blade under the stone points at the eye: the grip's end lies behind his head
    const top: i32 = if (player.dir == .down and now.stone != null) -12 else -2 * Cutout.middle;
    // both his arms go up before his face as he loads the knife over his brow
    const arms_up = player.fighter() == .dreck and loads_heavy(player);
    const covers_face = player.dir == .up or arms_up or draws_over(now);
    put(&cutout, pen, foot, hand, if (covers_face) null else chin, top);
    const on_foe = player.mode == .attack and player.fighter() == .dreck and
        fight_weapon_dreck.wipes(player.move);
    const before = if (on_foe) key_bias.wiping else key_bias.sword_front;
    const key = if (now.behind != draws_over(now)) key_bias.sword_behind else before;
    layer.put(sorted, feet_key + key);
    if (player.fighter() == .dreck) wet(sorted, seen, &layer, &cutout, now, foot, feet_key);
}

// the scythe in his hand: its straw trails as he goes, the green one's drop swells while he rests
fn reaping(
    seen: FightSeen,
    level: u2,
    head: fallowscythe.Head,
    hand: [2]f64,
) fallowscythe.Seen {
    const player = seen.player;
    const swells = player.mode != .attack;
    const beat = seen.tick / film_ticks;
    const full: f64 = @floatFromInt(beat % drop_frames);
    return .{
        .level = level,
        .head = head,
        .hand = hand,
        .beat = @floatFromInt(beat % scythe_turns),
        .pace = switch (player.mode) {
            .walk => 1.7,
            .run => 3.3,
            .idle, .roll, .attack, .swap, .morph => 0,
        },
        .drop = if (swells) @max(0, (full - 6) / (drop_frames - 6)) else 0,
    };
}

// a stab's tongue of light and filth, and at level 3 the flies that come with the knife
fn wet(
    sorted: *Sorted,
    seen: FightSeen,
    layer: *Layer,
    cutout: *Cutout,
    now: Placed,
    foot: [2]f32,
    feet_key: f32,
) void {
    const player = seen.player;
    layer.begin(seen.cam);
    var pen = layer.lit_pen();
    if (player.dir == .left) pen.mirror = foot[0] - 0.5;
    const at = [2]f64{ foot[0] + now.hand[0], foot[1] + now.hand[1] };
    if (seen.blade_look == 2) {
        const turn: Cutout.Turn = .of(now.degrees);
        const point = [2]f64{ at[0] + turn.cos * 10, at[1] + turn.sin * 10 };
        const beat: f64 = @floatFromInt(seen.tick / film_ticks % dreckknife.turns);
        flying.flies(pen, point, beat, player.mode == .attack);
    }
    if (tongue_frame(player)) |frame| {
        cutout.begin();
        const level: u2 = @intCast(seen.blade_look);
        flying.tongue(cutout, level, dreckknife.reach[level], now.degrees, frame);
        cutout.stamp(pen, .{ @round(at[0]), @round(at[1]) });
    }
    const before = if (player.dir == .up) key_bias.sword_behind else key_bias.wiping;
    layer.put(sorted, feet_key + before);
}

fn tongue_frame(player: *const Player) ?usize {
    if (player.mode != .attack) return null;
    const blow = fight_weapon_dreck.blow(player.move) orelse return null;
    if (blow == .parry or fight_weapon_dreck.wipes(player.move)) return null;
    const windup = player.spec().windup;
    if (player.mode_ticks < windup) return null;
    const frame = (player.mode_ticks - windup) / film_ticks;
    return if (frame < flying.tongue_frames) frame else null;
}

// lifted over his shoulder for the second stab it stands behind his head
fn draws_over(now: Placed) bool {
    const body = now.body orelse return false;
    return switch (body) {
        .blow => |blow| blow.arc == .hook and blow.frame == 0,
        .walks, .carries, .runs => false,
    };
}

fn loads_heavy(player: *const Player) bool {
    return player.mode == .attack and player.move == .charge;
}

// the knife as filthy as its last blows left it
fn dirty(seen: FightSeen, level: u2, now: Placed) dreckknife.Seen {
    const player = seen.player;
    const blade = &seen.runs.dreck.blade;
    const strikes = player.mode == .attack and player.spec().out(player.mode_ticks);
    const haul = if (wield.hauling(player)) |film| film.at(player.mode_ticks) else null;
    return .{
        .level = level,
        .degrees = @round(now.degrees),
        .dirt = blade.dirt,
        .shines = blade.shines > 0,
        .flat = strikes and fight_weapon_dreck.wipes(player.move),
        .sunk = if (haul) |frame| frame.sunk else false,
        .roll = if (haul) |frame| frame.roll else 0,
        .drop = if (loads_heavy(player)) blade.hangs(wield.held_for(player), level) else 0,
        .hand = .{ @intFromFloat(@round(now.hand[0])), @intFromFloat(@round(now.hand[1])) },
        .arm = knife_arm(player, now),
        .beat = @floatFromInt(seen.tick / film_ticks % dreckknife.turns),
    };
}

// carried, loaded or laid on a foe from the side: his body has no arm that reaches the knife
fn knife_arm(player: *const Player, now: Placed) ?dreckknife.Arm {
    if (player.dir == .up or player.dir == .down) return null;
    if (loads_heavy(player)) return .{ .from = .{ 4, -8 }, .elbow = .{ 10, -14 } };
    const body = now.body orelse return .{ .from = .{ 2, -10 } };
    return switch (body) {
        .blow => |blow| if (blow.arc == .drag and blow.frame < 3)
            .{ .from = .{ 5, -7 } }
        else
            null,
        .walks, .carries, .runs => null,
    };
}

fn beam(sorted: *Sorted, seen: FightSeen, figure: layout.Sprite, feet_key: f32) void {
    const player = seen.player;
    const foot = [2]f64{ @round(figure.x) + feet[0], @round(figure.y) + feet[1] };
    if (wield.shown(player)) |blow| {
        const shakes: f64 = if (blow.trembles) @floatFromInt(seen.tick / film_ticks % 2) else 0;
        fight_bridgebreaker.held(sorted, seen, blow.beam.?, blow.behind, foot, feet_key, shakes);
        return;
    }
    const rest = wield.at_rest(player);
    fight_bridgebreaker.held(sorted, seen, rest.beam.?, rest.behind, foot, feet_key, 0);
}

fn put(
    cutout: *const Cutout,
    pen: Layer.Pen,
    foot: [2]f32,
    hand: [2]i32,
    chin: ?i32,
    top: i32,
) void {
    for (cutout.from[0]..cutout.to[0]) |row| for (cutout.from[1]..cutout.to[1]) |column| {
        const color = cutout.px[row][column];
        if (color == .clear) continue;
        const x = @as(i32, @intCast(column)) - Cutout.middle + hand[0];
        const y = @as(i32, @intCast(row)) - Cutout.middle + hand[1];
        if (y < top) continue;
        if (chin) |under| if (x > face[0] and x < face[1] and y > hair and y < under) continue;
        pen.put(foot[0] + @as(f64, @floatFromInt(x)), foot[1] + @as(f64, @floatFromInt(y)), color);
    };
}

test "he carries his blade standing, walking and running, on his other side as he looks left" {
    const Game = @import("../../Game.zig");
    const fight = @import("../fight.zig");
    const t = std.testing;
    var game = Game.init();
    var aside: [2]f32 = @splat(0);
    for ([_]Player.Mode{ .idle, .walk, .run }) |mode| for ([_]SheetStrip.Dir{
        .right, .left, .down, .up,
    }) |dir| {
        game.player.mode = mode;
        game.player.dir = dir;
        const figure = player_look.sprite_at(&game.player, 0);
        const seen = fight.seen(&game, .{ figure.x - 100, figure.y - 80 }, .{ 320, 180 });
        var buffers: Sorted.Buffers(max_sprites, 0) = .{};
        var sorted = buffers.sorted();
        add(&sorted, seen, figure, 100);
        try t.expect(sorted.n > 20 and sorted.n <= max_sprites / 2);
        var middle: f32 = 0;
        for (sorted.items[0..sorted.n]) |item| middle += item.s.x - figure.x - 8;
        if (dir == .right) aside[0] = middle;
        if (dir == .left) aside[1] = middle;
    };
    try t.expect(aside[0] * aside[1] < 0);
    // in a blow too, on the body its beats name
    game.player.mode = .attack;
    game.player.move = .light1;
    for (0..game.player.spec().total()) |tick| {
        game.player.mode_ticks = @intCast(tick);
        const figure = player_look.sprite_at(&game.player, 0);
        const seen = fight.seen(&game, .{ figure.x - 100, figure.y - 80 }, .{ 320, 180 });
        var buffers: Sorted.Buffers(max_sprites, 0) = .{};
        var sorted = buffers.sorted();
        add(&sorted, seen, figure, 100);
        try t.expect(sorted.n > 20);
    }
    game.player.mode = .roll;
    const figure = player_look.sprite_at(&game.player, 0);
    try t.expect(!shown(fight.seen(&game, .{ figure.x - 100, figure.y - 80 }, .{ 320, 180 })));
}
