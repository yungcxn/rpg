//! the lumberjack's poses by what he does, his trees as they stand and fall, what is left of him

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const game_fx_particle = @import("../../fx/particle.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Grove = @import("../../entity/Grove.zig");
const entity_mob_lumberjack = @import("../../entity/mob/lumberjack.zig");
const fight_mob_lumberjack = @import("../../system/fight/mob/lumberjack.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.lumberjack);
const LooseFrame = posed.LooseOf(.lumberjack);
const Stance = posed.Stance(.lumberjack);
const End = fight_mob_lumberjack.End;

pub const eye = [3]f32{ 16, 30, 34 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 16;
const run_ticks = 6;
const lies_low = 14;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase, .recover => .{ .pose = if (steps) .walk2 else .walk1 },
        .windup => .{ .pose = .wind, .dx = shiver },
        .lunge => .{
            .pose = if (seen.tick / run_ticks % 2 == 0) .run1 else .run2,
            .high = if (seen.tick % run_ticks >= run_ticks / 2) 1 else 0,
        },
        .open, .stagger => .{ .pose = .walk1, .dx = shiver },
        .own => switch (entity_mob_lumberjack.phase_of(mobs, i)) {
            .stuck => .{ .pose = .stuck, .dx = heave(mobs.timer[i]) },
            .saws => .{ .pose = .saw, .dx = shiver },
            .trips => .{ .pose = .trip, .high = hop(mobs.timer[i]) },
            .lies => .{ .pose = .trip, .low = lies_low, .dx = shiver },
            .stalks, .runs => .{ .pose = .walk1 },
        },
        .down => ending(End.gone(mobs, i), shiver),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

// he throws his weight back, the trunk does not let go
fn heave(timer: u16) f32 {
    return if (timer % fight_mob_lumberjack.heave_ticks < 4) 1 else 0;
}

fn hop(timer: u16) u8 {
    const share = @as(f32, @floatFromInt(timer)) / entity_mob_lumberjack.trips_ticks;
    return @intFromFloat(@round(40 * share * (1 - share)));
}

fn ending(gone: u16, shiver: f32) Stance {
    if (gone < End.lands) return .{ .pose = .bare };
    if (gone < End.cuts) return .{ .pose = .fear, .dx = shiver };
    if (gone < End.parted) return .{ .pose = .fear, .dx = 2 * shiver - 1 };
    return .{ .pose = .walk1, .loose = .legs };
}

/// what comes off him: the top of him, his saw, who sits down on the legs
pub const max_sprites = 3;

pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (mobs.state[i] != .down) return;
    const gone = End.gone(mobs, i);
    const feet = posed.feet_at(mobs, i);
    const looks_left = mobs.face[i][0] < 0;
    const way: f32 = if (looks_left) -1 else 1;
    if (mobs.timer[i] > 0) {
        const saw = End.saw(gone);
        const at = [2]f32{ feet[0] + saw.x * way, feet[1] + saw.y };
        const rattles: f32 = if (saw.up == 0) @floatFromInt(seen.tick % 2) else 0;
        // over him it turns end over end
        const spins = gone < End.lands and gone / 2 % 2 == 1;
        const frame: LooseFrame = if (saw.upright or spins) .sawup else .saw;
        const drawn = posed.loose(.lumberjack, frame, at, saw.up + rattles);
        const native = saw.away != looks_left;
        const shown = if (native) drawn else posed.mirrored(drawn, at[0]);
        sorted.add_keyed(shown, at[1] + key_bias.sword_front);
    }
    if (gone < End.parted) return;
    add_top(sorted, gone, feet, looks_left);
    if (gone >= End.down) add_bird(sorted, gone, feet, way);
}

const tops = [_]LooseFrame{ .top0, .top1, .top2, .top3, .top4 };
// the share of the way down each of them shows
const tilts = [tops.len]f32{ 0, 0.1, 0.28, 0.52, 0.8 };
// px from the legs the cab lies, away from the saw
const lies_off = 34;

fn add_top(sorted: *Sorted, gone: u16, feet: [2]f32, looks_left: bool) void {
    const lean = top_tips[@min(gone -| End.tips, top_tips.len - 1)];
    var at = [2]f32{ feet[0], feet[1] };
    const frame: LooseFrame = frame: {
        if (gone < End.down) {
            var shown = tops[0];
            for (tops, tilts) |top, tilt| if (lean >= tilt) {
                shown = top;
            };
            break :frame shown;
        }
        at = .{ feet[0] + @as(f32, if (looks_left) lies_off else -lies_off), feet[1] + 2 };
        break :frame if (gone < End.dark) .cab else .cab_off;
    };
    const drawn = posed.loose(.lumberjack, frame, at, 0);
    const shown = if (looks_left) posed.mirrored(drawn, at[0]) else drawn;
    sorted.add_keyed(shown, at[1] + key_bias.sword_front);
}

// how far it has tipped, tick by tick of so many: what is cut falls slowly, then all at once
fn tipping(comptime ticks: usize) [ticks + 1]f32 {
    var out: [ticks + 1]f32 = undefined;
    for (&out, 0..) |*lean, tick| {
        lean.* = std.math.pow(f32, @as(f32, @floatFromInt(tick)) / ticks, 2.4);
    }
    return out;
}

const top_tips = tipping(End.down - End.tips);
const tree_tips = tipping(Grove.falls_ticks - Grove.hangs_ticks);

const bird_from = [2]f32{ 118, 74 };
const seat = 21;

fn add_bird(sorted: *Sorted, gone: u16, feet: [2]f32, way: f32) void {
    const share = @min(1, @as(f32, @floatFromInt(gone - End.down)) / (End.sits - End.down));
    const left = (1 - share) * (1 - share);
    const at = [2]f32{ feet[0] + way * bird_from[0] * (1 - share), feet[1] + 1 };
    const high = seat + (bird_from[1] - seat) * left;
    const flaps = share < 1 and gone / 2 % 2 == 0;
    const drawn = posed.loose(.lumberjack, if (flaps) .birdup else .bird, at, high);
    sorted.add_keyed(if (way < 0) posed.mirrored(drawn, at[0]) else drawn, at[1] + 6);
}

/// a stump and what falls off it, or a trunk and the cut in it
pub const max_trees = Grove.max * (2 + 2 * cut_wide);
const cut_wide = 11;
const cut_high = fight_mob_lumberjack.cut_high;

const Falls = struct { side: [5]LooseFrame, up: [4]LooseFrame, down: [4]LooseFrame };
const Tree = struct { stands: LooseFrame, stump: LooseFrame, falls: Falls, trunk: [2]i8 };
const looks = std.EnumArray(Grove.Kind, Tree).init(.{
    .pine = tree("pine", .{ -4, 4 }),
    .apple = tree("apple", .{ -5, 5 }),
    .birch = tree("birch", .{ -2, 3 }),
});

fn tree(comptime name: []const u8, trunk: [2]i8) Tree {
    return .{
        .stands = @field(LooseFrame, name),
        .stump = @field(LooseFrame, name ++ "_stump"),
        .falls = .{
            .side = frames(name ++ "_side", 5),
            .up = frames(name ++ "_up", 4),
            .down = frames(name ++ "_down", 4),
        },
        .trunk = trunk,
    };
}

fn frames(comptime name: []const u8, comptime n: usize) [n]LooseFrame {
    var out: [n]LooseFrame = undefined;
    for (&out, "12345"[0..n]) |*frame, digit| {
        frame.* = @field(LooseFrame, name ++ [_]u8{digit});
    }
    return out;
}

// the share of a fall each frame shows, the last ones of them where a fall has fewer
const leans = [_]f32{ 0.08, 0.26, 0.5, 0.78, 0.98 };

// the frame of a fall so many ticks old; null: it only hangs there yet
fn fallen(shown: []const LooseFrame, age: u16) ?LooseFrame {
    const lean = tree_tips[@min(age -| Grove.hangs_ticks, tree_tips.len - 1)];
    var out: ?LooseFrame = null;
    for (shown, leans[leans.len - shown.len ..]) |frame, from| if (lean >= from) {
        out = frame;
    };
    return out;
}

const blinks_from = 14;

pub fn add_trees(
    sorted: *Sorted,
    grove: *const Grove,
    tick: u32,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (0..grove.n) |k| {
        const at = fixed.px_float(grove.feet(k));
        if (!cull.near(at[0], at[1], layout.cast_reach[1], cam, view)) continue;
        const look = looks.get(grove.kind[k]);
        switch (grove.state[k]) {
            .stands => add_standing(sorted, grove, k, look, tick, at),
            .falls => add_falling(sorted, grove, k, look, tick, at),
            .stump => sorted.add_keyed(posed.loose(.lumberjack, look.stump, at, 0), at[1]),
        }
    }
}

fn add_standing(
    sorted: *Sorted,
    grove: *const Grove,
    k: usize,
    look: Tree,
    tick: u32,
    at: [2]f32,
) void {
    const trembles = grove.shake[k] > 0 and tick / 2 % 2 == 0;
    const x = at[0] + @as(f32, if (trembles) 1 else 0);
    const key = at[1] + key_bias.sword_front;
    sorted.add_keyed(posed.loose(.lumberjack, look.stands, .{ x, at[1] }, 0), key);
    const wide: i32 = look.trunk[1] - look.trunk[0] + 1;
    const in = @divTrunc(wide * grove.cut[k], Grove.through);
    const first: i32 = switch (grove.way[k]) {
        .right => look.trunk[0],
        .left => look.trunk[1] - in + 1,
        .up, .down => look.trunk[0] + @divTrunc(wide - in, 2),
    };
    for (0..@intCast(in)) |step| {
        const dot_x = x + @as(f32, @floatFromInt(first + @as(i32, @intCast(step))));
        add_dot(sorted, .ink, .{ dot_x, at[1] - cut_high }, key + key_bias.lit);
        add_dot(sorted, .sand, .{ dot_x, at[1] - cut_high + 1 }, key + key_bias.lit);
    }
}

fn add_dot(sorted: *Sorted, color: palette.Color, at: [2]f32, key: f32) void {
    const origin = game_fx_particle.origin;
    const dot = game_fx_particle.shape_cell(.dot, color, false);
    const drawn = cell.sprite(@round(at[0]) - origin[0], @round(at[1]) - origin[1], dot, 1, 1);
    sorted.add_keyed(cell.flat(drawn), key);
}

fn add_falling(
    sorted: *Sorted,
    grove: *const Grove,
    k: usize,
    look: Tree,
    tick: u32,
    at: [2]f32,
) void {
    const age = grove.age[k];
    const way = grove.way[k];
    const shown = switch (way) {
        .left, .right => fallen(&look.falls.side, age),
        .up => fallen(&look.falls.up, age),
        .down => fallen(&look.falls.down, age),
    } orelse return add_standing(sorted, grove, k, look, tick, at);
    sorted.add_keyed(posed.loose(.lumberjack, look.stump, at, 0), at[1]);
    const left = Grove.falls_ticks + Grove.lies_ticks - age;
    if (left < blinks_from and tick / 2 % 2 == 0) return;
    const drawn = posed.loose(.lumberjack, shown, at, 0);
    const key = at[1] + @as(f32, if (way == .up) -key_bias.shot else key_bias.shot);
    sorted.add_keyed(if (way == .right) posed.mirrored(drawn, at[0]) else drawn, key);
}

test "a fall shows its frames in order, the last as it comes down, whichever way" {
    const t = std.testing;
    for (std.enums.values(Grove.Kind)) |kind| {
        const falls = looks.get(kind).falls;
        inline for (.{ &falls.side, &falls.up, &falls.down }) |shown| {
            var next: usize = 0;
            for (0..Grove.falls_ticks + 1) |age| {
                const frame = fallen(shown, @intCast(age)) orelse {
                    try t.expectEqual(0, next);
                    continue;
                };
                while (next < shown.len and shown[next] != frame) next += 1;
                try t.expect(next < shown.len);
            }
            try t.expectEqual(shown.len - 1, next);
            try t.expectEqual(null, fallen(shown, Grove.hangs_ticks));
        }
    }
}
