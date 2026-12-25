//! the mecha's poses by the blades he has up, what glows on him by his heat, his sweeps, his end

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const timing = @import("../timing.zig");
const Loose = @import("../../entity/Loose.zig");
const entity_mob_mecha = @import("../../entity/mob/mecha.zig");
const fight_mob_mecha = @import("../../system/fight/mob/mecha.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.mecha);
const LooseFrame = posed.LooseOf(.mecha);
const Stance = posed.Stance(.mecha);
const End = fight_mob_mecha.End;
const blades = entity_mob_mecha.most_blades;

pub const eye = [3]f32{ 20, 36, 40 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 14;
const ups = [blades]Pose{ .up1, .up2, .up3, .up4 };
const cuts = [blades]Pose{ .cut1, .cut2, .cut3, .cut4 };
// the last cut is still seen before he straightens up
const holds_ticks = 20;
const shakes_from = 4;

fn is_dash(seen: MobSeen, i: usize) bool {
    return seen.mobs.pick[i] == entity_mob_mecha.dash_pick;
}

const Met = struct { blade: u8, since: u8 };

// the blade that was just answered, still out where it met steel, and for how long
fn met(seen: MobSeen, i: usize) ?Met {
    const mobs = seen.mobs;
    const shield = mobs.shield[i];
    const left = entity_mob_mecha.thrown(mobs, i);
    const up = entity_mob_mecha.up(mobs, i);
    if (left > 0) return .{
        .blade = @min(up + 1, blades),
        .since = if (shield.news == .cracked) shield.ago else met_ticks -| @as(u8, @intCast(left)),
    };
    const fresh = up == 0 and shield.news == .cracked and shield.ago < met_ticks;
    // white hot before it, its last cut is no news: the end of its way alone
    const opens = entity_mob_mecha.phase_of(mobs, i) == .vents and !fresh;
    const since = entity_mob_mecha.since(mobs, i);
    if (opens and since + sweep_ticks < met_ticks)
        return .{ .blade = 1, .since = @intCast(since + sweep_ticks) };
    const last = fresh and (mobs.state[i] == .own or mobs.state[i] == .recover);
    return if (last) .{ .blade = 1, .since = shield.ago } else null;
}

const met_ticks = 6;
const back_px = 3;

// thrown back off the steel he met, out of the way he looks
fn thrown_back(seen: MobSeen, i: usize, by: Met) Stance {
    const far: f32 = if (by.since < met_ticks / 2) back_px else back_px - 2;
    return .{ .pose = cuts[by.blade - 1], .dx = switch (posed.drawn_way(seen.mobs, i)) {
        .right => -far,
        .left => far,
        .down, .up => 0,
    }, .high = if (by.since < met_ticks / 2) 1 else 0 };
}

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    if (mobs.alive(i)) if (met(seen, i)) |by| return thrown_back(seen, i, by);
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const walks: Stance = .{ .pose = if (steps) .walk2 else .walk1, .high = @intFromBool(steps) };
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const since = entity_mob_mecha.since(mobs, i);
    const up = entity_mob_mecha.up(mobs, i);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => walks,
        // he sinks lower the nearer it is
        .windup => .{
            .pose = .dash,
            .dx = shiver,
            .high = if (mobs.timer[i] > entity_mob_mecha.dash.windup - 4) 2 else 0,
        },
        .lunge => .{ .pose = if (is_dash(seen, i)) .dash else cuts[@max(1, up) - 1] },
        .recover => recovers(seen, i, walks),
        .open, .stagger => .{ .pose = .walk1, .dx = shiver },
        .own => switch (entity_mob_mecha.phase_of(mobs, i)) {
            .stalks, .dashes => walks,
            // a slow one comes up out of the pose before it
            .raises => .{
                .pose = if (entity_mob_mecha.is_late(mobs, i) and since < slow_ticks)
                    (if (up > 1) ups[up - 2] else .walk1)
                else
                    ups[up - 1],
                .high = if (since < 3) 1 else 0,
                .dx = if (entity_mob_mecha.is_late(mobs, i) and since < slow_ticks) shiver else 0,
            },
            .falls => .{
                .pose = ups[up - 1],
                .dx = if (mobs.timer[i] < shakes_from) shiver else 0,
            },
            .answers => .{ .pose = .white, .dx = shiver },
            .crossed => .{ .pose = .white, .high = if (since < 3) 1 else 0 },
            .vents => .{ .pose = .vent, .dx = if (since < 24) shiver else 0 },
        },
        .down => {
            const gone = End.gone(mobs.timer[i]);
            if (gone < End.bursts) return .{ .pose = .vent, .dx = shiver };
            return .{ .pose = .vent, .loose = .wreck };
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const slow_ticks = 9;

fn recovers(seen: MobSeen, i: usize, walks: Stance) Stance {
    const left = seen.mobs.timer[i];
    if (is_dash(seen, i)) {
        const holds = left + holds_ticks > entity_mob_mecha.dash.recover;
        return if (holds) .{ .pose = .dash } else walks;
    }
    const holds = left + holds_ticks > entity_mob_mecha.cut.recover;
    return if (holds) .{ .pose = .cut1 } else walks;
}

const hot_layers = 3;
const poses = std.enums.values(Pose).len;
const letters = [3][]const u8{ "r", "d", "u" };

// what glows of each pose, in up to three small layers a step hotter than it is drawn
const hots = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: [poses][3][hot_layers]?LooseFrame = undefined;
    for (&out, std.enums.values(Pose)) |*ways, pose| for (ways, letters) |*layers, way| {
        for (layers, 1..) |*layer, k| {
            const name = std.fmt.comptimePrint("hot{d}_{t}_{s}", .{ k, pose, way });
            layer.* = if (@hasField(LooseFrame, name)) @field(LooseFrame, name) else null;
        }
    };
    break :blk out;
};

fn side_of(way: SheetStrip.Dir) usize {
    return switch (way) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
}

const white_blink = 4;

// red as drawn, orange by the burn's own swap, then between sand and white
fn heat_tint(heat: u8, tick: u32) palette.Tint {
    return switch (heat) {
        0, 1 => .none,
        2 => .burn,
        else => if (tick / white_blink % 2 == 0) .flash else .burn,
    };
}

fn with(s: layout.Sprite, tint: palette.Tint) layout.Sprite {
    var out = s;
    var sheet_cell: layout.Cell = @bitCast(s.cell);
    sheet_cell.tint = @backingInt(tint);
    out.cell = @bitCast(sheet_cell);
    return out;
}

/// tail, knees and core over him, by his heat; seen by night as by day
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    const heat: u8 = if (mobs.alive(i)) entity_mob_mecha.heat(mobs, i) else 3;
    const of = stance(seen, i);
    if (heat == 0 or of.loose != null) return 0;
    const way = posed.drawn_way(mobs, i);
    const feet = posed.feet_at(mobs, i);
    const tint = heat_tint(heat, seen.tick);
    var n: usize = 0;
    for (hots[@backingInt(of.pose)][side_of(way)]) |layer| {
        const frame = layer orelse continue;
        var drawn = placed(frame, way, feet, @floatFromInt(of.high));
        drawn.x += of.dx;
        out[n] = cell.unlit(with(drawn, tint));
        n += 1;
    }
    return n;
}

fn placed(frame: LooseFrame, way: SheetStrip.Dir, feet: [2]f32, high: f32) layout.Sprite {
    const drawn = posed.loose(.mecha, frame, feet, high);
    return if (way == .left) posed.mirrored(drawn, feet[0]) else drawn;
}

const heat_color = 0xff7a30;
const lens_color = 0xd8e8ff;
const glow_radius = 24;
const more_radius = 6;

/// by night his heat lies on the ground round him; cold, the lens lights his steel as he fights
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const gone = if (mobs.alive(i)) 0 else End.gone(mobs.timer[i]);
    if (gone > embers_last) return null;
    // he burns bright as he bursts, then his wreck glows until the last blade is down
    const wreck: f32 = if (gone < End.bursts + 10) 5 else 2;
    const warm: f32 = @floatFromInt(entity_mob_mecha.heat(mobs, i));
    const heat = if (mobs.alive(i)) warm else wreck;
    const flicker: f32 = @floatFromInt(seen.tick / 5 % 3);
    if (heat == 0) return if (!lens_lit(seen, i)) null else .{
        .x = feet[0],
        .y = feet[1],
        .radius = lens_radius,
        .color = lens_color,
        .height = lens_high,
    };
    return .{
        .x = feet[0],
        .y = feet[1],
        .radius = glow_radius + more_radius * heat - flicker,
        .color = heat_color,
        .height = glow_high,
    };
}

const embers_last = End.bursts + End.lands[blades - 1] + 40;
const lens_radius = 30;
const lens_high = 40;
const glow_high = 32;

fn lens_lit(seen: MobSeen, i: usize) bool {
    const state = seen.mobs.state[i];
    return state != .patrol and state != .alert and state != .chase and state != .down;
}

const sweeps = blk: {
    @setEvalBranchQuota(100_000);
    var out: [blades][3][2]LooseFrame = undefined;
    for (&out, 1..) |*ways, k| for (ways, letters) |*sweep, way| {
        for (sweep, [_][]const u8{ "a", "b" }) |*frame, half| {
            const name = std.fmt.comptimePrint("cut{d}{s}_{s}", .{ k, half, way });
            frame.* = @field(LooseFrame, name);
        }
    };
    break :blk out;
};
const sweep_ticks = 3;

/// the way a blade took, the glints that tell the order and the lateness, where the dash was
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (!mobs.alive(i)) return;
    const feet = posed.feet_at(mobs, i);
    const way = posed.drawn_way(mobs, i);
    const key = feet[1] + 2 * key_bias.lit;
    const up = entity_mob_mecha.up(mobs, i);
    if (mobs.state[i] == .lunge and is_dash(seen, i)) return add_ghosts(sorted, seen, i);
    const active = entity_mob_mecha.cut.active;
    const cutting: ?Met = if (mobs.state[i] == .lunge)
        .{ .blade = @max(1, up), .since = @intCast(active -| mobs.timer[i]) }
    else
        met(seen, i);
    if (cutting) |by| if (by.since < 2 * sweep_ticks) {
        const frame = sweeps[by.blade - 1][side_of(way)][@intFromBool(by.since >= sweep_ticks)];
        return sorted.add_keyed(cell.unlit(placed(frame, way, feet, 0)), key);
    };
    if (mobs.state[i] != .own) return;
    const since = entity_mob_mecha.since(mobs, i);
    switch (entity_mob_mecha.phase_of(mobs, i)) {
        .raises, .falls => add_tips(sorted, seen, i, feet, up, since),
        .crossed, .answers => {
            if (since > 7 and seen.tick / 8 % 3 != 0) return;
            const x: f32 = switch (way) {
                .right => 14,
                .left => -14,
                .down, .up => 0,
            };
            const at = [2]f32{ feet[0] + x, feet[1] };
            sorted.add_keyed(cell.unlit(posed.loose(.mecha, .glint, at, 32)), key);
        },
        .stalks, .vents, .dashes => {},
    }
}

const rise_glint = 6;

fn add_tips(
    sorted: *Sorted,
    seen: MobSeen,
    i: usize,
    feet: [2]f32,
    up: u8,
    since: u16,
) void {
    const mobs = seen.mobs;
    const raises = entity_mob_mecha.phase_of(mobs, i) == .raises;
    for (1..up + 1) |blade| {
        const late = entity_mob_mecha.late_at(mobs, i, blade);
        const last = blade == up;
        const shows: u16 = if (late) 2 * slow_ticks else rise_glint;
        const rose = raises and last and since < shows;
        const comes = !raises and last and mobs.timer[i] <= fight_mob_mecha.glint_ticks;
        // a late one glimmers gold as long as it is up
        const glimmers = late and seen.tick / 3 % 4 != 0;
        if (!rose and !comes and !glimmers) continue;
        const tip = fight_mob_mecha.tip(mobs, i, @intCast(blade));
        const at = [2]f32{ feet[0] + @as(f32, @floatFromInt(tip.x)), feet[1] };
        const frame: LooseFrame = if (late and !comes) .gold else .glint;
        const drawn = posed.loose(.mecha, frame, at, @floatFromInt(tip.up - 3));
        sorted.add_keyed(cell.unlit(drawn), feet[1] + 3 * key_bias.lit);
    }
}

const ghosts = 3;
const ghost_px = 15;

// flat blue bodies where he just was, each seen every third tick
fn add_ghosts(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const gone = entity_mob_mecha.dash.active - mobs.timer[i];
    const body = posed.sprite(.mecha, mobs, i, .{ .pose = .dash });
    const back = switch (posed.drawn_way(mobs, i)) {
        .right => [2]f32{ -1, 0 },
        .left => [2]f32{ 1, 0 },
        .down => [2]f32{ 0, -1 },
        .up => [2]f32{ 0, 1 },
    };
    for (1..ghosts + 1) |k| {
        if (k > gone or (seen.tick + k) % ghosts == 0) continue;
        var ghost = with(body, if (k == ghosts) .cold else .none);
        const off: f32 = @floatFromInt(ghost_px * k);
        ghost.x += back[0] * off;
        ghost.y += back[1] * off;
        sorted.add_keyed(ghost, posed.feet_at(mobs, i)[1] + back[1] * off - key_bias.lit);
    }
}

const lump_looks = [fight_mob_mecha.lumps]LooseFrame{ .bit1, .bit2, .bit3, .bit4, .bit5, .bit6 };
const lump_from = 22;
const lump_arc = 9;
const blinks_from = 60;
const fades_from = 60;
const drop_px = 96;

pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Mecha,
    at: [2]f32,
) void {
    const age = things.age[k];
    const left = switch (kind) {
        inline else => |its| Loose.life.get(@field(Loose.Kind, @tagName(its))) - age,
    };
    if (left < blinks_from and left / 4 % 2 == 0) return;
    switch (kind) {
        .gouge => {
            const its: fight_mob_mecha.Gouge = @fromBackingInt(things.look[k]);
            const drawn = posed.loose(.mecha, if (its == .flat) .gouge_d else .gouge_r, at, 0);
            sorted.add_ground(cell.flat(if (its == .left) posed.mirrored(drawn, at[0]) else drawn));
        },
        .lump => {
            const share = @min(1, @as(f32, @floatFromInt(age)) * per_flight);
            const high = lump_from * (1 - share) + lump_arc * 4 * share * (1 - share);
            const drawn = posed.loose(.mecha, lump_looks[things.look[k]], at, high);
            const over = share < 1 and age / 4 % 2 == 1;
            sorted.add_keyed(if (over) posed.mirrored(drawn, at[0]) else drawn, at[1]);
        },
        .fallen => {
            const lands = End.lands[things.look[k]];
            if (age + End.falls < lands) return;
            const high: f32 = @floatFromInt((lands -| age) * (drop_px / End.falls));
            var drawn = posed.loose(.mecha, .sword, at, high);
            // it still trembles where it stuck
            if (age >= lands and age - lands < 8) drawn.x += @floatFromInt(age % 2);
            sorted.add_keyed(drawn, at[1]);
        },
    }
}

const per_flight = 1.0 / @as(f32, fight_mob_mecha.lump_flight);

test "each pose glows in every facing, a step of heat is another colour" {
    const t = std.testing;
    for (hots) |ways| for (ways) |layers| try t.expect(layers[0] != null);
    for (1..4) |heat| for (1..heat) |less|
        try t.expect(heat_tint(@intCast(heat), 0) != heat_tint(@intCast(less), 0));
}
