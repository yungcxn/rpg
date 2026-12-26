//! the cutlass's marks as what stands or flies, each on its own place of the field

const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const RowPen = @import("../RowPen.zig");
const view_mob = @import("../../../mob.zig");
const Glimpse = @import("Glimpse.zig");
const on_foe = @import("on_foe.zig");
const Litter = @import("../../../../system/weapon/Cutlass/Litter.zig");
const Airs = @import("../../../../system/weapon/Cutlass/Airs.zig");
const Flip = @import("../../../../system/weapon/Cutlass/Flip.zig");
const base_run = @import("../../../../art/base/run.zig");
const crumbs = @import("../../../../art/form/pirate/gun/piece/crumbs.zig");
const Blaze = @import("../../../../art/form/pirate/pistol/Blaze.zig");
const FlungBlade = @import("../../../../art/form/pirate/pistol/FlungBlade.zig");
const Stuck = @import("../../../../art/form/pirate/pistol/Stuck.zig");
const bullet_bite = @import("../../../../art/form/pirate/pistol/bullet_bite.zig");
const cloak = @import("../../../../art/form/pirate/pistol/cloak.zig");
const coin = @import("../../../../art/form/pirate/pistol/coin.zig");
const cut_spray = @import("../../../../art/form/pirate/pistol/cut_spray.zig");
const flip = @import("../../../../art/form/pirate/pistol/flip.zig");
const grave = @import("../../../../art/form/pirate/pistol/grave.zig");
const living = @import("../../../../art/form/pirate/pistol/living.zig");
const mark = @import("../../../../art/form/pirate/pistol/mark.zig");
const plates = @import("../../../../art/form/pirate/pistol/plates.zig");
const pistol_fire = @import("../../../../art/form/pirate/pistol/pistol_fire.zig");
const quarters = @import("../../../../art/form/pirate/pistol/quarters.zig");
const scar = @import("../../../../art/form/pirate/pistol/scar.zig");
const split = @import("../../../../art/form/pirate/pistol/split.zig");

// over a foe, his wounds and his x
const before_foe: f64 = 2;
// over him and all he holds
const before_him: f64 = 5 * Glimpse.nudge;
// so far apart on the field two of them still share a layer: what one hides of another is no sprite
const shares_px = 6;

const Part = struct {
    of: union(enum) { mark: *const Litter.Mark, air: *const Airs.Air },
    age: u32,
    line: f64,

    fn draw(part: *const Part, seen: *const Glimpse, clean: RowPen) void {
        switch (part.of) {
            .air => |air| shed(clean, air, .flying, part.age),
            .mark => |one| {
                const pen = seen.ground_seen.stands(clean, Glimpse.ground(one.at));
                thrown(pen, one, .flying, part.age);
                strikes(pen, one, part);
            },
        }
    }
};

// the parts by their place down the field, an insertion sort of 8 bytes each
const Order = struct { line: f32, part: u32 };

const most = @typeInfo(@FieldType(Litter, "list")).array.len +
    @typeInfo(@FieldType(Airs, "list")).array.len;

// px of a ring round him, and how many are told apart
const ring_px = 8;
pub const rings = 48;
// px past the view's edge a thing on the ground may still reach into it
const reaches_px = 64;

fn ring_of(seen: *const Glimpse, field: [2]f32) ?u8 {
    const at = Glimpse.ground(field);
    const x = at[0] - seen.cam[0];
    const y = at[1] - seen.cam[1];
    if (x < -reaches_px or x > layout.max_view[0] + reaches_px) return null;
    if (y < -reaches_px or y > layout.max_view[1] + reaches_px) return null;
    const far = trig.hypot(at[0] - seen.feet[0], at[1] - seen.feet[1]);
    return @intFromFloat(@min(rings - 1, far * (1.0 / @as(f64, ring_px))));
}

// about the sprites it adds on its strip frame `age`: fitted to 7600 frames of the volley among
// twelve and twenty four, where one lies over the other; 9 of 10 are off by less than 500
fn weight_of(one: *const Litter.Mark, age: u32) u32 {
    return switch (one.what) {
        .bark => |bark| switch (age) {
            0...pistol_fire.flame_life - 1 => fire: {
                const own = fires[one.level - 1] * bark.size * bark.size;
                break :fire @intFromFloat(own);
            },
            pistol_fire.flame_life...9 => 30,
            else => 16,
        },
        .bolt => 20,
        .bite => if (age < bullet_bite.flash_life) 60 else 40,
        .part => if (age < 13) 36 else 6,
        .spray => if (age < 14) 70 else 30,
        .scar => 60,
        .split => |x| if (x.big) 190 else 60,
        .pay => |coins| if (age < 52) 14 + 20 * @as(u32, coins) else 11 * @as(u32, coins),
        .grave => switch (age) {
            0...grave.throws_after - 1 => 270,
            grave.throws_after...13 => 530,
            14...21 => 450,
            22...39 => 180,
            else => 60,
        },
        .broken => |foe| share: {
            const whole = on_foe.weight_of(foe.mob, foe.dir);
            if (foe.sinks) break :share whole / 2;
            if (age < 30) break :share whole * 4 / 5;
            break :share if (age < 45) whole * 2 / 5 else whole / 20;
        },
        .plates => |count| 14 * @as(u32, count),
        .thrown, .dropped, .gold, .earth, .gust => 40,
    };
}
// a barrel's fire and its light on the turf at size 1, by level
const fires = [3]f32{ 195, 210, 300 };

/// the first ring round him whose things fall away: all of them weigh over `room` sprites
pub fn ring_out(seen: *const Glimpse, room: u32) u8 {
    var weights: [rings]u32 = undefined;
    for (&weights) |*weight| weight.* = 0;
    const marks = &seen.cutlass.marks;
    for (&marks.list, 0..) |*one, i| {
        const age = marks.age(i, seen.tick) orelse continue;
        weights[ring_of(seen, one.at) orelse continue] += weight_of(one, age);
    }
    const airs = &seen.cutlass.airs;
    for (&airs.list, 0..) |*air, i| {
        if (airs.age(i, seen.tick) == null) continue;
        weights[ring_of(seen, air.at) orelse continue] += 4;
    }
    var taken: u32 = 0;
    for (&weights, 0..) |*weight, ring| {
        taken += weight.*;
        if (taken > room) return @intCast(ring);
    }
    return rings;
}

/// of the sprites from `from` on the farthest from him go till `room` are left: `ring_out` reckons
/// what comes, this counts what came
pub fn trim(seen: *const Glimpse, from: usize, room: usize) void {
    const sorted = seen.sorted;
    const drawn = sorted.items[from..sorted.n];
    if (drawn.len <= room) return;
    var counts: [bands]u16 = @splat(0);
    for (drawn) |*item| counts[band_of(seen, &item.s)] += 1;
    var out: usize = 0;
    var kept: usize = 0;
    while (kept + counts[out] <= room) : (out += 1) kept += counts[out];
    sorted.n = from;
    for (drawn) |*item| {
        if (band_of(seen, &item.s) >= out) continue;
        sorted.items[sorted.n] = item.*;
        sorted.n += 1;
    }
}

// bands round him, each of the same ground: by the square of how far, no root; the last begins past
// the view's corner
const bands = 128;

fn band_of(seen: *const Glimpse, sprite: *const layout.Sprite) usize {
    const x: i32 = @intFromFloat(sprite.x - @as(f32, @floatCast(seen.feet[0])));
    const y: i32 = @intFromFloat(sprite.y + base_run.row - @as(f32, @floatCast(seen.feet[1])));
    return @min(bands - 1, @as(u32, @intCast(x * x + y * y)) >> 9);
}

/// it may be seen, and it is not among the farthest that fall away
pub fn stays(seen: *const Glimpse, at: [2]f32, out: u8) bool {
    return (ring_of(seen, at) orelse return false) < out;
}

/// all of it nearer to him than ring `out`
pub fn add(seen: *const Glimpse, out: u8) void {
    var parts: [most]Part = undefined;
    var n: usize = 0;
    const marks = &seen.cutlass.marks;
    for (&marks.list, 0..) |*one, i| {
        const age = marks.age(i, seen.tick) orelse continue;
        if (!stays(seen, one.at, out)) continue;
        parts[n] = .{
            .of = .{ .mark = one },
            .age = age,
            .line = line_of(seen, one) orelse continue,
        };
        n += 1;
    }
    const airs = &seen.cutlass.airs;
    for (&airs.list, 0..) |*air, i| {
        const age = airs.age(i, seen.tick) orelse continue;
        if (!stays(seen, air.at, out)) continue;
        parts[n] = .{
            .of = .{ .air = air },
            .age = age,
            .line = Glimpse.ground(air.at)[1] + if (air.kind == .ember) before_foe else before_him,
        };
        n += 1;
    }
    var order: [most]Order = undefined;
    for (parts[0..n], 0..) |*part, i| {
        const own: Order = .{ .line = @floatCast(part.line), .part = @intCast(i) };
        var at = i;
        while (at > 0 and order[at - 1].line > own.line) : (at -= 1) order[at] = order[at - 1];
        order[at] = own;
    }
    const man = seen.man();
    var from: usize = 0;
    while (from < n) {
        const first = parts[order[from].part].line;
        const pen = seen.begin();
        var to = from;
        while (to < n) : (to += 1) {
            const part = &parts[order[to].part];
            if (part.line > first + shares_px or (first < man) != (part.line < man)) break;
            part.draw(seen, pen);
        }
        seen.put(first);
        from = to;
    }
}

// where on the field it stands, null: it only lies
fn line_of(seen: *const Glimpse, one: *const Litter.Mark) ?f64 {
    const line = Glimpse.ground(one.at)[1];
    const up_field = one.look == .up;
    const him = if (up_field) seen.man() - Glimpse.nudge else @max(line, seen.man()) + before_him;
    return switch (one.what) {
        .bark => him,
        .bolt => |bolt| blk: {
            const end = Glimpse.ground(bolt.to)[1] + before_foe;
            break :blk if (up_field) end else @max(him, end);
        },
        .bite, .part, .split => line + before_foe,
        .gold => @max(line, seen.man()) + before_him,
        .broken => |foe| line + @as(f64, if (foe.sinks) before_foe else 0),
        .thrown => line + before_him + Glimpse.nudge,
        .scar, .spray, .pay, .plates => line + crumbs.nearer,
        .grave, .dropped, .earth => line + crumbs.nearer,
        .gust => null,
    };
}

/// what is thrown out of a mark: what of it flies, or what lies
pub fn thrown(pen: anytype, one: *const Litter.Mark, which: crumbs.Which, age: u32) void {
    const at = Glimpse.ground(one.at);
    const look = Glimpse.way_of(one.look);
    const seed = one.seed;
    switch (one.what) {
        .scar => for ([_]scar.Earth{ .clods, .turf }) |what|
            scar.earth(pen, &tear_of(one), what, which, age, seed),
        .part => |part| mark.sparks(pen, at, one.up, part, which, age, seed),
        .spray => cut_spray.draw(pen, at, one.up, look, one.level, which, age, seed),
        .bite => bullet_bite.sparks(pen, &lead_of(one), which, age, seed),
        .pay => |count| coin.pay(pen, at, one.up, count, look, which, age, seed),
        .grave => {
            for ([_]grave.Earth{ .turf, .clods, .crumbs }) |what|
                grave.earth(pen, at, what, which, age, seed);
            if (age < grave.throws_after) return;
            const since = age - grave.throws_after;
            grave.earth(pen, at, .thrown, which, since, seed);
            grave.loot(pen, &dug(one), which, since);
        },
        .broken => |foe| if (!foe.sinks and age >= quarters.whole_for)
            quarters.draw(pen, &foe_of(one), which, age - quarters.whole_for, seed),
        .plates => plates.draw(pen, &plates_of(one), which, age),
        .thrown => cloak.thrown(pen, &pistol_of(one), which, age, seed),
        .dropped => |how| coin.toss(pen, &toss_of(one, how), which, age),
        .gold => |moment| flip.gold(pen, spot_at(one), moment, which, age, seed),
        .earth => |moment| Stuck.earth(pen, at, moment, which, age, seed),
        .bark, .bolt, .split, .gust => {},
    }
}

// what only stands in the air, no part of it falls
fn strikes(pen: anytype, one: *const Litter.Mark, part: *const Part) void {
    const at = Glimpse.ground(one.at);
    const age = part.age;
    switch (one.what) {
        .bark => {
            const bark = bark_of(one);
            pistol_fire.smoke(pen, bark, age, one.seed);
            pistol_fire.embers(pen, bark, age, one.seed);
            pistol_fire.flame(pen, bark, age, one.seed);
        },
        .bolt => |bolt| pistol_fire.ball(pen, .{
            .level = one.level,
            .from = .{ at[0], at[1] - one.up },
            .to = .{ bolt.to[0], Glimpse.ground(bolt.to)[1] - bolt.to_up },
            .takes = bolt.takes,
            .size = bolt.size,
            .half = if (bolt.half) |half| half else null,
        }, age),
        .bite => bullet_bite.flash(pen, &lead_of(one), age, one.seed),
        .split => |x| if (age < split.life) split.draw(pen, .{
            .at = at,
            .up = one.up,
            .level = one.level,
            .big = x.big,
        }, age),
        .broken => |foe| {
            const dark: u32 = if (foe.sinks) quarters.sinks_after else quarters.whole_for;
            if (age < dark) return quarters.stands_dark(pen, &foe_of(one), age);
            if (foe.sinks) quarters.sink(pen, &foe_of(one), age - dark);
        },
        .scar, .part, .spray, .pay, .plates, .grave => {},
        .thrown, .dropped, .gold, .gust, .earth => {},
    }
}

/// what came off by itself, him or a burning foe
pub fn shed(pen: anytype, air: *const Airs.Air, which: crumbs.Which, age: u32) void {
    const at = Glimpse.ground(air.at);
    switch (air.kind) {
        .ember => Blaze.ember(pen, at, air.up, which, age, air.seed),
        .his => |kind| {
            const off: living.Off = .{ .kind = kind, .at = at, .up = air.up, .left = air.left };
            living.draw(pen, &off, which, age, air.seed);
        },
    }
}

pub fn bark_of(one: *const Litter.Mark) pistol_fire.Bark {
    const bark = &one.what.bark;
    return .{
        .level = one.level,
        .at = Glimpse.ground(one.at),
        .up = one.up,
        .degrees = bark.degrees,
        .left = bark.left,
        .size = bark.size,
    };
}

pub fn tear_of(one: *const Litter.Mark) scar.Tear {
    return .{
        .at = Glimpse.ground(one.at),
        .look = Glimpse.way_of(one.look),
        .level = one.level,
        .torn = one.what.scar,
    };
}

fn lead_of(one: *const Litter.Mark) bullet_bite.Lead {
    return .{
        .at = Glimpse.ground(one.at),
        .up = one.up,
        .look = Glimpse.way_of(one.look),
        .level = if (one.what.bite.marked) one.level else null,
    };
}

pub fn dug(one: *const Litter.Mark) grave.Dug {
    return .{ .at = Glimpse.ground(one.at), .look = Glimpse.way_of(one.look) };
}

pub fn plates_of(one: *const Litter.Mark) plates.Off {
    return .{
        .at = Glimpse.ground(one.at),
        .up = one.up,
        .way = Glimpse.way_of(one.look),
        .count = one.what.plates,
    };
}

pub fn pistol_of(one: *const Litter.Mark) cloak.Thrown {
    const pistol = &one.what.thrown;
    return .{
        .feet = Glimpse.ground(one.at),
        .way = Glimpse.way_of(one.look),
        .level = one.level,
        .hand = pistol.hand,
        .beat = pistol.beat,
    };
}

pub fn foe_of(one: *const Litter.Mark) quarters.Foe {
    const foe = &one.what.broken;
    return .{
        .body = view_mob.standing.getPtrConst(foe.mob).get(foe.dir),
        .cuts = on_foe.cuts.getPtrConst(foe.mob).getPtrConst(foe.dir),
        .at = Glimpse.ground(one.at),
        .up = one.up,
        .look = Glimpse.way_of(one.look),
    };
}

pub fn toss_of(one: *const Litter.Mark, how: flip.Drop) coin.Toss {
    return flip.dropped(spot_at(one), how, Glimpse.way_of(one.look), one.seed % 6);
}

fn spot_at(one: *const Litter.Mark) flip.Spot {
    return .{ .at = Glimpse.ground(one.at), .up = one.up };
}

pub fn spot_of(spot: Flip.Spot) flip.Spot {
    return .{ .at = Glimpse.ground(spot.at), .up = spot.up };
}

/// the coin's way from his thumb over his palm
pub fn way_of(thrown_coin: *const Flip) flip.Way {
    return .{ .thumb = spot_of(thrown_coin.thumb), .palm = spot_of(thrown_coin.palm) };
}

pub fn stuck_of(seen: *const Glimpse) Stuck {
    const blade = &seen.cutlass.blade;
    return .{
        .level = seen.level,
        .at = Glimpse.ground(blade.at),
        .up = blade.up,
        .degrees = blade.degrees,
        .left = blade.left,
        .turned = blade.turned,
    };
}

pub fn flung_of(seen: *const Glimpse) FlungBlade {
    const blade = &seen.cutlass.blade;
    const feet = [2]f64{ seen.feet[0] + seen.off[0], seen.man() };
    const across = Glimpse.ground(blade.at)[0] - feet[0];
    return .{
        .level = seen.level,
        .feet = feet,
        .stood = .{ if (blade.left) -across else across, -blade.up },
        .degrees = if (blade.left) 180 - blade.degrees else blade.degrees,
        .hand = Glimpse.wide(blade.catch_hand),
        .frames = blade.frames,
        .left = blade.left,
    };
}
