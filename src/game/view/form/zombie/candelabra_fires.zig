//! what burns off the candelabra: grass alight, fires that go up, lumps of wax, the heavy's burst

const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Wet = @import("../../../overworld/Wet.zig");
const Candelabra = @import("../../../system/weapon/Candelabra.zig");
const number = @import("../../../art/base/number.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const lampstand_px = @import("../../../art/form/zombie/lampstand_px.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const Layer = @import("../../fight/Layer.zig");
const dug = @import("dug.zig");
const laid = @import("laid.zig");

// the rule: fireground of agent/workfiles/art/zombie/rot.py, clump of stander.py, drop and pillar
// of candlelights.py
const Tables = zombie_pack.Tables;
const Fx = Candelabra.Blazes.Fx;
const Lump = Candelabra.Lumps.Lump;

pub const max_sprites = 2200;
pub const max_ground = 120;

/// black grass and cold wax: it stays when he holds something else
pub fn add_marks(sorted: *Sorted, run: *const Candelabra) void {
    for (&run.fires.beds) |*bed| {
        add_flat(sorted, bed.ground() orelse continue, bed.at);
    }
    for (&run.lumps.all) |*lump| {
        if (lump.doing != .cold) continue;
        const crust = Fx.strip(.crust, lump.level, .right);
        add_flat(sorted, &Tables.frames[crust.first], .{ @round(lump.at[0]), @round(lump.at[1]) });
    }
}

fn add_flat(sorted: *Sorted, frame: *const Tables.Frame, at: [2]f32) void {
    for (Tables.pieces(frame)) |piece| dug.lay(sorted, piece, at, false);
}

const over_grass = 0.5;
const over_foe = 5.4;

pub fn add(sorted: *Sorted, run: *const Candelabra, wet: Wet, cam: [2]f32, tick: u64) void {
    var layer: Layer = undefined;
    for (&run.fires.beds) |*bed| add_bed(sorted, &layer, bed, wet, cam);
    for (&run.fires.pillars) |*pillar| {
        const frame = pillar.frame() orelse continue;
        add_burning(sorted, frame, pillar.at, pillar.at[1] + over_grass);
    }
    const now: u32 = @truncate(tick / 2);
    for (&run.lumps.all, 0..) |*lump, nth| {
        if (!is_seen(.{ lump.at[0], lump.at[1] }, cam)) continue;
        if (lump.doing == .drops) add_drop(sorted, &layer, lump, cam);
        if (lump.burns()) add_lump(sorted, &layer, lump, cam, now, @intCast(nth));
    }
    const bang = if (run.bang) |*own| own else return;
    const before = 8;
    const at = [2]f32{ @round(bang.at[0]), @round(bang.at[1]) };
    add_burning(sorted, bang.frame() orelse return, at, at[1] + before);
}

// a fire is no thing the sun throws a shade of
fn add_burning(sorted: *Sorted, frame: *const Tables.Frame, at: [2]f32, key: f32) void {
    for (Tables.pieces(frame)) |piece| {
        const drawn = player_form_zombie.placed_piece(piece, at, false);
        sorted.add_keyed(cell.flat(cell.unlit(drawn)), key);
    }
}

// no fire of it is taller or wider
const tallest = 64;

fn is_seen(at: [2]f32, cam: [2]f32) bool {
    const view = [2]f32{ layout.max_art[0], layout.max_art[1] };
    return cull.near(at[0], at[1], tallest, cam, view);
}

fn add_bed(
    sorted: *Sorted,
    layer: *Layer,
    bed: *const Candelabra.Blazes.Bed,
    wet: Wet,
    cam: [2]f32,
) void {
    if (!bed.live() or !is_seen(bed.at, cam)) return;
    for (0..bed.flames) |nth| {
        const own = bed.flame(nth) orelse continue;
        const at = [2]f64{
            number.half_even(bed.at[0] + own.off[0]),
            number.half_even(bed.at[1] + own.off[1]),
        };
        // the bed reaches over the bank
        if (wet.is_seen_water(.{ @intFromFloat(at[0]), @intFromFloat(at[1]) })) continue;
        var shape: ZombieShape = undefined;
        shape.clear();
        lampstand_px.draw_tongue(&shape, .{
            .high = own.high,
            .wide = own.wide,
            .leans = -0.1,
            .frame = own.frame,
            .seed = @intCast(nth),
            .tones = &lampstand_px.hot_tones[bed.level - 1],
        }, .{ 0, 0 });
        shape.outline(.ink);
        laid.put(sorted, layer, cam, &shape, at, at[1] + over_grass, true);
    }
}

// where it is seen: `up` px higher than its place on the ground
fn aloft(lump: *const Lump, up: f64) [2]f64 {
    return .{ number.half_even(lump.at[0]), number.half_even(lump.at[1] - lump.at[2] - up) };
}

fn add_lump(
    sorted: *Sorted,
    layer: *Layer,
    lump: *const Lump,
    cam: [2]f32,
    now: u32,
    nth: u8,
) void {
    const size = lump.flame();
    var shape: ZombieShape = undefined;
    shape.clear();
    lampstand_px.draw_tongue(&shape, .{
        .high = 9 * size,
        .wide = 2.3 * @sqrt(size),
        .leans = -0.1,
        .frame = now + nth,
        .seed = nth,
        .tones = &lampstand_px.hot_tones[lump.level - 1],
    }, .{ 0, 0 });
    shape.outline(.ink);
    const key = lump.at[1] + over_foe;
    laid.put(sorted, layer, cam, &shape, aloft(lump, 1), key, true);

    const move: Fx.Move = switch (lump.shape) {
        0 => .lump0,
        1 => .lump1,
        2, 3 => .lump2,
    };
    const at = aloft(lump, 0);
    const strip = Fx.strip(move, lump.level, .right);
    for (Tables.pieces(&Tables.frames[strip.first])) |piece| {
        const place = [2]f32{ @floatCast(at[0]), @floatCast(at[1]) };
        const drawn = player_form_zombie.placed_piece(piece, place, false);
        sorted.add_keyed(cell.flat(drawn), key + 0.1);
    }
}

// on its way ahead: what burns of it is drawn out behind it
fn add_drop(sorted: *Sorted, layer: *Layer, lump: *const Lump, cam: [2]f32) void {
    const long = 12;
    const frame_ticks = 2;
    const lags = 1.6 * frame_ticks;
    const goes = lump.goes();
    const hot = &lampstand_px.hot_tones[lump.level - 1];
    var shape: ZombieShape = undefined;
    shape.clear();
    for (0..long) |nth| {
        const share = @as(f64, @floatFromInt(nth)) / long;
        const cooled = if (share < 0.6) hot[1] else hot[2];
        const color = if (share < 0.25) hot[0] else cooled;
        const half: i32 = @intCast(number.count_of(2.6 * (1 - share)));
        var aside = -half;
        while (aside <= half) : (aside += 1) shape.put_at(
            -goes[0] * share * lags,
            number.half_even(-goes[1] * share * lags) + @as(f64, @floatFromInt(aside)),
            color,
        );
    }
    lampstand_px.draw_drop(&shape, lump.level, 2.35, 1);
    shape.outline(.ink);
    laid.put(sorted, layer, cam, &shape, aloft(lump, 1), lump.at[1] + over_grass, true);
}

/// the ground round what burns by night: fires that lie together share a light
pub fn lights(
    run: *const Candelabra,
    color: u32,
    cam: [2]f32,
    view: [2]f32,
    out: []layout.Light,
) usize {
    const most = 9;
    const apart = 20;
    const room = out[0..@min(most, out.len)];
    var n: usize = 0;
    if (run.bang) |*bang| if (bang.frame() != null and room.len > 0) {
        const opens: f32 = @floatFromInt(@min(bang.ticks, 6));
        room[0] = .{ .x = bang.at[0], .y = bang.at[1], .radius = 40 + 4 * opens, .color = color };
        n = 1;
    };
    beds: for (&run.fires.beds) |*bed| {
        if (!bed.live()) continue;
        const age: f32 = @floatFromInt(bed.age);
        const left: f32 = @floatFromInt(bed.life - bed.age);
        const burns = @min(1, age / 8, left / 40);
        const radius = (12 + bed.radius * 1.3) * burns;
        if (radius < 4 or !cull.near(bed.at[0], bed.at[1], radius, cam, view)) continue;
        for (room[0..n]) |*own| {
            const off = [2]f32{ own.x - bed.at[0], (own.y - bed.at[1]) * 2 };
            if (off[0] * off[0] + off[1] * off[1] > apart * apart) continue;
            own.radius = @max(own.radius, radius);
            continue :beds;
        }
        if (n == room.len) break;
        room[n] = .{
            .x = bed.at[0],
            .y = bed.at[1],
            .radius = radius,
            .color = color,
            .height = 8,
        };
        n += 1;
    }
    return n;
}
