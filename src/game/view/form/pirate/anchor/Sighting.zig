//! what a frame of the pirate's anchor is drawn from: its state, the man it hangs on, the lists

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../../Game.zig");
const GameView = @import("../../../../View.zig");
const Player = @import("../../../../Player.zig");
const Layer = @import("../../../fight/Layer.zig");
const blink = @import("../../../blink.zig");
const RowPen = @import("../RowPen.zig");
const Ground = @import("../Ground.zig");
const hand = @import("../hand.zig");
const player_form_pirate = @import("../../../../player/form/pirate.zig");
const player_form_pirate_under = @import("../../../../player/form/pirate/under.zig");
const Anchor = @import("../../../../system/weapon/Anchor.zig");
const Whereabouts = @import("../../../../system/weapon/Anchor/Whereabouts.zig");
const InHands = @import("../../../../system/weapon/Gun/InHands.zig");
const Drips = @import("../../../../art/form/pirate/anchor/Drips.zig");
const forged = @import("../../../../art/form/pirate/anchor/forged.zig");
const Turn = @import("../../../../art/form/pirate/anchor/forged/Turn.zig");

const Sighting = @This();

/// a step down the field for what lies on him, up it for what he hides
pub const nudge = 0.04;
/// the strips sort him half a px down the field of his feet
pub const man_nearer = 0.5;
pub const soles_px = InHands.soles_px;

sorted: *Sorted,
layer: *Layer,
game: *const Game,
anchor: *const Anchor,
/// what comes off it all the time
shed: ?*const Drips,
level: u2,
/// his hat is the anchor's and he does not blink away: what he carries is seen
bodied: bool,
/// the ground under him, and how far from there he is drawn between two ticks
feet: [2]f64,
off: [2]f32,
/// his sword hand: where on the screen, whether his body hides it
fist: ?Fist,
ground_seen: Ground,
cam: [2]f32,
tick: u32,

pub const Fist = struct { at: [2]f64, hidden: bool };

pub fn of(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    look: GameView,
    cam: [2]f32,
) Sighting {
    const player = &game.player;
    const worn = player.form == .pirate and player.hats.set == .navy and player.mode != .morph;
    const drawn = player.drawn_at(look.draw_t) - fixed.px_float(player.pos);
    const feet = wide(player_form_pirate.ground(player.pos));
    return .{
        .sorted = sorted,
        .layer = layer,
        .game = game,
        .anchor = &game.runs.anchor,
        .shed = if (game.runs.anchor.sheds) &game.runs.anchor.shed else null,
        .level = level_of(player),
        .bodied = worn and !blink.off(game),
        .feet = feet,
        .off = .{ @round(drawn[0]), @round(drawn[1]) },
        .fist = if (worn) fist_of(player, feet) else null,
        .ground_seen = .of(game, cam),
        .cam = cam,
        .tick = game.tick,
    };
}

/// the anchor's level, whatever hat he has on by now
pub fn level_of(player: *const Player) u2 {
    return @max(1, player.hats.levels.get(.navy));
}

fn fist_of(player: *const Player, feet: [2]f64) ?Fist {
    const one = player_form_pirate.shown(player);
    const grip = player_form_pirate.gripped(player, one) orelse return null;
    return .{
        .at = .{ feet[0] + grip.fist[0], feet[1] - player.hop_lift() + grip.fist[1] },
        .hidden = grip.behind or one.dir == .up,
    };
}

/// strip frames, any count
pub fn t(seen: *const Sighting) u32 {
    return seen.tick / 2;
}

/// his own line of the field
pub fn man(seen: *const Sighting) f64 {
    return seen.feet[1] + seen.off[1];
}

/// it goes where he goes, between two ticks too
pub fn carried(where: Whereabouts.Where) bool {
    return switch (where) {
        .back, .hand, .towed => true,
        .out, .under, .risen => false,
    };
}

/// the anchor's drawing of its state
pub fn iron(seen: *const Sighting) forged.Anchor {
    const own = &seen.anchor.iron;
    const lies = lying(own);
    var at = ground(own.at);
    at[0] += trembles(seen);
    return .{
        .level = seen.level,
        .at = at,
        .up = own.up,
        .turn = lies orelse own.turn,
        .left = own.left,
        .sinks = !own.marked and lies == null,
        .eyes = forged.eyes_at(seen.level, seen.t()),
    };
}

// a big one its blow met makes it shake to and fro
fn trembles(seen: *const Sighting) f64 {
    const shaken = seen.anchor.shaken orelse return 0;
    if ((seen.tick -% shaken.tick) / 2 >= Anchor.shaken_frames) return 0;
    return if (seen.t() % 2 == 0) -1 else 1;
}

pub fn begin(seen: *const Sighting) RowPen {
    seen.layer.begin(seen.cam);
    return .{ .layer = seen.layer };
}

/// a clean layer that goes with him between two ticks
pub fn begin_on_him(seen: *const Sighting) RowPen {
    hand.begin_off(seen.layer, seen.cam, seen.off);
    return .{ .layer = seen.layer };
}

/// the same for what hangs on his chain: as he has come up it climbs out of his water after him,
/// from the middle of it to where it lies. the dash tows it over the grass
pub fn begin_on_chain(seen: *const Sighting) RowPen {
    const under = seen.dips();
    if (under == 0) return seen.begin_on_him();
    const aside: f32 = @floatCast(seen.feet[0] - ground(seen.anchor.iron.at)[0]);
    const inward = std.math.clamp(aside, -climbs * under, climbs * under);
    hand.begin_off(seen.layer, seen.cam, .{ seen.off[0] + @round(inward), seen.off[1] + under });
    seen.layer.below = @intFromFloat(@round(seen.man()));
    return .{ .layer = seen.layer };
}

/// px it is still under as it climbs
pub fn dips(seen: *const Sighting) f32 {
    const player = &seen.game.player;
    const dashes = player_form_pirate_under.skim_frame(player) != null;
    return if (dashes) 0 else seen.game.under.held_dips(player);
}

// px in to him for each px it is under
const climbs = 0.45;

// up and down the field it is seen from its end, a sword or a cross: tipped so far to the view that
// both its arms are seen it is an anchor there too, as the bodies' marks have it
fn lying(own: *const Whereabouts) ?Turn {
    if (own.marked or own.where != .out or @abs(own.turn.pitch) > 45) return null;
    const yaw = std.math.degreesToRadians(own.turn.yaw);
    const down = trig.sin(yaw);
    if (@abs(down) < 0.6) return null;
    const across = trig.cos(yaw);
    const angle = std.math.radiansToDegrees(trig.atan2(down * Turn.flat, across));
    const tipped = trig.hypot(across, down * @as(f64, if (down > 0) 0.6 else 0.75));
    return .seen(angle, @min(0.95, tipped));
}

/// a clean layer for what is kept in the field's own px
pub fn begin_on_field(seen: *const Sighting) RowPen {
    hand.begin_off(seen.layer, seen.cam, .{ 0, InHands.soles_px });
    return .{ .layer = seen.layer };
}

pub fn put(seen: *const Sighting, key: f64) void {
    seen.layer.put(seen.sorted, @floatCast(key));
}

/// what floats over the ground is lit where it stands, not where each of its rows would
pub fn put_over(seen: *const Sighting, key: f64, line: f64) void {
    const from = seen.sorted.n;
    seen.put(key);
    const drawn = seen.sorted.items[from..seen.sorted.n];
    // a sprite is lit from 32 px under it at most: what reaches higher is lit as one all the same
    var lit = line;
    for (drawn) |*item| lit = @min(lit, @as(f64, item.s.y) + layout.tile_px + 32);
    for (drawn) |*item| {
        const over = @as(f64, item.s.y) + layout.tile_px - lit;
        item.s = cell.feet_up(item.s, @intFromFloat(std.math.clamp(over, -32, 31)));
    }
}

/// where on the screen's ground a place of the field is: he stands `soles_px` under it
pub fn ground(field: [2]f32) [2]f64 {
    return .{ field[0], field[1] + InHands.soles_px };
}

pub fn wide(way: [2]f32) [2]f64 {
    return .{ way[0], way[1] };
}
