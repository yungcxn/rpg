//! the cursed swordsman's poses, his blade by its hunger a layer over them, its sweep, his end

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const entity_mob_cursed = @import("../../entity/mob/cursed.zig");
const fight_mob_cursed = @import("../../system/fight/mob/cursed.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.cursed);
const LooseFrame = posed.LooseOf(.cursed);
const Stance = posed.Stance(.cursed);
const End = fight_mob_cursed.End;
const levels = entity_mob_cursed.levels;
const reds = entity_mob_cursed.thirst + 1;

pub const eye = [3]f32{ 16, 30, 34 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1_1, .walk2_1 };

const step_ticks = 14;

const Act = enum {
    walk1,
    walk2,
    wind,
    cut,
    far,
    turn,
    knees,
    eaten,
    pale,
    husk,
};

// a level's frames, by what he does
const bodies = blk: {
    @setEvalBranchQuota(100_000);
    var out: [levels]std.EnumArray(Act, Pose) = undefined;
    for (&out, 1..) |*level, k| for (std.enums.values(Act)) |act|
        level.set(act, @field(Pose, std.fmt.comptimePrint("{t}_{d}", .{ act, k })));
    break :blk out;
};

// the few ways the blade is ever held, its guard at the hand, then as it is out of his hands with
// its grip; a level's frames by how much is red
const Hold = enum { low, back, out, down, up, stuck, flat, slant, rise, lift };
const blades = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: [levels]std.EnumArray(Hold, [reds]LooseFrame) = undefined;
    for (&out, 1..) |*level, k| for (std.enums.values(Hold)) |hold| {
        var row: [reds]LooseFrame = undefined;
        for (&row, 0..) |*frame, red| frame.* = steel_of(hold, k, red);
        level.set(hold, row);
    };
    break :blk out;
};

// through him on his knees, the red running out of it: facing right, down, up
const pierced = blk: {
    @setEvalBranchQuota(100_000);
    var out: [levels][reds][3]LooseFrame = undefined;
    for (&out, 1..) |*level, k| for (level, 0..) |*row, red| for (row, "rdu") |*frame, way| {
        frame.* = @field(LooseFrame, std.fmt.comptimePrint("in_{d}_{d}_{c}", .{ k, red, way }));
    };
    break :blk out;
};

// a red he never holds it so with takes the nearest there is
fn steel_of(comptime hold: Hold, comptime level: usize, comptime red: usize) LooseFrame {
    for (0..reds) |off| for ([_]usize{ red -| off, red + off }) |near| {
        const name = std.fmt.comptimePrint("{t}_{d}_{d}", .{ hold, level, near });
        if (@hasField(LooseFrame, name)) return @field(LooseFrame, name);
    };
    @compileError("no blade held " ++ @tagName(hold));
}

// how a pose holds it: px the hand is ahead of his feet (right of them, seen from before or
// behind) and over them
const Grip = struct { hold: Hold, mirror: bool = false, x: i8, up: i8 };
const Grips = std.EnumArray(Act, ?[3]Grip);
// facing right, down, up; on his knees it is through him (pierced)
const grips = Grips.init(.{
    .walk1 = .{
        .{ .hold = .low, .x = -9, .up = 14 },
        .{ .hold = .low, .x = -13, .up = 14 },
        .{ .hold = .low, .mirror = true, .x = 13, .up = 14 },
    },
    .walk2 = .{
        .{ .hold = .low, .x = -9, .up = 15 },
        .{ .hold = .low, .x = -13, .up = 15 },
        .{ .hold = .low, .mirror = true, .x = 13, .up = 15 },
    },
    .wind = .{
        .{ .hold = .back, .x = -17, .up = 13 },
        .{ .hold = .back, .x = -18, .up = 21 },
        .{ .hold = .back, .mirror = true, .x = 18, .up = 21 },
    },
    .cut = .{
        .{ .hold = .out, .x = 24, .up = 20 },
        .{ .hold = .down, .x = -1, .up = 7 },
        .{ .hold = .up, .x = 13, .up = 35 },
    },
    .far = .{
        .{ .hold = .out, .x = 33, .up = 20 },
        .{ .hold = .down, .x = -3, .up = 0 },
        .{ .hold = .up, .x = 8, .up = 41 },
    },
    .turn = .{
        .{ .hold = .out, .mirror = true, .x = 33, .up = 20 },
        .{ .hold = .up, .x = 1, .up = -7 },
        .{ .hold = .down, .x = 18, .up = 45 },
    },
    .knees = null,
    .eaten = @splat(.{ .hold = .stuck, .x = 4, .up = 46 }),
    .pale = @splat(.{ .hold = .stuck, .x = 4, .up = 46 }),
    .husk = @splat(.{ .hold = .stuck, .x = 1, .up = 41 }),
});

// the third floats a little over the ground, in all but his steps to the side
const floats = levels - 1;
const floats_px = 3;

fn floats_up(level: usize, act: Act, way: SheetStrip.Dir) f32 {
    if (level != floats) return 0;
    const side = way == .right or way == .left;
    const low = switch (act) {
        .walk1, .walk2 => side,
        .far => way == .down,
        .eaten, .pale, .husk, .knees => true,
        .wind, .cut, .turn => false,
    };
    return if (low) 0 else floats_px;
}

fn steel(
    level: usize,
    red: usize,
    of: Shown,
    way: SheetStrip.Dir,
    feet: [2]f32,
) layout.Sprite {
    const side: usize = switch (way) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
    const left = way == .left;
    const all = grips.get(of.act) orelse {
        const through = pierced[level][red][side];
        const in = posed.loose(.cursed, through, feet, @floatFromInt(of.high));
        const turned = if (left) posed.mirrored(in, feet[0]) else in;
        return if (red > 0) cell.unlit(turned) else turned;
    };
    const grip = all[side];
    const x: f32 = @floatFromInt(if (left) -grip.x else grip.x);
    const up: f32 = @floatFromInt(grip.up + @as(i16, of.high));
    const at = [2]f32{ feet[0] + x, feet[1] };
    const frame = blades[level].getPtrConst(grip.hold)[red];
    const drawn = posed.loose(.cursed, frame, at, up + floats_up(level, of.act, way));
    var out = if (left != grip.mirror) posed.mirrored(drawn, at[0]) else drawn;
    out.x += of.dx;
    // red, or drawn back to cut, it is seen by night as by day
    return if (red > 0 or of.act == .wind) cell.unlit(out) else out;
}

const glow_color = 0xff4830;
const glow_radius = 12;
const more_radius = 7;
const glow_high = 16;

/// by night the red of the blade lies on him and the ground, wider the hungrier it is
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const red: f32 = @floatFromInt(red_of(seen, i));
    if (red == 0) return null;
    const feet = posed.feet_at(seen.mobs, i);
    const flicker: f32 = @floatFromInt(seen.tick / 5 % 3);
    return .{
        .x = feet[0],
        .y = feet[1],
        .radius = glow_radius + more_radius * red - flicker,
        .color = glow_color,
        .height = glow_high,
    };
}

const Shown = struct { act: Act, dx: f32 = 0, high: u8 = 0 };

fn shown(seen: MobSeen, i: usize) Shown {
    const mobs = seen.mobs;
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const walks: Shown = .{ .act = if (steps) .walk2 else .walk1 };
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const cuts: Act = if (fight_mob_cursed.is_far(mobs.pick[i])) .far else .cut;
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => walks,
        .windup => .{ .act = .wind, .dx = shiver },
        .lunge => .{ .act = cuts },
        // the red has just climbed: it shakes in his hand
        .recover => if (!fight_mob_cursed.holds(mobs, i)) walks else .{
            .act = cuts,
            .dx = if (entity_mob_cursed.hunger(mobs, i) > 0) shiver else 0,
        },
        .open, .stagger => .{ .act = .walk1, .dx = shiver },
        .own => switch (entity_mob_cursed.phase_of(mobs, i)) {
            .stalks, .cuts => walks,
            .turns => .{ .act = .turn, .dx = shiver },
            .knees => .{
                .act = .knees,
                .high = hop(entity_mob_cursed.knees_ticks - mobs.timer[i]),
            },
        },
        .down => ending(seen, i, shiver),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const hops = [_]u8{ 0, 1, 2, 2, 1, 0 };

fn hop(since: u16) u8 {
    return if (since / 2 < hops.len) hops[since / 2] else 0;
}

const pale_blink = 4;
const feels_it = 12;

fn ending(seen: MobSeen, i: usize, shiver: f32) Shown {
    const gone = End.gone(seen.mobs.timer[i]);
    // empty handed on his knees, his face up to where it hangs over him
    if (gone < End.pierces) return .{ .act = .eaten, .dx = if (gone < feels_it) shiver else 0 };
    if (gone >= End.dries) return .{ .act = .husk, .dx = shiver };
    const pale = gone >= End.pales or
        (gone >= End.pierces + 3 * pale_blink and gone / pale_blink % 2 == 0);
    return .{ .act = if (pale) .pale else .eaten, .dx = shiver };
}

const heaps = named([2]LooseFrame, "heap_{d}_", 1);
const hats = [levels]LooseFrame{ .hat_1, .hat_2, .hat_3 };
const tilts = [levels]LooseFrame{ .tilt_1, .tilt_2, .tilt_3 };

// each level's row of numbered loose frames
fn named(comptime Row: type, comptime start: []const u8, comptime from: usize) [levels]Row {
    var out: [levels]Row = undefined;
    for (&out, 1..) |*row, level| for (row, from..) |*frame, k| {
        const name = std.fmt.comptimePrint(start ++ "{d}", .{ level, k });
        frame.* = @field(LooseFrame, name);
    };
    return out;
}

fn level_of(seen: MobSeen, i: usize) usize {
    return entity_mob_cursed.level_of(seen.mobs, i) - 1;
}

/// down on the ground and coming apart: End.breaks on
fn broken(seen: MobSeen, i: usize) ?u16 {
    if (seen.mobs.alive(i)) return null;
    const gone = End.gone(seen.mobs.timer[i]);
    return if (gone < End.breaks) null else gone;
}

pub fn stance(seen: MobSeen, i: usize) Stance {
    const level = level_of(seen, i);
    if (broken(seen, i)) |gone| return .{
        .pose = bodies[level].get(.husk),
        .loose = heaps[level][@intFromBool(gone >= End.lies)],
    };
    const of = shown(seen, i);
    return .{ .pose = bodies[level].get(of.act), .dx = of.dx, .high = of.high };
}

const own_ticks = 16;

// how much of the blade is red; at his end all of it until it has cooled
fn red_of(seen: MobSeen, i: usize) usize {
    const mobs = seen.mobs;
    const kneels = mobs.state[i] == .own and entity_mob_cursed.phase_of(mobs, i) == .knees;
    // his own blood lasts it longer
    if (kneels) return reds - 1 -| (entity_mob_cursed.knees_ticks - mobs.timer[i]) / own_ticks;
    if (mobs.alive(i)) return entity_mob_cursed.red(mobs, i);
    const since = End.gone(seen.mobs.timer[i]) -| End.cools;
    return reds - 1 -| (since + End.cool_ticks - 1) / End.cool_ticks;
}

/// the blade in his hands, or standing where he was; by night what is lit in his face
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    const level = level_of(seen, i);
    const feet = posed.feet_at(mobs, i);
    const way = posed.drawn_way(mobs, i);
    const red = red_of(seen, i);
    if (broken(seen, i) != null) {
        const frame = blades[level].getPtrConst(.stuck)[red];
        const drawn = posed.loose(.cursed, frame, stuck_at(feet, way), stuck_up);
        out[0] = if (red > 0) cell.unlit(drawn) else drawn;
        return 1;
    }
    if (!mobs.alive(i) and End.gone(mobs.timer[i]) < End.pierces) return 0;
    const of = shown(seen, i);
    out[0] = steel(level, red, of, way, feet);
    if (!mobs.quiet or !mobs.alive(i)) return 1;
    const lit = eyes[level].get(of.act) orelse return 1;
    const frame = switch (way) {
        .right, .left => lit[0],
        .down => lit[1],
        .up => return 1,
    };
    out[1] = cell.unlit(loose_on(frame, way, feet, of.dx));
    return 2;
}

fn loose_on(frame: LooseFrame, way: SheetStrip.Dir, feet: [2]f32, dx: f32) layout.Sprite {
    const drawn = posed.loose(.cursed, frame, feet, 0);
    var out = if (way == .left) posed.mirrored(drawn, feet[0]) else drawn;
    out.x += dx;
    return out;
}

// what is lit in his face, facing right and down, where it is seen at all
const eyes = blk: {
    @setEvalBranchQuota(200_000);
    var out: [levels]std.EnumArray(Act, ?[2]LooseFrame) = undefined;
    for (&out, 1..) |*level, k| for (std.enums.values(Act)) |act| {
        const name = std.fmt.comptimePrint("eyes_{t}_{d}", .{ act, k });
        level.set(act, if (@hasField(LooseFrame, name ++ "_r")) .{
            @field(LooseFrame, name ++ "_r"),
            @field(LooseFrame, name ++ "_d"),
        } else null);
    };
    break :blk out;
};

const sweeps = blk: {
    var out: [entity_mob_cursed.thirst]std.EnumArray(SheetStrip.Dir, LooseFrame) = undefined;
    for (&out, 1..) |*ways, k| for (std.enums.values(SheetStrip.Dir)) |dir| {
        const name = std.fmt.comptimePrint("sweep{d}_{s}", .{ k, letter(dir) });
        ways.set(dir, @field(LooseFrame, name));
    };
    break :blk out;
};

fn letter(dir: SheetStrip.Dir) []const u8 {
    return switch (dir) {
        .right, .left => "r",
        .down => "d",
        .up => "u",
    };
}

const sweep_ticks = 9;
// it goes in a flicker
const flickers_from = 5;
// a level more cuts so much farther (entity/mob/cursed.zig)
const level_longer = 3;

// ticks since the blade came through, null: long ago
fn since_cut(seen: MobSeen, i: usize) ?u16 {
    const mobs = seen.mobs;
    const cut = mobs.strike(i);
    const own = mobs.state[i] == .own and entity_mob_cursed.phase_of(mobs, i) == .turns;
    const left = mobs.timer[i];
    const cuts = mobs.state[i] == .lunge;
    if (!own and !cuts and mobs.state[i] != .recover) return null;
    const whole = if (own) entity_mob_cursed.turn_ticks else cut.recover;
    const since = if (cuts) cut.active - left else cut.active + (whole -| left);
    return if (since < sweep_ticks) since else null;
}

/// the way his blade took, its glint before it comes; his blade and his hat in the air at his end
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const way = posed.drawn_way(mobs, i);
    if (!mobs.alive(i)) return add_end(sorted, seen, i, feet, way);
    if (mobs.state[i] == .windup) return add_gleam(sorted, mobs.timer[i], feet, way);
    const since = since_cut(seen, i) orelse return;
    if (since >= flickers_from and since % 2 == 1) return;
    const of = sweeps[mobs.pick[i] % entity_mob_cursed.thirst].get(way);
    const longer: f32 = @floatFromInt(level_longer * level_of(seen, i));
    const dx = switch (way) {
        .right => longer,
        .left => -longer,
        .down, .up => 0,
    };
    const drawn = loose_on(of, way, feet, dx);
    sorted.add_keyed(cell.unlit(drawn), feet[1] + key_bias.lit);
}

const gleam_from = 12;
const gleam_wide = 8;
const gleam_least = 4;
// the drawn back blade's tip, px ahead of him and up
const gleam_side = -45;
const gleam_side_up = 17;
const gleam_flat = 45;
const gleam_flat_up = 28;

fn add_gleam(sorted: *Sorted, left: u16, feet: [2]f32, way: SheetStrip.Dir) void {
    if (left > gleam_from) return;
    const wide = left <= gleam_wide and left > gleam_least;
    const x: f32, const up: f32 = switch (way) {
        .right => .{ gleam_side, gleam_side_up },
        .left => .{ -gleam_side, gleam_side_up },
        .down => .{ -gleam_flat, gleam_flat_up },
        .up => .{ gleam_flat, gleam_flat_up },
    };
    const at = [2]f32{ feet[0] + x, feet[1] };
    const drawn = posed.loose(.cursed, if (wide) .gleam2 else .gleam1, at, up);
    sorted.add_keyed(cell.unlit(drawn), feet[1] + 2 * key_bias.lit);
}

const stuck_out = 1;
const stuck_up = 31;

fn stuck_at(feet: [2]f32, way: SheetStrip.Dir) [2]f32 {
    return .{ feet[0] + @as(f32, if (way == .left) -stuck_out else stuck_out), feet[1] };
}

fn ease_out(share: f32) f32 {
    return 1 - (1 - share) * (1 - share);
}

const Turn = struct { hold: Hold, mirror: bool };
// an eighth of a turn each, from flat before him round until its point hangs over him
const spins = [_]Turn{
    .{ .hold = .flat, .mirror = false },  .{ .hold = .slant, .mirror = false },
    .{ .hold = .stuck, .mirror = false }, .{ .hold = .slant, .mirror = true },
    .{ .hold = .flat, .mirror = true },   .{ .hold = .lift, .mirror = true },
    .{ .hold = .rise, .mirror = false },  .{ .hold = .lift, .mirror = false },
};
const eighths_most = spins.len + 2;
const leaves_up = 24;
const hangs_up = 84;
const lies_up = 46;
const fall_ticks = End.pierces - End.drops;

fn add_end(sorted: *Sorted, seen: MobSeen, i: usize, feet: [2]f32, way: SheetStrip.Dir) void {
    const gone = End.gone(seen.mobs.timer[i]);
    const level = level_of(seen, i);
    if (gone >= End.pierces) return add_hat(sorted, gone - End.pierces, level, feet, way);
    // the hat stays on his head until it comes through
    add_flat_hat(sorted, level, feet, way);
    const share = ease_out(@min(1, @as(f32, @floatFromInt(gone)) / End.hangs));
    const x = feet[0] + @as(f32, if (way == .left) -eaten_x else eaten_x);
    var high = leaves_up + (hangs_up - leaves_up) * share;
    if (gone > End.hangs) high += @floatFromInt(gone / 5 % 2);
    if (gone > End.drops) {
        const fell = @as(f32, @floatFromInt(gone - End.drops)) / fall_ticks;
        high -= (hangs_up - lies_up) * fell * fell;
    }
    const spin = spins[@as(usize, @intFromFloat(share * eighths_most + 0.5)) % spins.len];
    const frame = blades[level].getPtrConst(spin.hold)[reds - 1];
    const drawn = posed.loose(.cursed, frame, .{ x, feet[1] }, high);
    const mirror = spin.mirror != (way == .left);
    sorted.add_keyed(
        cell.unlit(if (mirror) posed.mirrored(drawn, x) else drawn),
        feet[1] + 2 * key_bias.lit,
    );
}

// where it goes into him
const eaten_x = 4;
// his head thrown back, the hat behind it
const thrown_x = -17;
const thrown_up = 26;

fn add_flat_hat(sorted: *Sorted, level: usize, feet: [2]f32, way: SheetStrip.Dir) void {
    const left = way == .left;
    const x = feet[0] + @as(f32, if (left) -thrown_x else thrown_x);
    const drawn = posed.loose(.cursed, tilts[level], .{ x, feet[1] }, thrown_up);
    const key = feet[1] + key_bias.sword_behind;
    sorted.add_keyed(if (left) drawn else posed.mirrored(drawn, x), key);
}

const hat_from = 38;
const hat_top = 68;
const hat_rests = 32;
const hat_rises = 30;
const hat_falls = End.hat - End.pierces - hat_rises;
const hat_sway = 13;
const tilts_past = 0.45;

// up with the blow, down in swings on what is left of him
fn add_hat(
    sorted: *Sorted,
    since: u16,
    level: usize,
    feet: [2]f32,
    way: SheetStrip.Dir,
) void {
    const age: f32 = @floatFromInt(since);
    const falls = @min(1, @max(0, age - hat_rises) / hat_falls);
    const high = if (since < hat_rises)
        hat_from + (hat_top - hat_from) * ease_out(age / hat_rises)
    else
        hat_top - (hat_top - hat_rests) * falls;
    const swing: f32 = @floatCast(trig.sin(@as(f64, age) * 0.055));
    const x = stuck_at(feet, way)[0] + swing * hat_sway * (1 - falls);
    const flat = falls == 1 or @abs(swing) < tilts_past;
    const frame = if (flat) hats[level] else tilts[level];
    const drawn = posed.loose(.cursed, frame, .{ x, feet[1] }, high);
    const turned = !flat and swing < 0;
    sorted.add_keyed(
        if (turned) posed.mirrored(drawn, x) else drawn,
        feet[1] + 2 * key_bias.lit,
    );
}

const Mark = struct { whole: LooseFrame, faint: LooseFrame };
const marks = blk: {
    var out: [entity_mob_cursed.thirst]std.EnumArray(SheetStrip.Dir, Mark) = undefined;
    for (&out, 1..) |*ways, k| for (std.enums.values(SheetStrip.Dir)) |dir| {
        const name = std.fmt.comptimePrint("{d}_{s}", .{ k, letter(dir) });
        ways.set(dir, .{
            .whole = @field(LooseFrame, "scar" ++ name),
            .faint = @field(LooseFrame, "faint" ++ name),
        });
    };
    break :blk out;
};

const fades_from = 50;
const stains = [_]LooseFrame{ .stain1, .stain2, .stain3 };
const spreads_ticks = 14;
const relic_from = 20;
const relic_arc = 16;
const relic_looks = [2][3]LooseFrame{ .{ .old1, .old2, .old3 }, .{ .slip1, .slip2, .slip1 } };
const blinks_from = 90;
const flutter_ticks = 5;

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Cursed,
    at: [2]f32,
) void {
    const age = things.age[k];
    const left = switch (kind) {
        inline else => |its| Loose.life.get(@field(Loose.Kind, @tagName(its))) - age,
    };
    switch (kind) {
        .gash => {
            const its: fight_mob_cursed.Gash = .of(things.look[k]);
            const mark = marks[its.count - 1].get(its.facing);
            const frame = if (left > fades_from) mark.whole else mark.faint;
            const drawn = posed.loose(.cursed, frame, at, 0);
            const turned = its.facing == .left;
            sorted.add_ground(cell.flat(if (turned) posed.mirrored(drawn, at[0]) else drawn));
        },
        .gore => {
            const spread = stains[@min(age / spreads_ticks, stains.len - 1)];
            const frame = if (left > fades_from) spread else .stain4;
            sorted.add_ground(cell.flat(posed.loose(.cursed, frame, at, 0)));
        },
        .relic => {
            if (left < blinks_from and left / 4 % 2 == 0) return;
            const looks = relic_looks[things.look[k] / 3];
            const share =
                @min(1, @as(f32, @floatFromInt(age)) / fight_mob_cursed.relic_flight);
            const high = relic_from * (1 - share) + relic_arc * 4 * share * (1 - share);
            const turns = if (share < 1) age / flutter_ticks else 0;
            const frame = looks[(things.look[k] + turns) % looks.len];
            sorted.add_keyed(posed.loose(.cursed, frame, at, high), at[1]);
        },
    }
}

test "each level has a blade of its own for each hunger in every way it is held" {
    const t = std.testing;
    for (blades, 0..) |level, k| for ([_]Hold{ .low, .back, .out }) |hold| {
        const row = level.get(hold);
        for (0..entity_mob_cursed.thirst) |red| for (0..red) |less|
            try t.expect(row[red] != row[less]);
        for (blades[0..k]) |other| try t.expect(other.get(hold)[0] != row[0]);
    };
}
