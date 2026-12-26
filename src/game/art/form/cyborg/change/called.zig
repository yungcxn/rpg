//! the change into him, called: the arm falls out of the sky onto him; back it flies home

// one source for the picked strip (px page) and the game's view
// t: the picked strip's frame, two ticks each, from the start of its own way
const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const arm_band = @import("../arm_band.zig");
const cyborg_ink = @import("../ink.zig");
const hands_change = @import("../hands/change.zig");
const steam = @import("steam.zig");
const ArmHeat = @import("ArmHeat.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const into_frames = 36;
pub const back_frames = 24;
/// the last trace of either is gone, the ground's cracks and the ash
pub const into_gone = 52;
pub const back_gone = 60;

pub const Into = struct {
    pub const falls = 5;
    pub const lands = 10;
    pub const bites = [2]usize{ 15, 18 };
    pub const lifts = 20;
    pub const swings = 26;
    pub const boots = 29;
    const cracks_fade = 40;
};
pub const Back = struct {
    pub const lets_go = [2]usize{ 2, 6 };
    pub const leaves = 8;
    /// a seam of light goes over him, four frames long; halfway the man stands there
    pub const seam = 14;
    pub const own = seam + 2;
    const straightens = 21;
    const ash = 13;
};

/// a spot of the band (change.zig poses), or the man in his coat
pub const Shown = union(enum) { man: Man, bare: u8 };
pub const Man = enum { looks_up, braces, sets_feet, stands };

pub fn into_shown(t: usize) Shown {
    if (t < 3) return .{ .man = .looks_up };
    if (t < 8) return .{ .man = .braces };
    if (t < Into.lands) return .{ .man = .sets_feet };
    return .{ .bare = into_pose(t) };
}

fn into_pose(t: usize) u8 {
    return switch (t) {
        0...12 => 0,
        13...Into.lifts - 1 => 1,
        Into.lifts...Into.swings - 1 => 2,
        Into.swings...30 => 3,
        else => 4,
    };
}

pub fn back_shown(t: usize) Shown {
    if (t < Back.own) return .{ .bare = send_spot + back_pose(t) };
    return .{ .man = if (t < Back.straightens) .looks_up else .stands };
}

fn back_pose(t: usize) u8 {
    return switch (t) {
        0...3 => 0,
        4...Back.leaves => 1,
        Back.leaves + 1...10 => 2,
        else => 3,
    };
}

const arm_call_spot = 5;
const send_spot = 10;
const arm_send_spot = 14;

/// px his body stands aside: struck, straining, shaken by the engine
pub fn into_aside(t: usize) f64 {
    if (t < Into.lands or t >= into_frames) return 0;
    const heavy: f64 = if (t >= Into.lifts and t < Into.swings and t % 2 == 0) 1 else 0;
    for ([_]usize{ Into.bites[1], Into.bites[0], Into.lands }) |blow| if (since(t, blow)) |age| {
        return heavy + switch (age) {
            0 => @as(f64, -1),
            1 => 1,
            else => 0,
        };
    };
    return heavy;
}

pub fn back_aside(t: usize) f64 {
    return if (t >= Back.lets_go[1] and t <= Back.leaves) float(t % 2) else 0;
}

/// px from his feet's middle as he faces: where the arm comes down, what it does to the ground
const Side = struct {
    // the falling arm's middle, and how far its cell is moved there
    falls: f64,
    fall_off: f64,
    // held up it stands clear of his face
    ahead: f64,
    under: f64,
    blow: f64,
    hit: f64,
    tail: f64,
};
const sides = std.EnumArray(arm_band.Facing, Side).init(.{
    .right = .{
        .falls = 7,
        .fall_off = 5,
        .ahead = 2,
        .under = 3,
        .blow = 4,
        .hit = 2,
        .tail = 5,
    },
    .down = .{
        .falls = -6,
        .fall_off = 1,
        .ahead = 0,
        .under = -3,
        .blow = -3,
        .hit = -2,
        .tail = -5,
    },
    .up = .{
        .falls = 5,
        .fall_off = -1,
        .ahead = 0,
        .under = 3,
        .blow = 3,
        .hit = 2,
        .tail = 4,
    },
});

/// where it plays: his feet's middle px, the facing drawn (left is right through a mirrored pen)
pub const Stage = struct {
    feet: [2]f64,
    facing: arm_band.Facing = .right,
    // clods and cracks: not on wood or water
    earth: bool = true,
    grass: bool = true,
    water: bool = false,

    fn side(stage: Stage) Side {
        return sides.get(stage.facing);
    }

    fn at(stage: Stage, x: f64, y: f64) [2]f64 {
        return .{ stage.feet[0] + x, stage.feet[1] + y };
    }

    fn shoulder(stage: Stage, spot: usize) [2]f64 {
        const own = hands_change.hands.shoulder[@backingInt(stage.facing)][spot];
        return stage.at(float(own[0]), float(own[1]));
    }
};

// dust along the ground, foam along water
fn roll(pen: anytype, stage: Stage, at: [2]f64, age: usize, how: steam.Roll) void {
    var driven = how;
    if (stage.water) driven.tones = steam.foam;
    steam.roll(pen, at, age, driven);
}

fn since(t: usize, from: usize) ?usize {
    return if (t < from) null else t - from;
}

/// flat on the ground under him: its shadow is there before it is, then the earth is cracked
pub fn into_ground(pen: anytype, stage: Stage, t: usize) void {
    const side = stage.side();
    const lit = cyborg_ink.in_light(pen, &.{});
    if (t < Into.lands) {
        const near = float(t + 1) / Into.lands;
        const at = stage.at(side.under, 1.5);
        const keep = 0.4 + 0.6 * near;
        return cyborg_ink.oval(lit, at[0], at[1], 4 + 9 * near, 1 + 2 * near, .navy, keep);
    }
    if (t >= into_gone or !stage.earth) return;
    const keep = if (t < Into.cracks_fade) 1 else 1 - float(t - Into.cracks_fade) / 12;
    const grown = ease.out(.cubic, @min(1, float(t - Into.lands + 2) / 5));
    const from = stage.at(side.hit, 0);
    const y = from[1] + 1;
    for ([_]f64{ -172, -150, -30, -10, 14, 40, 142, 168 }, 0..) |aim, k| {
        if (noise(k, 8) > keep) continue;
        const knee = cyborg_ink.polar(from, aim, 6 * grown);
        const tip = cyborg_ink.polar(knee, aim + (noise(k, 5) - 0.5) * 80, 6 * grown);
        const low = [2]f64{ y + (knee[1] - from[1]) * 0.45, y + (tip[1] - from[1]) * 0.45 };
        cyborg_ink.line(lit, from[0], y, knee[0], low[0], &.{.ink});
        cyborg_ink.line(lit, knee[0], low[0], tip[0], low[1], &.{.ink});
    }
}

/// the arm on him, cooling, until his own body has it; `cells` at(spot, column, row) its px
pub fn into_arm(pen: anytype, cells: anytype, stage: Stage, t: usize) void {
    if (t < Into.lands or t >= into_frames) return;
    const pose = into_pose(t);
    const spot = arm_call_spot + pose;
    const ahead = if (pose < 3) stage.side().ahead else 0;
    const heat: ArmHeat = .{
        .heat = 3.4 - float(t - Into.lands) * 0.32,
        .lag = 1.2,
        .shoulder = stage.shoulder(spot),
        .feet = stage.feet,
    };
    figure(pen, cells, stage, spot, .{ into_aside(t) + ahead, 0 }, heat);
}

/// from behind, the arm held up before him is hidden by him
pub fn into_arm_behind(facing: arm_band.Facing, t: usize) bool {
    return facing == .up and t < Into.swings;
}

pub fn back_arm_behind(facing: arm_band.Facing, t: usize) bool {
    return facing == .up and back_pose(t) > 0 and t < Back.leaves;
}

/// over him: the glint, the fall, the blow, sparks, dust
pub fn into_over(pen: anytype, cells: anytype, stage: Stage, t: usize) void {
    const side = stage.side();
    if (t < Into.falls) {
        const age = since(t, 1) orelse return;
        const wide = 5 - @abs(float(age) - 1.5) * 1.6;
        const at = stage.at(side.falls + 1, -53);
        return cyborg_ink.star(pen, at[0], at[1], wide, wide * 0.6, &.{ .snow, .sand });
    }
    if (t < Into.lands) return falling(pen, cells, stage, t);
    const age = t - Into.lands;
    if (age < 5) {
        const at = stage.at(side.blow, -12);
        cyborg_ink.burst(pen, at, age, 6, 18, &.{ .snow, .sand, .orange, .rust });
    }
    if (stage.earth) cyborg_ink.clods(pen, stage.at(side.hit, 0), age, 21, .{
        .ground = stage.feet[1],
        .n = 10,
        .up = 2.5,
        .out = 3,
        .grass = stage.grass,
    });
    roll(pen, stage, stage.at(side.hit, 0), age, .{ .wide = 36, .tall = 6.5, .life = 17 });
    const joint = stage.shoulder(arm_call_spot + into_pose(t));
    for (Into.bites, 0..) |at, k| if (since(t, at)) |bitten| {
        cyborg_ink.sparks(pen, joint, bitten, 33 + k * 8, .{
            .ground = stage.feet[1],
            .n = 6,
            .aim = -140,
            .fan = 60,
            .speed = 4.5,
        });
    };
    if (since(t, Into.swings)) |swung| {
        roll(pen, stage, stage.feet, swung, .{ .wide = 18, .tall = 3, .life = 11, .seed = 5 });
    }
}

const high = 58;

fn fall_lift(t: usize) f64 {
    const u = float(t - Into.falls + 1) / float(Into.lands - Into.falls + 1);
    return high * (1 - u * u);
}

fn flight_lift(age: usize) f64 {
    return 0.9 * float(age * age) + float(age);
}

/// what burns by night: px ahead of his feet, px over the ground, how much of it from 0 to 1
pub const Fire = struct { x: f64, up: f64, share: f64 };

pub fn into_fire(facing: arm_band.Facing, t: usize) ?Fire {
    if (t < Into.falls or t >= into_frames) return null;
    const side = sides.get(facing);
    if (t < Into.lands) {
        const lift = fall_lift(t);
        return .{ .x = side.falls, .up = lift, .share = 1 - 0.6 * lift / high };
    }
    const cooled = float(t - Into.lands) / float(into_frames - Into.lands);
    return .{ .x = side.blow, .up = 0, .share = (1 - cooled) * (1 - 0.4 * cooled) };
}

pub fn back_fire(facing: arm_band.Facing, t: usize) ?Fire {
    const lift = flight_lift(since(t, Back.leaves) orelse return null);
    if (lift > high + 6) return null;
    return .{ .x = sides.get(facing).tail, .up = lift, .share = 1 - 0.7 * lift / (high + 6) };
}

fn falling(pen: anytype, cells: anytype, stage: Stage, t: usize) void {
    const side = stage.side();
    const lift = fall_lift(t);
    const x, const y = stage.at(side.falls, -7 - lift);
    // the air burns behind it, a wedge with torn ends
    for (0..11) |lane| {
        const mid = 1 - @abs(float(lane) - 5) / 6;
        const long = (14 + 22 * mid) * (0.7 + 0.5 * noise(lane, t + 10));
        const tones = [_]Color{ .snow, .sand, .orange, .red };
        var d: f64 = 0;
        while (d < long) : (d += 1) {
            const heat = d / long + (1 - mid) * 0.35;
            const tone = tones[@min(3, @as(usize, @intFromFloat(heat * 4)))];
            pen.put(x - 5 + float(lane), y - d, tone);
        }
    }
    // the joint comes first, the fist last: head over
    const Diving = struct {
        feet: [2]f64,
        pub fn look(how: @This(), _: f64, py: f64, color: Color) ?ArmHeat.Px {
            const up = how.feet[1] - py;
            if (color == .ink or up < 17) return .{ .color = color };
            return .{ .color = if (up > 20) .sand else .orange, .burns = true };
        }
    };
    const upside: Flipped(@TypeOf(cells)) = .{ .cells = cells, .facing = stage.facing };
    const off = [2]f64{ side.fall_off, -lift };
    figure(pen, upside, stage, arm_send_spot, off, Diving{ .feet = stage.feet });
}

// a cell head over between its own first and last inked rows
fn Flipped(comptime Cells: type) type {
    return struct {
        cells: Cells,
        facing: arm_band.Facing,

        pub fn at(self: @This(), spot: usize, column: usize, row: usize) Color {
            const ends: usize = switch (self.facing) {
                .right => 82,
                .down, .up => 81,
            };
            return if (row > ends or ends - row >= side_px) .clear else self.cells.at(
                spot,
                column,
                ends - row,
            );
        }
    };
}

const side_px = arm_band.cell * 16;
/// his feet's middle px in a cell
pub const feet_in_cell = [2]usize{ 24, 46 };

fn figure(
    pen: anytype,
    cells: anytype,
    stage: Stage,
    spot: usize,
    off: [2]f64,
    how: anytype,
) void {
    const lit = cyborg_ink.in_light(pen, &.{});
    const corner = stage.at(-float(feet_in_cell[0]), -float(feet_in_cell[1]));
    for (0..side_px) |row| for (0..side_px) |column| {
        const own = cells.at(spot, column, row);
        if (own == .clear) continue;
        const x = corner[0] + float(column);
        const y = corner[1] + float(row);
        const px = how.look(x, y, own) orelse continue;
        const down = y + @round(off[1]);
        if (down > stage.feet[1] + 1) continue;
        const on = if (px.burns) pen else lit;
        on.put(x + @round(off[0]), down, px.color);
    };
}

/// the arm on its way home: still on him, then on its own jet
pub fn back_arm(pen: anytype, cells: anytype, stage: Stage, t: usize) void {
    const pose = @min(back_pose(t), 1);
    const spot = arm_send_spot + @as(usize, pose);
    const side = stage.side();
    const age = since(t, Back.leaves) orelse {
        const ahead = if (pose == 1) side.ahead else 0;
        return figure(pen, cells, stage, spot, .{ back_aside(t) + ahead, 0 }, Plain{});
    };
    const lift = flight_lift(age);
    if (lift > high + 6) return;
    const tail = stage.at(side.tail, -11 - lift);
    jet(pen, tail, @min(stage.feet[1] - tail[1], 16 + 3 * float(age)), 4.4);
    figure(pen, cells, stage, spot, .{ side.ahead, -lift }, Plain{});
}

const Plain = struct {
    pub fn look(_: Plain, _: f64, _: f64, color: Color) ?ArmHeat.Px {
        return .{ .color = color };
    }
};

fn jet(pen: anytype, at: [2]f64, long: f64, thick: f64) void {
    const colors = [_]Color{ .snow, .sand, .orange, .red };
    const steps: usize = @intFromFloat(@max(0, long * 2));
    for (0..steps) |step| {
        const u = float(step) / (long * 2);
        const pick: usize = @intFromFloat(u * colors.len);
        const tone = colors[@min(colors.len - 1, pick)];
        cyborg_ink.disc(pen, at[0], at[1] + u * long, thick * (1 - u * 0.85), tone, 1);
    }
}

/// the slanted seam from the front: its light, and what is left of him over the man
pub fn back_seam(pen: anytype, cells: anytype, stage: Stage, t: usize) void {
    const age = since(t, Back.seam) orelse return;
    if (age >= 4) return;
    const seam: Seam = .{ .feet = stage.feet, .part = float(age + 1) / 4 };
    figure(pen, cells, stage, send_spot + 3, .{ 0, 0 }, seam);
}

const Seam = struct {
    feet: [2]f64,
    part: f64,

    pub fn look(how: Seam, x: f64, y: f64, color: Color) ?ArmHeat.Px {
        const across = (20 - (x - how.feet[0]) + (y - how.feet[1]) * 0.35) / 34;
        if (across >= how.part) return .{ .color = color };
        const lit = across > how.part - 0.07 and y > how.feet[1] - 13 and color != .ink;
        return if (lit) .{ .color = .snow, .burns = true } else null;
    }
};

/// steam as the clamps let go, dust off the jet, ash
pub fn back_over(pen: anytype, stage: Stage, t: usize) void {
    for (Back.lets_go, 0..) |at, k| if (since(t, at)) |age| {
        steam.puffs(pen, stage.shoulder(arm_send_spot + k), age, 70 + k * 9, .{
            .n = 3,
            .aim = 170,
            .fan = 20,
            .size = 1.5,
            .life = 9,
        });
    };
    if (since(t, Back.leaves)) |age| {
        const at = stage.at(stage.side().tail, 0);
        roll(pen, stage, at, age, .{ .wide = 28, .tall = 5, .life = 15, .seed = 9 });
    }
    const age = since(t, Back.ash) orelse return;
    ash(pen, stage, age);
}

// what burnt on its way up comes down slowly, swaying
fn ash(pen: anytype, stage: Stage, age: usize) void {
    const lit = cyborg_ink.in_light(pen, &.{ .orange, .rust });
    for (0..12) |k| {
        const late = 2 * k % 9;
        if (age < late) continue;
        const now = float(age - late);
        const down = -54 + now * (1.3 + 0.8 * noise(k, 17));
        if (down > 1) continue;
        const x, const y = stage.at(-12 + 36 * noise(k, 91), down);
        const sway = trig.sin(now * 0.35 + float(k)) * 2.5;
        const tone: Color = switch (age - late) {
            0...6 => .orange,
            7...13 => .rust,
            else => .wine,
        };
        lit.put(x + sway, y, tone);
        if (k % 2 == 0) lit.put(x + sway + 1, y + trig.cos(std.math.pi * now / 6), tone);
    }
}

/// the lens boots at `at`: a short red flare, a long one, then it stays lit
pub fn boot(pen: anytype, at: [2]f64, t: usize) void {
    const age = since(t, Into.boots) orelse return;
    const wide: f64 = switch (age) {
        0, 3, 4 => 2,
        7, 8, 9 => 5 - float(age - 7),
        else => return,
    };
    // a lying cross of red light with a white heart
    cyborg_ink.star(pen, at[0], at[1], wide, @min(2, wide * 0.6), &.{ .snow, .red, .red });
    pen.put(at[0], at[1], .snow);
}

/// his lens from his feet in the pose shown at `t`; null: from behind, or his own body has it
pub fn lens(facing: arm_band.Facing, t: usize) ?[2]f64 {
    if (t < Into.boots or t >= into_frames) return null;
    const later = into_pose(t) == 4;
    return switch (facing) {
        .right => if (later) .{ 6, -14 } else .{ 8, -13 },
        .down => if (later) .{ 2, -13 } else .{ 2, -11 },
        .up => null,
    };
}
