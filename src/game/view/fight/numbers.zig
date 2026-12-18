//! the hit numbers (fx/Numbers.zig) as digits: odometer, stretch and shrapnel, in closed form

const std = @import("std");
const FxNumbers = @import("../../fx/Numbers.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const fx_particle = @import("../../fx/particle.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_base_digits = @import("../../art/base/digits.zig");
const key_bias = @import("../key_bias.zig");
const mob = @import("../mob.zig");
const fatigue = @import("fatigue.zig");
const palette = @import("palette");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

const Face = art_base_digits.Face;

// the amounts a number grows at: middle from `middle_at`, large and gold from `large_at`
const middle_at = 25;
const large_at = 60;
// a blow chain's counter: its bottom this far over the plate's middle; a status chain's left
// edge this far right of it, each source a row lower than the last
const counter_lift_px = 9;
const status_dx = 6;
const status_row_px = 8;
const roll_ticks = 3;
const overshoot_ticks = 3;
const overshoot_px = 2;
const blink_ticks = 8;
const gravity = 0.14;
// the odometer's digits pop off this many ticks apart, this fast up and sideways
const eject_gap_ticks = 3;
const eject_rise = 1.3;
const eject_spread = 0.35;
// shrapnel: a pop's digits leave the middle rising, bounce once, then lie
const pop_rise = 1.3;
const pop_speed = 0.9;
const pop_speed_step = 0.03;
const pop_bounce = 0.9;
const fan_turn = 0.7;
const fan_reach = 0.45;
// the ground runs at half the speed up and down the screen as across it (the top down tilt)
const ground_tilt = 0.5;
const drip_every = 6;
const drip_ticks = 12;
const drip_feeding = 18;
const max_digits = 5;

pub const max_sprites = 2 * max_digits * (FxNumbers.max_chains + FxNumbers.max_pops) +
    2 * FxNumbers.max_chains;

pub fn add(
    sorted: *EngineSorted,
    mob_table: *const EntityMobs,
    numbers: *const FxNumbers,
    tick: u32,
) void {
    var status_row: [256]u8 = @splat(0);
    // FIXME perf: a by value loop operand: copies 576 B every frame (asm: mov edx,0x240; call
    //   memcpy), and the pops loop below another 576 B; view/fight/boulderhead.zig copies its 384 B
    //   spikes every frame even with no spike; fx Numbers.step walks 24 chains and 24 pops twice a
    //   tick
    //   fix: `for (&numbers.chains) |*chain|`, `for (&numbers.pops, 0..) |*pop, slot|`, `for
    //   (&boulder.spikes.items) |*spike|`; one walk in Numbers.step
    //   gain: ~1.5 KB a frame, ~55 ns; ~30-50 ns a tick
    for (numbers.chains) |chain| {
        if (chain.mob == FxNumbers.no_mob) continue;
        var row: u8 = 0;
        if (chain.source != .blow) {
            row = status_row[chain.mob];
            status_row[chain.mob] += 1;
        }
        switch (chain.style) {
            .odometer => odometer(sorted, mob_table, chain, row),
            .stretch => stretch(sorted, mob_table, chain, row),
            .shrapnel => pool(sorted, mob_table, chain, tick),
        }
    }
    for (numbers.pops, 0..) |pop, slot| {
        if (pop.age < FxNumbers.pop_ticks) shrapnel(sorted, pop, slot);
    }
}

fn face_of(amount: u16) Face {
    if (amount < middle_at) return .small;
    if (amount < large_at) return .middle;
    return .large;
}

fn color_of(source: FxNumbers.Source, amount: u16) palette.Color {
    return switch (source) {
        .blow => if (amount >= large_at) .sand else .snow,
        .burn => .orange,
        .poison => .lime,
        .zap => .sky,
        .gunk => .rust,
    };
}

fn shown(age: u16, life: u16) bool {
    return age + blink_ticks < life or age / 4 % 2 == 0;
}

// the digits of `amount` most significant first, how many
fn digits_of(amount: u16, out: *[max_digits]u8) usize {
    var n: usize = 0;
    var rest = amount;
    while (true) {
        out[max_digits - 1 - n] = @intCast(rest % 10);
        n += 1;
        rest /= 10;
        if (rest == 0) break;
    }
    std.mem.copyForwards(u8, out[0..n], out[max_digits - n ..]);
    return n;
}

fn px(count: anytype) f32 {
    return @floatFromInt(count);
}

fn advance(face: Face) f32 {
    return @floatFromInt(art_base_digits.shape(face).w + 1);
}

fn width(face: Face, n: usize) f32 {
    return advance(face) * @as(f32, @floatFromInt(n)) - 1;
}

/// one digit `height` px tall, its top left px at `at`: the ink outline, then the glyph
fn digit(
    sorted: *EngineSorted,
    face: Face,
    height: u8,
    d: u8,
    at: [2]f32,
    color: palette.Color,
    key: f32,
) void {
    const tile = art_base_digits.tile(face, height, d);
    const x = @round(at[0]) - 1;
    const y = @round(at[1]) - 1;
    for ([2]u16{ 1, 0 }, [2]palette.Color{ .ink, color }) |dx, tint| {
        const cell = engine_sheet_cell.at(@intCast(tile[0] + dx), @intCast(tile[1]));
        var sprite = mob.hud(engine_sheet_cell.sprite(x, y, cell, 1, 1));
        var size: engine_shader_layout.Size = @bitCast(sprite.size);
        size.tint = @backingInt(tint);
        sprite.size = @bitCast(size);
        sorted.add_keyed(sprite, key);
    }
}

/// a number centred on `x`, its bottom row at `bottom`
fn number(
    sorted: *EngineSorted,
    face: Face,
    height: u8,
    amount: u16,
    x: f32,
    bottom: f32,
    color: palette.Color,
    key: f32,
) void {
    var ds: [max_digits]u8 = undefined;
    const n = digits_of(amount, &ds);
    const left = @round(x - width(face, n) / 2);
    for (ds[0..n], 0..) |d, k| {
        const x_k = left + advance(face) * px(k);
        digit(sorted, face, height, d, .{ x_k, bottom - px(height) + 1 }, color, key);
    }
}

// where a chain's number stands over its mob: a blow chain's middle bottom, a status chain's
// left bottom
fn spot(mob_table: *const EntityMobs, chain: FxNumbers.Chain, row: u8) [2]f32 {
    const plate = fatigue.middle(mob_table, chain.mob);
    const still: @Vector(2, f32) = .{ 0, 0 };
    const shift = if (chain.ended()) chain.at - mob_table.middle(chain.mob) else still;
    const over = plate[1] - counter_lift_px + shift[1];
    if (chain.source == .blow) return .{ plate[0] + shift[0], over };
    const down: f32 = @floatFromInt(@as(u16, row) * status_row_px);
    return .{ plate[0] + status_dx + shift[0], plate[1] + down + shift[1] };
}

fn ground(mob_table: *const EntityMobs, chain: FxNumbers.Chain) f32 {
    return chain.at[1] + mob_table.row(chain.mob).feet_dy;
}

fn key_of(y: f32) f32 {
    return y + key_bias.overhead;
}

// a drum counter: changed digits roll (the old squashes up, the new grows from below); the
// chain over, the digits pop off one by one and fall to the ground
fn odometer(
    sorted: *EngineSorted,
    mob_table: *const EntityMobs,
    chain: FxNumbers.Chain,
    row: u8,
) void {
    const face = face_of(chain.total);
    const s = art_base_digits.shape(face);
    const color = color_of(chain.source, chain.total);
    var ds: [max_digits]u8 = undefined;
    var olds: [max_digits]u8 = undefined;
    const n = digits_of(chain.total, &ds);
    const old_n = digits_of(chain.was, &olds);
    const at = spot(mob_table, chain, row);
    const centred = chain.source == .blow;
    const left = if (centred) @round(at[0] - width(face, n) / 2) else at[0];
    const top = at[1] - @as(f32, @floatFromInt(s.h)) + 1;
    const key = key_of(at[1]);
    const squashed = for (s.heights, 1..) |_, next| {
        if (s.heights[next] == s.h) break s.heights[next - 1];
    } else unreachable;
    for (ds[0..n], 0..) |d, k| {
        const x = left + advance(face) * @as(f32, @floatFromInt(k));
        if (chain.ended()) {
            const side = @as(f32, @floatFromInt(k)) - @as(f32, @floatFromInt(n - 1)) / 2;
            const floor = ground(mob_table, chain);
            eject(sorted, face, d, .{ x, top }, k, side, chain, floor, color);
            continue;
        }
        const old_k = @as(isize, @intCast(k)) - @as(isize, @intCast(n - old_n));
        const old: ?u8 = if (chain.was == 0 or old_k < 0) null else olds[@intCast(old_k)];
        const rolling = chain.since + @intFromBool(old == null) < roll_ticks and old != d;
        if (!rolling) {
            digit(sorted, face, s.h, d, .{ x, top }, color, key);
            continue;
        }
        const bottom_of_new = top + px(s.h);
        // a digit with none before it on the drum grows at once
        const phase = if (old == null) chain.since + 1 else chain.since;
        switch (phase) {
            0 => digit(sorted, face, squashed, old.?, .{ x, top }, color, key),
            1 => {
                if (old) |o| digit(sorted, face, 1, o, .{ x, top }, color, key);
                digit(sorted, face, 1, d, .{ x, bottom_of_new - 1 }, color, key);
            },
            else => {
                const rising = bottom_of_new - px(squashed);
                digit(sorted, face, squashed, d, .{ x, rising }, color, key);
            },
        }
    }
}

fn eject(
    sorted: *EngineSorted,
    face: Face,
    d: u8,
    from: [2]f32,
    k: usize,
    side: f32,
    chain: FxNumbers.Chain,
    floor: f32,
    color: palette.Color,
) void {
    const s = art_base_digits.shape(face);
    const start: u16 = @intCast(eject_gap_ticks * k);
    const end_age = chain.end_age();
    const key = key_of(floor);
    if (end_age < start) return digit(sorted, face, s.h, d, from, color, key);
    const age = end_age - start;
    if (!shown(age, FxNumbers.end_ticks - start)) return;
    const a: f32 = @floatFromInt(age);
    const lowest = floor - @as(f32, @floatFromInt(s.h)) + 1;
    const y = @min(from[1] - eject_rise * a + gravity * a * a / 2, lowest);
    const drop = lowest - from[1];
    const fall_ticks = (eject_rise + @sqrt(eject_rise * eject_rise + 2 * gravity * drop)) / gravity;
    const x = from[0] + side * eject_spread * @min(a, fall_ticks);
    digit(sorted, face, s.h, d, .{ x, y }, color, key);
}

fn stretch_height(chain: FxNumbers.Chain) u8 {
    const base: u8 = switch (face_of(chain.total)) {
        .small => 5,
        .middle => 7,
        .large => 9,
    };
    const fresh = chain.source == .blow and chain.since < overshoot_ticks;
    return if (fresh) base + overshoot_px else base;
}

// one number of narrow digits whose height grows with the total, up only; the chain over, it
// squashes back step by step and drops to the ground
fn stretch(
    sorted: *EngineSorted,
    mob_table: *const EntityMobs,
    chain: FxNumbers.Chain,
    row: u8,
) void {
    const color = color_of(chain.source, chain.total);
    const at = spot(mob_table, chain, row);
    var ds: [max_digits]u8 = undefined;
    const n = digits_of(chain.total, &ds);
    const x = if (chain.source == .blow) at[0] else at[0] + width(.small, n) / 2;
    if (!chain.ended()) {
        const height = stretch_height(chain);
        return number(sorted, .small, height, chain.total, x, at[1], color, key_of(at[1]));
    }
    const age = chain.end_age();
    if (!shown(age, FxNumbers.end_ticks)) return;
    const steps: u16 = (stretch_height(chain) - 5) / 2;
    const height: u8 = @intCast(stretch_height(chain) - 2 * @min(age / 2, steps));
    const falling: f32 = @floatFromInt(age -| 2 * steps);
    const floor = ground(mob_table, chain);
    const bottom = @min(at[1] + gravity * falling * falling / 2, floor);
    number(sorted, .small, height, chain.total, x, bottom, color, key_of(floor));
}

// the status ticks of a shrapnel mob: drops fall from its middle to its feet while they come,
// their total lies at the feet; the chain over, it blinks out
fn pool(
    sorted: *EngineSorted,
    mob_table: *const EntityMobs,
    chain: FxNumbers.Chain,
    tick: u32,
) void {
    const color = color_of(chain.source, chain.total);
    const middle = if (chain.ended()) chain.at else mob_table.middle(chain.mob);
    const foot = middle[1] + mob_table.row(chain.mob).feet_dy;
    const key = key_of(foot);
    if (chain.ended()) {
        const age = chain.end_age();
        if (age >= FxNumbers.end_ticks / 2 or !shown(age, FxNumbers.end_ticks / 2)) return;
    }
    const face = face_of(chain.total);
    const s = art_base_digits.shape(face);
    number(sorted, face, s.h, chain.total, middle[0], foot + 2 + px(s.h), color, key);
    if (chain.since >= drip_feeding) return;
    const drop = fx_particle.shape_cell(.dot, color, true);
    for (0..2) |k| {
        const age: f32 = @floatFromInt((tick + drip_every * k) % (2 * drip_every));
        if (age >= drip_ticks) continue;
        const wobble: f32 = @floatFromInt((tick / drip_every + k * 5 + chain.mob) % 7);
        const fall = (foot - middle[1]) * (age / drip_ticks) * (age / drip_ticks);
        const x = @round(middle[0] + wobble - 3) - fx_particle.origin[0];
        const y = @round(middle[1] + fall) - fx_particle.origin[1];
        sorted.add_keyed(mob.hud(engine_sheet_cell.sprite(x, y, drop, 1, 1)), key);
    }
}

// a blow's digits fly off from the middle along the push, land at the feet, bounce once and lie;
// the pops fan out by slot (turned left or right, three reaches) so a chain's never land as one
fn shrapnel(sorted: *EngineSorted, pop: FxNumbers.Pop, slot: usize) void {
    if (!shown(pop.age, FxNumbers.pop_ticks)) return;
    const face = face_of(pop.amount);
    const s = art_base_digits.shape(face);
    const color = color_of(pop.source, pop.amount);
    var ds: [max_digits]u8 = undefined;
    const n = digits_of(pop.amount, &ds);
    const a: f32 = @floatFromInt(pop.age);
    const z0 = pop.foot_dy;
    const land = (pop_rise + @sqrt(pop_rise * pop_rise + 2 * gravity * z0)) / gravity;
    const hop = 2 * pop_bounce / gravity;
    const flying = z0 + pop_rise * a - gravity * a * a / 2;
    const after = a - land;
    const hopping = pop_bounce * after - gravity * after * after / 2;
    const z = if (a < land) flying else @max(hopping, 0);
    const floor = pop.at[1] + pop.foot_dy;
    const left = pop.at[0] - width(face, n) / 2;
    const turn: f32 = if (slot % 2 == 0) fan_turn else -fan_turn;
    const reach = 1 + fan_reach * px(slot % 3);
    const away = @Vector(2, f32){
        (pop.away[0] * @cos(turn) - pop.away[1] * @sin(turn)) * reach,
        (pop.away[0] * @sin(turn) + pop.away[1] * @cos(turn)) * reach,
    };
    for (ds[0..n], 0..) |d, k| {
        const speed = pop_speed + pop_speed_step * @as(f32, @floatFromInt(k));
        const run = speed * @min(a, land) + speed / 2 * std.math.clamp(a - land, 0, hop);
        const gx = left + advance(face) * px(k) + away[0] * run;
        const gy = floor + away[1] * run * ground_tilt;
        digit(sorted, face, s.h, d, .{ gx, gy - z - px(s.h) }, color, key_of(gy));
    }
}

test "digits of a number most significant first; faces and colours by the amount" {
    const t = std.testing;
    var ds: [max_digits]u8 = undefined;
    try t.expectEqual(3, digits_of(407, &ds));
    try t.expectEqualSlices(u8, &.{ 4, 0, 7 }, ds[0..3]);
    try t.expectEqual(1, digits_of(0, &ds));
    try t.expectEqual(5, digits_of(65535, &ds));
    try t.expectEqual(Face.small, face_of(24));
    try t.expectEqual(Face.large, face_of(60));
    try t.expectEqual(palette.Color.sand, color_of(.blow, 60));
    try t.expectEqual(palette.Color.orange, color_of(.burn, 600));
}

test "each style draws two sprites a digit; ends fall to the ground and are gone at the last" {
    const t = std.testing;
    var mob_table = EntityMobs.init(&.{ .{ 64, 64 }, .{ 128, 64 } }, &.{ .crab, .crab });
    var numbers: FxNumbers = .{};
    var buffers: EngineSorted.Buffers(max_sprites, 0) = .{};
    var sorted = buffers.sorted();
    const at = mob_table.middle(0);
    for (std.enums.values(FxNumbers.Style)) |style| {
        numbers = .{};
        numbers.add(0, style, .blow, 120, at, .{ -1, 0 }, 8);
        numbers.add(0, style, .burn, 7, at, .{ 0, 0 }, 8);
        sorted.n = 0;
        add(&sorted, &mob_table, &numbers, 0);
        try t.expect(sorted.n >= 2 * (3 + 1));
        for (0..FxNumbers.chain_ticks + FxNumbers.end_ticks) |_| numbers.step();
        sorted.n = 0;
        add(&sorted, &mob_table, &numbers, 0);
        try t.expectEqual(0, sorted.n);
    }
}

test "an ejected digit never sinks under the ground" {
    var mob_table = EntityMobs.init(&.{.{ 64, 64 }}, &.{.crab});
    var numbers: FxNumbers = .{};
    var buffers: EngineSorted.Buffers(max_sprites, 0) = .{};
    var sorted = buffers.sorted();
    numbers.add(0, .odometer, .blow, 9, mob_table.middle(0), .{ 0, 0 }, 8);
    numbers.end_mob(0, mob_table.middle(0));
    const floor = mob_table.foot_y(0);
    for (0..FxNumbers.end_ticks) |_| {
        sorted.n = 0;
        add(&sorted, &mob_table, &numbers, 0);
        for (sorted.items[0..sorted.n]) |item| try std.testing.expect(item.s.y + 5 <= floor);
        numbers.step();
    }
}
