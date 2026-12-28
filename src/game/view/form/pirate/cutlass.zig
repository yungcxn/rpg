//! the pirate's cutlass and pistols as drawn on the world: in his hands, their fire, x and coin

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const hand = @import("hand.zig");
const daylight = @import("engine:daylight.zig");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const RowPen = @import("RowPen.zig");
const Glimpse = @import("cutlass/Glimpse.zig");
const lies_flat = @import("cutlass/lies_flat.zig");
const upright = @import("cutlass/upright.zig");
const on_foe = @import("cutlass/on_foe.zig");
const BladeInHands = @import("../../../system/weapon/Cutlass/BladeInHands.zig");
const Swept = @import("../../../system/weapon/Cutlass/Swept.zig");
const cloak = @import("../../../art/form/pirate/pistol/cloak.zig");
const cutlass_blade = @import("../../../art/form/pirate/pistol/cutlass_blade.zig");
const firearm = @import("../../../art/form/pirate/pistol/firearm.zig");
const flip = @import("../../../art/form/pirate/pistol/flip.zig");
const grave = @import("../../../art/form/pirate/pistol/grave.zig");
const mark = @import("../../../art/form/pirate/pistol/mark.zig");
const pistol_fire = @import("../../../art/form/pirate/pistol/pistol_fire.zig");
const sweep = @import("../../../art/form/pirate/pistol/sweep.zig");

/// the most sprites a frame, what the foes wear with it: the volley among twelve
pub const max_sprites = 7500;
// of them: what he holds, his coat, his moon and what turns over him
pub const his_most = 750;

const under_him = 3 * Glimpse.nudge;
const over_all = 10_000;
// the blade in the turf stands this far up the field of his hand's own line
const stuck_px = 1.5;

/// the squash of a foe, the x and the fire on him: scene.zig asks as it draws him
pub const squashed = on_foe.squashed;

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    if (!game.runs.cutlass.awake) return;
    var layer: Layer = undefined;
    var seen: Glimpse = undefined;
    seen.read(sorted, &layer, game, look, cam);
    draw(&seen, max_sprites -| worn(game));
}

/// `room`: sprites it may take, what the foes wear not among them
pub fn draw(seen: *const Glimpse, room: u32) void {
    const from = seen.sorted.n;
    const out = upright.ring_out(seen, room);
    lies_flat.add(seen, out);
    upright.add(seen, out);
    upright.trim(seen, from, room -| his_most);
    stands_stuck(seen);
    if (seen.held) |*held| in_hand(seen, held);
    over_him(seen);
}

fn worn(game: *const Game) u32 {
    var sprites: u32 = 0;
    for (0..game.mobs.n) |i| sprites += on_foe.worn_by(game, i);
    return sprites;
}

/// what mob i wears, drawn where it stands: whoever lifts its bar lifts this too
pub fn add_worn(sorted: *Sorted, game: *const Game, i: usize, key: f32) void {
    if (game.runs.cutlass.awake) on_foe.add(sorted, game, i, key);
}

/// mob i's sprite as high as a shot threw it, and to a side as it shakes
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const cutlass = &game.runs.cutlass;
    if (!cutlass.awake) return;
    sprite.* = cell.off_ground(sprite.*, cutlass.tosses.height(i, Glimpse.now(game)));
    sprite.x += on_foe.shakes(game, i);
}

fn stands_stuck(seen: *const Glimpse) void {
    const blade = &seen.cutlass.blade;
    if (blade.where != .stuck) return;
    const stuck = upright.stuck_of(seen);
    const pen = seen.begin();
    seen.layer.floats = false;
    stuck.draw(pen, seen.since(blade.since), seen.t());
    stuck.mound(seen.ground_seen.stands(pen, stuck.at));
    const wet = seen.ground_seen.is_wet(stuck.at);
    const key: f32 = @floatCast(stuck.at[1] - stuck_px);
    hand.put_standing(seen.layer, seen.sorted, key, stuck.at[1], wet);
}

fn in_hand(seen: *const Glimpse, held: *const BladeInHands) void {
    const cutlass = seen.cutlass;
    // under him and the blade itself
    if (cutlass.swept.since(seen.tick)) |since| {
        const air = seen.begin_on_him();
        seen.layer.floats = seen.ground_seen.has_water;
        moon(air, &cutlass.swept, held, since);
        seen.put_over(seen.man() - under_him - Glimpse.nudge);
    }
    const under = seen.begin_on_him();
    if (cutlass.silk.count > 0) cutlass.silk.draw(under, held.feet, seen.t());
    if (cutlass.volley) |*volley| if (volley.coat > 0) cloak.draw(under, .{
        .feet = held.feet,
        .half = @min(volley.coat, cloak.widest),
        .level = seen.level,
        .behind = held.one.dir == .up,
    }, seen.t());
    arms(under, held, true);
    seen.put_over(seen.man() - under_him);

    arms(seen.begin_on_him(), held, false);
    seen.put_over(seen.man() + Glimpse.nudge);
}

// his other hand is the far one
fn arms(pen: RowPen, held: *const BladeInHands, behind: bool) void {
    for ([2]usize{ 1, 0 }) |i| {
        if (held.pistols_behind[i] != behind) continue;
        if (held.pistols[i]) |pistol| firearm.draw(pen, pistol);
    }
    if (held.cutlass_behind != behind) return;
    if (held.cutlass) |blade| cutlass_blade.draw(pen, blade);
}

fn moon(pen: RowPen, swept: *const Swept, held: *const BladeInHands, since: u32) void {
    var ways: [sweep.life + 1]sweep.Way = undefined;
    var degrees: f64 = swept.ways[0].degrees;
    for (ways[0..swept.count], swept.ways[0..swept.count]) |*way, kept| {
        // the marks write an angle 360 apart now and then: the short way from one to the next
        const on = kept.degrees - degrees;
        degrees += on - 360 * @round(on * (1.0 / 360.0));
        way.* = .{ .hand = Glimpse.ground(kept.hand), .degrees = degrees, .long = kept.long };
    }
    const to_a_side = held.one.dir == .left or held.one.dir == .right;
    sweep.draw(pen, .{
        .level = swept.level,
        .ways = ways[0..swept.count],
        .since = since,
        .feet = held.feet,
        .left = swept.left,
        .turned = swept.turned,
        .opens = if (to_a_side) BladeInHands.opens(held.one.move) else 1,
        .sinks = if (to_a_side) 5 else std.math.inf(f64),
    });
}

fn over_him(seen: *const Glimpse) void {
    const blade = &seen.cutlass.blade;
    if (blade.where == .loose) {
        upright.flung_of(seen).draw(seen.begin(), seen.since(blade.since), seen.t());
        seen.put_over(seen.cam[1] + over_all);
    }
    const thrown = &(seen.cutlass.flip orelse return);
    const pen = seen.begin();
    const way = upright.way_of(thrown);
    if (thrown.side) |side| {
        flip.face(pen, way.palm, side, seen.since(thrown.known_at));
    } else {
        flip.draw(pen, &way, seen.since(thrown.thrown_at));
    }
    seen.put(seen.cam[1] + over_all);
}

// the color of every fire of his, as his gun's
const fire_color = 0xffa040;
const Shine = struct { radius: f32, age: u32, life: u32, height: f32 };

/// what burns of it lights the night, for the frames its light on the ground has: written to `out`,
/// how many. by day none
pub fn lights(game: *const Game, sun: [3]f32, out: []layout.Light) usize {
    const cutlass = &game.runs.cutlass;
    const color = daylight.by_night(fire_color, sun);
    if (!cutlass.awake or color == 0) return 0;
    var list: std.ArrayList(layout.Light) = .initBuffer(out);
    for (&cutlass.marks.list, 0..) |*one, i| {
        const age = cutlass.marks.age(i, Glimpse.now(game)) orelse continue;
        const at = Glimpse.ground(one.at);
        switch (one.what) {
            .bark => |bark| shine(&list, at, color, .{
                .radius = 20 * bark.size,
                .age = age,
                .life = pistol_fire.flame_life,
                .height = one.up,
            }),
            .grave => if (age >= grave.throws_after) shine(&list, at, color, .{
                .radius = 36,
                .age = age - grave.throws_after,
                .life = grave.glow_life,
                .height = 2,
            }),
            .bolt, .bite, .scar, .part, .spray, .split, .pay, .broken, .thrown => {},
            .plates, .dropped, .gold, .gust, .earth => {},
        }
    }
    if (cutlass.flip) |*thrown| if (thrown.side == .skull) {
        shine(&list, Glimpse.ground(thrown.palm.at), color, .{
            .radius = 26,
            .age = (Glimpse.now(game) -| thrown.known_at) / 2,
            .life = flip.glow_life,
            .height = thrown.palm.up,
        });
    };
    for (cutlass.brands.of[0..game.mobs.n], 0..) |*brand, i| {
        if (brand.kept_at > Glimpse.now(game)) continue;
        const at = Glimpse.wide(fixed.px_float(game.mobs.feet(i)));
        shine(&list, at, color, .{
            .radius = 24,
            .age = (Glimpse.now(game) - brand.kept_at) / 2,
            .life = mark.kept_glow_life,
            .height = 9,
        });
    }
    return list.items.len;
}

// less and less till its fire is out, as the gun's
fn shine(list: *std.ArrayList(layout.Light), at: [2]f64, color: u32, one: Shine) void {
    if (one.age >= one.life or list.items.len == list.capacity) return;
    const gone = @as(f32, @floatFromInt(one.age)) / @as(f32, @floatFromInt(one.life));
    list.appendAssumeCapacity(.{
        .x = @floatCast(at[0]),
        .y = @floatCast(at[1]),
        .radius = one.radius * (1 - 0.6 * gone * gone),
        .color = color,
        .height = one.height,
    });
}

test {
    _ = @import("test_cutlass_drawn.zig");
}
