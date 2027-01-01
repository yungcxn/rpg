//! the zombie's box on the view: its shade, itself, its lid, who is in it, its arms, its chain

const std = @import("std");
const trig = @import("engine:trig.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Casket = @import("../../../system/weapon/Casket.zig");
const number = @import("../../../art/base/number.zig");
const stored = @import("../../../art/base/stored.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const nailed_box = @import("../../../art/form/zombie/nailed_box.zig");
const nailed_box_px = @import("../../../art/form/zombie/nailed_box_px.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_casket = @import("../../../player/form/zombie/casket.zig");
const view_mob = @import("../../mob.zig");
const Layer = @import("../../fight/Layer.zig");
const pressed_body = @import("../pirate/pressed_body.zig");
const laid = @import("laid.zig");
const TellySeen = @import("TellySeen.zig");

// the rule: Share.draw and Share.chain of agent/workfiles/art/zombie/game/jaws.py
const Tables = zombie_pack.Tables;
const Case = Tables.Of(.case);

pub const max_sprites = 1400;
/// its shade
pub const max_ground = 24;

/// `feet`: where his picture stands on this frame
pub const Seen = struct {
    game: *const Game,
    player: *const Player,
    run: *const Casket,
    feet: [2]f32,
    cam: [2]f32,
};

/// what its nails leave on whom they struck
pub fn add_marks(sorted: *Sorted, run: *const Casket) void {
    // its middle lies so far under his: the picture says so
    const lower = 3;
    const over_foe = 3;
    for (&run.nails.all) |*mark| {
        const frame = mark.at_frame() orelse continue;
        const row: f32 = @floatFromInt(mark.at[1]);
        const up: f32 = @floatFromInt(mark.up);
        const at = [2]f32{ @floatFromInt(mark.at[0]), row + lower - up };
        for (Tables.pieces(frame)) |piece| {
            const drawn = player_form_zombie.placed_piece(piece, at, mark.left);
            sorted.add_keyed(cell.unlit(stored.aloft(drawn, mark.up)), row + over_foe);
        }
    }
}

/// how it is seen on this frame
const Look = struct {
    chest: *const Chest,
    /// the px its foot stands on
    at: [2]f64,
    side: Side,
    /// degrees
    lid: f64,

    const Chest = @FieldType(Casket, "chest");
    const Side = @TypeOf(player_form_zombie.facing(undefined));

    fn of(game: *const Game, player: *const Player) Look {
        const chest = &game.runs.casket.chest;
        return .{
            .chest = chest,
            .at = .{ number.half_even(chest.at[0]), number.half_even(chest.at[1]) },
            .side = player_form_zombie.facing(player),
            .lid = lid_of(chest, game.tick),
        };
    }

    // shut and left alone it stirs: something in there lifts the lid
    fn lid_of(chest: *const Chest, tick: u64) f64 {
        const shut = 2;
        if (chest.lid >= shut or chest.lid_goes.runs()) return chest.lid;
        const every = 40;
        return switch (tick / 2 % every) {
            20 => 5,
            21 => 3,
            else => chest.lid,
        };
    }

    // so far open, who is in it stands out of it
    fn gapes(look: *const Look) bool {
        return look.lid > 24;
    }

    fn key(look: *const Look, over: f64) f32 {
        return @floatCast(look.chest.at[1] + over);
    }

    /// the picture of `move` as far over as it leans
    fn frame(look: *const Look, move: Case.Move) *const Tables.Frame {
        const stands = &look.chest.stands;
        const strip = Case.strip(move, stands.level, look.side);
        const least = -8;
        const apart = 2;
        const nth = number.half_even(stands.tilt / apart) - least / apart;
        const last: f64 = @floatFromInt(strip.count - 1);
        return &Tables.frames[strip.first + @as(u32, @intFromFloat(std.math.clamp(nth, 0, last)))];
    }

    fn lid_move(look: *const Look) Case.Move {
        // from behind no more of it is seen
        const most: f64 = if (look.side == .up) 24 else lid_apart * (lids.len - 1);
        return lids[number.count_of(@min(look.lid, most) / lid_apart)];
    }

    fn put(look: *const Look, sorted: *Sorted, move: Case.Move, over: f64) void {
        const stands = &look.chest.stands;
        const up = number.half_even(stands.jump);
        const flip = stands.side < 0;
        // the kit turns it over about the px it stands on, a picture about that px' left edge
        const aside: f64 = if (flip) 1 else 0;
        const at = [2]f32{ @floatCast(look.at[0] + aside), @floatCast(look.at[1] - up) };
        for (Tables.pieces(look.frame(move))) |piece| {
            const drawn = player_form_zombie.placed_piece(piece, at, flip);
            sorted.add_keyed(stored.aloft(drawn, @intFromFloat(up)), look.key(over));
        }
    }
};

/// degrees between two pictures of its lid
const lid_apart = 4;
const lids = blk: {
    var out: [20]Case.Move = undefined;
    for (&out, 0..) |*move, nth| {
        move.* = @field(Case.Move, std.fmt.comptimePrint("lid{d}", .{nth}));
    }
    break :blk out;
};

pub fn add(sorted: *Sorted, seen: Seen) void {
    const look: Look = .of(seen.game, seen.player);
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    draw_shade(layer.pen(), &look);
    layer.put(sorted, TellySeen.on_ground);

    const behind = look.side == .up;
    const lid_over: f64 = if (look.lid < 24) 0.2 else 0.15;
    look.put(sorted, .case, 0);
    look.put(sorted, look.lid_move(), if (behind) -0.2 else lid_over);
    add_arms(sorted, &layer, seen, look.key(switch (look.side) {
        .up => -0.4,
        .right => 0.3,
        // they reach past him
        .down => 12,
    }));
    add_chain(sorted, &layer, seen, look.key(0.25));
}

fn draw_shade(pen: Layer.Pen, look: *const Look) void {
    const wide = nailed_box.wide[look.chest.stands.level - 1] + 3;
    const high = 3.2;
    const most: i32 = @intFromFloat(@ceil(wide));
    var x = -most;
    while (x <= most) : (x += 1) {
        var y: i32 = -3;
        while (y <= 4) : (y += 1) {
            const across: f64 = @floatFromInt(x);
            const down: f64 = @floatFromInt(y);
            const out = [2]f64{ across / wide, (down - 0.5) / high };
            if (out[0] * out[0] + out[1] * out[1] > 1) continue;
            pen.shade(look.at[0] + across, look.at[1] + down);
        }
    }
}

// one shape after the other into one layer: the one that reaches furthest lies under the rest
fn add_arms(sorted: *Sorted, layer: *Layer, seen: Seen, key: f32) void {
    const run = seen.run;
    const chest = &run.chest;
    var order: [nailed_box.arms_most]u2 = undefined;
    var count: usize = 0;
    for (&run.hands, 0..) |*hand, nth| {
        if (!hand.is_out()) continue;
        order[count] = @intCast(nth);
        count += 1;
    }
    if (count == 0) return;
    std.sort.insertion(u2, order[0..count], run, reaches_further);

    layer.begin(seen.cam);
    for (order[0..count]) |nth| {
        const hand = &run.hands[nth];
        const from = chest.mouth(nth);
        const round = room_round(from, hand.tip);
        var shape: ZombieShape = undefined;
        shape.clear();
        if (hand.came_from()) |was| {
            const quick = trig.hypot(was[0] - hand.tip[0], was[1] - hand.tip[1]);
            if (quick > nailed_box_px.threads_from) nailed_box_px.draw_threads(
                &shape,
                chest.stands.level,
                less(was, round),
                less(hand.tip, round),
                @truncate(seen.game.tick / 2),
            );
        }
        lay(&shape, layer, round);
        shape.clear();
        nailed_box_px.draw(&shape, &.{
            .level = chest.stands.level,
            .nth = nth,
            .from = less(from, round),
            .tip = less(hand.tip, round),
            .open = hand.open,
            .bow = hand.bow,
        }, .{ @intFromFloat(round[0]), @intFromFloat(round[1]) });
        lay(&shape, layer, round);
    }
    layer.put(sorted, key);
}

fn reaches_further(run: *const Casket, one: u2, other: u2) bool {
    return off_box(run, one) > off_box(run, other);
}

fn off_box(run: *const Casket, nth: u2) f64 {
    const tip = run.hands[nth].tip;
    return @abs(tip[0] - run.chest.at[0]) + @abs(tip[1] - run.chest.at[1]);
}

/// the px a shape from `a` to `b` is drawn round: an elbow stands high over both, its picture has
/// more room up than down
fn room_round(a: [2]f64, b: [2]f64) [2]f64 {
    const under = 30;
    return .{ number.half_even((a[0] + b[0]) / 2), number.half_even(@max(a[1], b[1])) - under };
}

fn less(at: [2]f64, round: [2]f64) [2]f64 {
    return .{ at[0] - round[0], at[1] - round[1] };
}

fn lay(shape: *const ZombieShape, layer: *Layer, round: [2]f64) void {
    const at = [2]f32{ @floatCast(round[0]), @floatCast(round[1]) };
    laid.lay(shape, layer.lit_pen(), at, false);
}

fn add_chain(sorted: *Sorted, layer: *Layer, seen: Seen, key: f32) void {
    const chest = &seen.run.chest;
    const hand = player_form_zombie_casket.hand(seen.player);
    const ring = chest.stands.ring();
    const from = [2]f64{ seen.feet[0] + hand[0], seen.feet[1] + hand[1] };
    const to = [2]f64{ chest.at[0] + ring[0], chest.at[1] + ring[1] };
    const round = room_round(from, to);
    var shape: ZombieShape = undefined;
    shape.clear();
    nailed_box_px.draw_chain(&shape, less(from, round), less(to, round));
    laid.put(sorted, layer, seen.cam, &shape, round, key, false);
}

/// px off the ground who is in it is held
fn up_in(level: u2) f64 {
    return nailed_box.tall[level - 1] * 0.42;
}

/// px mob i is held up between the box and its lid, 0: it is not in it
pub fn raises(run: *const Casket, i: usize) f32 {
    if (!run.held or !run.is_in(i)) return 0;
    return @floatCast(number.half_even(up_in(run.chest.stands.level)));
}

/// in place of `sprite`: who is between the box and its lid, squashed; false: he is not in it
pub fn add_guest(sorted: *Sorted, game: *const Game, i: usize, sprite: layout.Sprite) bool {
    const run = &game.runs.casket;
    if (!run.held or !run.is_in(i)) return false;
    const look: Look = .of(game, &game.player);
    const stands = &look.chest.stands;
    const wide = nailed_box.wide[stands.level - 1];
    const jaw: f64 = if (look.gapes()) 1 else 0;
    // from behind the box is before him
    const across: f64, const up: f64, const over: f64 = switch (look.side) {
        .right => .{ stands.side * (4 + jaw), 0, 0.1 },
        .down => .{ wide * 0.75 + jaw, 0, 0.1 },
        .up => .{ -wide * 0.6 - 2 * jaw, 3 + jaw, -0.1 },
    };
    const plain = view_mob.sprite(game, i);
    const feet: layout.Size = @bitCast(plain.size);
    // one with his claws up sinks in deeper: no more of him looks out over the box
    const looks_out = 20;
    const taller = 1.06;
    const sinks = @max(0, pressed_body.tall(plain, feet) * taller - looks_out);
    const high = up_in(stands.level) + stands.jump + up - sinks;
    const at = [2]f64{
        number.half_even(look.chest.at[0] + across),
        look.at[1] - number.half_even(high),
    };
    var layer: Layer = undefined;
    layer.begin(.{
        @floatCast(at[0] - layout.max_art[0] / 2),
        @floatCast(at[1] - layout.max_art[1] / 2),
    });
    const pen = layer.lit_pen();
    const from = pressed_body.feet_of(plain, feet);
    const bend: pressed_body.Bend = .{
        .high = taller,
        .wide = if (look.lid > 30) 0.82 else 0.72,
    };
    var body = plain;
    body.cell = sprite.cell;
    pressed_body.draw(pen, body, from, at, bend);
    var skins: [view_mob.most_skins]layout.Sprite = undefined;
    for (skins[0..view_mob.skins(game, i, &skins)]) |*skin| {
        // what he wears and holds is in there with him, in his tint
        var worn: layout.Cell = @bitCast(skin.cell);
        worn.tint = @as(layout.Cell, @bitCast(sprite.cell)).tint;
        skin.cell = @bitCast(worn);
        pressed_body.draw(pen, skin.*, from, at, bend);
    }
    hides_past_hinge(&layer, &look);
    layer.put(sorted, look.key(over));
    return true;
}

// it opens to one side: nothing of him looks out where the lid hangs
fn hides_past_hinge(layer: *Layer, look: *const Look) void {
    const stands = &look.chest.stands;
    const wide = nailed_box.wide[stands.level - 1];
    const opens_right = look.side == .down or (look.side == .right and stands.side > 0);
    const edge = look.at[0] + if (opens_right) -wide else wide;
    const column: u16 = @intFromFloat(@round(edge - @as(f64, @floatFromInt(layer.corner[0]))));
    for (&layer.spans) |*span| {
        if (opens_right) span.from = @max(span.from, column) else span.to = @min(span.to, column);
    }
}

test {
    _ = @import("test_casket_drawn.zig");
}
