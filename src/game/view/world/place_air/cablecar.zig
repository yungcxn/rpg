//! the cable car's air: beads creep down the wet ropes and drop ahead of the cabin

const std = @import("std");
const ease = @import("engine:ease.zig");
const Rng = @import("engine:Rng.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const game_overworld = @import("../../../overworld.zig");
const Wet = @import("../../../overworld/Wet.zig");
const CableCar = @import("../../../overworld/things/CableCar.zig");
const prop = @import("../../../art/prop.zig");
const art_fx = @import("../../../art/fx.zig");
const AirMark = @import("AirMark.zig");

pub const max_sprites = 64;

const car = game_overworld.built.moving.car;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    var mark: AirMark = .{ .sorted = sorted, .room = max_sprites, .cam = cam, .view = view };
    add_drops(&mark, game.tick, .of(&game.counters));
}

const falls_in = 0.045;
/// from the upper rope to the lower one, where they hang
const lower_rope = 9;
const drop_salt = 0xd309;
// px a bead creeps down the rope, and the ticks it takes
const creep_px = 80;
const creeps_slow = 300;
// while the rope still springs
const creeps_fast = 120;
const swells = 40;
const mark_seen = mark_ticks + 90;
// px from the cabin's middle to its eave, and a little
const eave = 33;
// from the upper rope to the roof
const roof_down = 27;

/// a rope from pillar to pillar, as things/cable.zig hangs it, and its lowest point on the view
const Span = struct {
    from: CableCar.Hang,
    to: CableCar.Hang,
    sag: f32,
    low: f32,

    fn of(from: CableCar.Hang, to: CableCar.Hang) ?Span {
        const wide: f32 = @floatFromInt(to.x - from.x);
        const down: f32 = @floatFromInt(to.y - from.y);
        // a rope that runs up the land shows no lowest point
        if (@abs(down) > @abs(wide)) return null;
        const sag = @round((to.way - from.way) / CableCar.sag_way);
        const low = std.math.clamp(0.5 + down / (8 * sag), 0.15, 0.85);
        return .{ .from = from, .to = to, .sag = sag, .low = low };
    }

    fn at(span: Span, t: f32) [2]f32 {
        const wide: f32 = @floatFromInt(span.to.x - span.from.x);
        const down: f32 = @floatFromInt(span.to.y - span.from.y);
        return .{
            @as(f32, @floatFromInt(span.from.x)) + @round(wide * t),
            @as(f32, @floatFromInt(span.from.y + lower_rope)) +
                @round(down * t + 4 * span.sag * t * (1 - t)),
        };
    }

    fn ground(span: Span) f32 {
        const from: f32 = @floatFromInt(span.from.key);
        return from + @as(f32, @floatFromInt(span.to.key - span.from.key)) * span.low;
    }
};

// the ropes are wet from the sea air: beads creep down the sag to its lowest point, where one falls
// at a time. the nearer the cabin, the more the rope trembles and the sooner the next one
fn add_drops(mark: *AirMark, tick: u32, sea: Wet) void {
    for (car.hangs[0 .. car.hangs.len - 1], car.hangs[1..]) |from, to| {
        const span = Span.of(from, to) orelse continue;
        const low = span.at(span.low);
        if (!mark.sees(low[0], low[1] + 50, 170)) continue;
        const px = from.way - car.stops[0] + (to.way - from.way) * span.low;
        const clear: Clear = .of(car.leg_at(tick), px);
        var falls: Falls = .{ .clear = clear, .seed = @bitCast(from.x +% from.y) };
        while (falls.next()) |fall| add_drop(mark, span, fall, tick, sea);
    }
}

/// ticks since the cabin's roof left the rope's lowest point and until it comes under it: while it
/// is under it less than 0 both, `free` since the time before, `stands` since it stands there
const Clear = struct {
    since: f32,
    until: f32,
    free: f32,
    stands: ?f32,

    fn of(leg: CableCar.Leg, low: f32) Clear {
        const long = car.long();
        const rest: f32 = CableCar.rest_ticks;
        const px = if (leg.heads > 0) low else long - low;
        const back = long - px;
        const comes = if (px > eave) car.ticks_to(px - eave) else -rest;
        const goes_back = leg.travel + rest + car.ticks_to(back + eave);
        const goes = if (px + eave < long) car.ticks_to(px + eave) else goes_back;
        const before = leg.since + rest + leg.travel - car.ticks_to(back + eave);
        const until = comes - leg.since;
        if (until > 0) return .{ .since = before, .until = until, .free = before, .stands = null };
        const since = leg.since - goes;
        if (since >= 0) return .{
            .since = since,
            .until = leg.travel + rest + car.ticks_to(@max(0, back - eave)) - leg.since,
            .free = since,
            .stands = null,
        };
        return .{
            .since = since,
            .until = until,
            .free = before,
            .stands = if (px + eave < long) null else leg.since - leg.travel,
        };
    }
};

/// a drop that falls so many ticks from now; `right`: its bead creeps from the rope's far side
const Fall = struct {
    in: f32,
    right: bool,
    on_roof: bool = false,
    creeps: f32 = creeps_slow,
};

const Falls = struct {
    clear: Clear,
    seed: u32,
    part: enum { before, roof, after, none } = .before,
    index: u32 = 0,

    // a drop is down before the cabin comes
    const lands_in = 72;
    const quiet = 260;
    const after_most = 12;
    const roof_gap = 160;

    fn next(falls: *Falls) ?Fall {
        while (falls.part != .none) {
            const k: f32 = @floatFromInt(falls.index);
            const bits = Rng.hash(falls.index +% falls.seed, drop_salt);
            const late = @as(f32, @floatFromInt(bits >> 8 & 255)) / 255;
            falls.index += 1;
            const clear = falls.clear;
            switch (falls.part) {
                .before => {
                    const gap = @min(400, 64 + 18 * k);
                    const until = clear.until - lands_in - (64 * k + 9 * k * k) - 0.06 * gap * late;
                    if (until < -mark_seen or clear.free + until < quiet) {
                        falls.turn_to(.roof);
                    } else if (until < creeps_slow) {
                        return .{ .in = until, .right = bits & 1 == 0 };
                    }
                },
                .roof => {
                    const until = roof_gap * k + 60 + 30 * late - (clear.stands orelse creeps_slow);
                    // the last one would meet the cabin's leaving
                    const most = CableCar.rest_ticks / roof_gap;
                    if (clear.stands == null or until > creeps_slow or falls.index > most) {
                        falls.turn_to(.after);
                    } else if (until > -mark_seen) {
                        return .{ .in = until, .right = true, .on_roof = true };
                    }
                },
                .after => {
                    const until = creeps_fast + 90 * k + 14 * k * k + 30 * late - clear.since;
                    if (until > creeps_slow or falls.index > after_most) {
                        falls.turn_to(.none);
                    } else if (until > -mark_seen and (clear.until < 0 or until < clear.until)) {
                        const slow = falls.index > 4;
                        return .{
                            .in = until,
                            .right = false,
                            .creeps = if (slow) creeps_slow else creeps_fast,
                        };
                    }
                },
                .none => {},
            }
        }
        return null;
    }

    fn turn_to(falls: *Falls, part: @FieldType(Falls, "part")) void {
        falls.part = part;
        falls.index = 0;
    }
};

fn add_drop(mark: *AirMark, span: Span, fall: Fall, tick: u32, sea: Wet) void {
    const low = span.at(span.low);
    const ground = span.ground();
    const rope = span.to.way - span.from.way;
    if (fall.in > 0) {
        // it sticks and slips on its way, slower the flatter the rope
        const hitches = 7;
        if (fall.in > fall.creeps) return;
        const gone = @max(0, (fall.creeps - fall.in) / (fall.creeps - swells));
        const step = @floor(gone * hitches);
        const eased = (step + ease.smoothstep(gone * hitches - step)) / hitches;
        const left = 1 - @min(1, eased);
        const is_far = fall.right == (span.to.x > span.from.x);
        const side: f32 = if (is_far) 1 else -1;
        const at = span.at(span.low + side * creep_px * left * (0.35 + 0.65 * left) / rope);
        const row = ground + 0.6;
        const bead = [2]f32{ at[0], at[1] + 1 };
        if (fall.in > fall.creeps * 0.9) {
            return mark.put_keyed(.{ .color = .sky }, bead, row);
        }
        if (fall.in < swells) {
            const trembles: f32 = if (fall.in < 16 and @mod(fall.in, 8) < 4) 1 else 0;
            return drop(mark, .{ at[0] + trembles, at[1] + 4 }, .small, row);
        }
        mark.put_keyed(.{ .shape = .blob, .color = .sky }, .{ bead[0], bead[1] + 1 }, row);
        return mark.put_keyed(.{ .color = .snow }, bead, row);
    }
    const flown = -fall.in;
    const top = low[1] + 4;
    const cabin = car.cabin(car.away(tick));
    const lands = if (fall.on_roof)
        @as(f32, @floatFromInt(cabin.cable)) + roof_down +
            @round(@max(0, @abs(low[0] - @as(f32, @floatFromInt(cabin.x))) - 21) * 0.6)
    else
        ground;
    const lasts = @sqrt(2 * (lands - top) / falls_in);
    if (flown < lasts) {
        const down = top + falls_in * flown * flown / 2;
        const drawn: Drop = if (flown < 14) .small else .short;
        return drop(mark, .{ low[0], down }, drawn, lands + 0.6);
    }
    if (!fall.on_roof) {
        const is_dry = !sea.is_water(.{ @round(low[0]), @round(lands) });
        return struck(mark, .{ low[0], lands }, flown - lasts, is_dry);
    }
    // it bursts on the tin and runs to the eave
    const after = flown - lasts;
    const row = @as(f32, @floatFromInt(cabin.key)) + 1.25;
    if (after < 14) {
        const aside = 1 + after * 0.35;
        const up = 0.5 * after * (1 - after / 14);
        for ([_]f32{ -1, 1 }) |side| mark.put_keyed(
            .{ .color = if (side < 0) .snow else .sky },
            .{ low[0] + side * aside, lands - 1 - up },
            row,
        );
    } else if (after < 50) {
        mark.put_keyed(.{ .shape = .wide, .color = .sky }, .{ low[0], lands }, row);
    }
}

const Drop = enum(u8) { short = 9, small = 11 };

/// a drop of water, its lowest px at the spot
fn drop(mark: *AirMark, at: [2]f32, size: Drop, key: f32) void {
    mark.stamp(.{
        .cell = art_fx.poison_drop.cell(@backingInt(size)),
        .middle = .{ 8, 11 },
        .tint = .charge,
    }, at, key);
}

const mark_ticks = 190;
const crown_ticks = 5;
const wet_ticks = 45;
const dries_ticks = 130;

/// where water struck the ground so many ticks ago: a crown, then a damp spot that dries off
fn struck(mark: *AirMark, at: [2]f32, since: f32, is_dry: bool) void {
    if (since >= mark_ticks) return;
    if (is_dry) {
        const row = at[1] - 1;
        const is_wide = since < dries_ticks;
        // a flat drop's outline both ways round is a spot of 7 x 5 px
        if (is_wide) for ([_]bool{ false, true }) |flip| mark.stamp(.{
            .cell = flat_drop,
            .middle = .{ 8, 8 },
            .flip = flip,
            .paint = .pink,
        }, at, row);
        mark.stamp(.{
            .cell = small_drop,
            .middle = .{ 8, 9 },
            .paint = if (is_wide) .purple else .pink,
        }, at, row);
        if (since < wet_ticks) {
            mark.put_keyed(.{ .shape = .wide, .color = .sky }, .{ at[0] - 1, at[1] }, row);
        }
    }
    const step: usize = @intFromFloat(since / crown_ticks);
    if (step >= prop.weather.splash.len) return;
    mark.stamp(.{ .cell = prop.weather.splash[step], .middle = .{ 7, 10 } }, at, at[1]);
}

const flat_drop = art_fx.poison_drop.cell(5);
const small_drop = art_fx.poison_drop.cell(@backingInt(Drop.small));

test "the drops do not come to their cap where he sees the beach's end" {
    var buffers: Sorted.Buffers(max_sprites, 1) = .{};
    const end = car.ends[1];
    var most: usize = 0;
    for (0..6000) |i| {
        var sorted = buffers.sorted();
        var mark: AirMark = .{
            .sorted = &sorted,
            .room = max_sprites,
            .cam = .{ @floatFromInt(end.x - 60), @floatFromInt(end.y - 150) },
            .view = .{ 320, 180 },
        };
        add_drops(&mark, @intCast(i * 7), .sea_at(0));
        most = @max(most, sorted.n);
    }
    try std.testing.expect(most > 0 and most < max_sprites);
}

test "no drop falls while the cabin's roof is under it but onto the roof as it stands" {
    const hangs = car.hangs;
    const span = Span.of(hangs[hangs.len - 2], hangs[hangs.len - 1]).?;
    const long = span.to.way - span.from.way;
    const low = span.at(span.low);
    var fallen: usize = 0;
    // ten minutes, past a whole round
    for (0..36000) |i| {
        const tick: u32 = @intCast(i);
        const px = span.from.way - car.stops[0] + long * span.low;
        var falls: Falls = .{ .clear = .of(car.leg_at(tick), px), .seed = 1 };
        while (falls.next()) |fall| {
            if (fall.in > 0 or fall.in < -65 or fall.on_roof) continue;
            fallen += 1;
            const cabin = car.cabin(car.away(tick));
            try std.testing.expect(@abs(low[0] - @as(f32, @floatFromInt(cabin.x))) > 28);
        }
    }
    try std.testing.expect(fallen > 1000);
}
