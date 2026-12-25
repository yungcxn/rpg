//! the cobra's poses by what she does, her skin by her cracks, her loose things

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const palette = @import("palette");
const mob_pack = @import("../../art/mob/pack.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Shield = @import("../../entity/mob/Shield.zig");
const entity_mob_cobra = @import("../../entity/mob/cobra.zig");
const fight_mob_cobra = @import("../../system/fight/mob/cobra.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Stance = posed.Stance(.cobra);
const Pose = posed.PoseOf(.cobra);
const Drawn = posed.LooseOf(.cobra);

pub const eye = [3]f32{ 16, 30, 28 };
/// the poses her bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const sway_ticks = 22;
const writhe_pose_ticks = 8;
// she lies stretched where she struck, then draws herself in
const lies_ticks = 14;
const draws_in_ticks = 8;
// bare she has one pose: she leans into a blow and back before it
const lean_px = 4;
const death = entity_mob_cobra.row.death;
const melt_ticks = fight_mob_cobra.melt_ticks;
const coil_deep = 11;
const bones_deep = 9;
const bob_ticks = 32;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    if (mobs.state[i] == .down) return fallen(seen, i);
    var out: Stance = .{ .pose = pose_of(seen, i) };
    const shivers = mobs.state[i] == .windup or mobs.state[i] == .own or bare(mobs, i);
    if (shivers) out.dx = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    if (bare(mobs, i)) {
        const toward: f32 = if (posed.drawn_way(mobs, i) == .left) -lean_px else lean_px;
        out.dx += switch (out.pose) {
            .wind, .low => -toward,
            .spit, .hit => toward,
            .walk1, .walk2, .bare, .dead => 0,
        };
        out.pose = .bare;
        return out;
    }
    // her eaten stand is whole on the sheet, one a stage: the other step is a px aside
    if (mobs.shield[i].cracks > 0) switch (out.pose) {
        .walk1, .walk2 => {
            if (out.pose == .walk2) out.dx += 1;
            const stage = mobs.shield[i].cracks - 1;
            out.loose = stands[stage][@backingInt(way_of(mobs, i))];
        },
        .wind, .spit, .low, .hit, .bare, .dead => {},
    };
    return out;
}

fn bare(mobs: *const Mobs, i: usize) bool {
    return mobs.shield[i].hot();
}

fn pose_of(seen: MobSeen, i: usize) Pose {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const thrown = mobs.strike(i).thrown;
    const sways = mobs.walked[i] and seen.tick / sway_ticks % 2 == 1;
    const stands_so: Pose = if (sways) .walk2 else .walk1;
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase, .open, .stagger => stands_so,
        .windup => if (thrown) .wind else .low,
        .lunge => if (thrown) .spit else .hit,
        .recover => {
            const gone = mobs.strike(i).recover -| timer;
            if (thrown) return if (gone < draws_in_ticks) .spit else stands_so;
            if (gone < lies_ticks) return .hit;
            return if (gone < lies_ticks + draws_in_ticks) .low else stands_so;
        },
        .own => {
            if (timer > entity_mob_cobra.writhe_ticks) return .wind;
            return if (timer / writhe_pose_ticks % 2 == 0) .wind else .spit;
        },
        .down => unreachable,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

// her coil runs out, then the bones come up through it and float
fn fallen(seen: MobSeen, i: usize) Stance {
    const timer = seen.mobs.timer[i];
    const gone = death - timer;
    if (gone < melt_ticks) return .{
        .pose = .bare,
        .loose = .coil,
        .deep = @intCast(coil_deep * @as(u32, gone) / melt_ticks),
    };
    const bobs: u8 = @intCast(seen.tick / bob_ticks % 2);
    const under = bones_deep * @as(u32, timer) / (death - melt_ticks);
    return .{ .pose = .dead, .deep = @intCast(1 + bobs + under) };
}

const Stages = Shield.hot_at - 1;
const Ways = std.enums.values(mob_pack.Facing).len;
const laid_poses = [_]Pose{ .wind, .spit, .low, .hit };

// what the poison ate of each pose, laid over the whole one: a stage, a way, a pose
const stands: [Stages][Ways]Drawn = eaten_cells("walk");
const laid = laid: {
    var out: [laid_poses.len][Stages][Ways]Drawn = undefined;
    for (laid_poses, &out) |pose, *slot| slot.* = eaten_cells(@tagName(pose));
    break :laid out;
};

fn eaten_cells(comptime name: []const u8) [Stages][Ways]Drawn {
    var out: [Stages][Ways]Drawn = undefined;
    for (&out, 1..) |*ways, stage| for (ways, "rdu") |*slot, way| {
        slot.* = @field(Drawn, std.fmt.comptimePrint("{s}_{c}{d}", .{ name, way, stage }));
    };
    return out;
}

fn way_of(mobs: *const Mobs, i: usize) mob_pack.Facing {
    return switch (posed.drawn_way(mobs, i)) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
}

/// the pool she ran out into
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (mobs.state[i] != .down) return;
    const grown = death - mobs.timer[i] >= pool_grows;
    const pool: Drawn = if (grown) .big else .pool1;
    sorted.add_ground(cell.flat(posed.loose(.cobra, pool, posed.feet_at(mobs, i), 0)));
}

/// the eaten skin over her body
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    if (climbed(mobs, i)) |up| {
        const body = posed.sprite(.cobra, mobs, i, stance(seen, i));
        out[0] = cell.unlit(cell.tinted(body, @backingInt(palette.Color.purple)));
        const edge = cell.unlit(cell.tinted(body, @backingInt(palette.Color.pink)));
        out[1] = over(edge, up -| edge_px);
        out[2] = over(body, up);
        const worn = eaten_skin(seen, i) orelse return 3;
        out[3] = over(worn, up);
        return 4;
    }
    out[0] = eaten_skin(seen, i) orelse return 0;
    return 1;
}

// px of her the poison has climbed, nothing while none does
fn climbed(mobs: *const Mobs, i: usize) ?u8 {
    if (mobs.state[i] != .own or entity_mob_cobra.phase_of(mobs, i) != .eaten) return null;
    const left = mobs.timer[i] -| entity_mob_cobra.writhe_ticks;
    if (left == 0) return null;
    return climbs[entity_mob_cobra.eaten_ticks - entity_mob_cobra.writhe_ticks - left];
}

const climbs = climbs: {
    var out: [entity_mob_cobra.eaten_ticks - entity_mob_cobra.writhe_ticks]u8 = undefined;
    for (&out, 1..) |*up, gone| up.* = climbs_px * gone / out.len;
    break :climbs out;
};
// reared up she is so high
const climbs_px = 44;
const edge_px = 2;

// what of a layer stands over `up` px
fn over(layer: layout.Sprite, up: u8) layout.Sprite {
    var out = cell.flat(posed.sunk(layer, up));
    out.y = layer.y;
    return out;
}

fn eaten_skin(seen: MobSeen, i: usize) ?layout.Sprite {
    const mobs = seen.mobs;
    const cracks = mobs.shield[i].cracks;
    if (mobs.state[i] == .down or cracks == 0 or bare(mobs, i)) return null;
    const feet = posed.feet_at(mobs, i);
    const stood = stance(seen, i);
    const pose = std.mem.findScalar(Pose, &laid_poses, stood.pose) orelse return null;
    const eaten = laid[pose][cracks - 1][@backingInt(way_of(mobs, i))];
    var drawn = posed.loose(.cobra, eaten, feet, 0);
    if (posed.drawn_way(mobs, i) == .left) drawn = posed.mirrored(drawn, feet[0]);
    drawn.x += stood.dx;
    return drawn;
}

// ticks a pool takes to creep out, by its size
const pool_small = 6;
const pool_grows = 14;
const gloss_ticks = 30;
const blister_every = 68;
const blister_step = 9;
const blisters = [_]Drawn{ .blister1, .blister2, .blister3 };
const glob_high = 17;
const blink_from = 28;
const rag_life = Loose.life.get(.rag);
const bone_life = Loose.life.get(.bone);

/// one of her things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Cobra,
    at: [2]f32,
) void {
    const age = things.age[k];
    const look = things.look[k];
    switch (kind) {
        .glob => {
            const share = @as(f32, @floatFromInt(age)) / @as(f32, comptime Loose.life.get(.glob));
            const high = fight_mob_cobra.mouth_up * (1 - share) + arc(share) * glob_high;
            sorted.add_keyed(posed.loose(.cobra, .glob, at, high), at[1] + key_bias.shot);
        },
        .pool => add_pool(sorted, age, look, at),
        .rag => {
            const rags = [_][2]Drawn{
                .{ .pale1, .pale2 }, .{ .rot1, .rot2 }, .{ .skin1, .skin2 },
            };
            const share = share_of(age, fight_mob_cobra.rag_falls);
            const high = (14 + 4 * @as(f32, @floatFromInt(look))) * (1 - share * share);
            const turn = if (share < 1) (age + look) / 7 % 2 else 0;
            const drawn = posed.loose(.cobra, rags[look % rags.len][turn], at, high);
            const shown = if (look >= rags.len) posed.mirrored(drawn, at[0]) else drawn;
            lies_or_flies(sorted, shown, share, rag_life - age, at);
        },
        .bone => {
            const share = share_of(age, fight_mob_cobra.bone_falls);
            const high = 30 * (1 - share) + arc(share) * 14;
            const drawn = posed.loose(.cobra, if (look == 0) .skull else .rib, at, high);
            const shown = if (look == 2) posed.mirrored(drawn, at[0]) else drawn;
            lies_or_flies(sorted, shown, share, bone_life - age, at);
        },
        .trail => sorted.add_ground(cell.flat(posed.loose(.cobra, .press, at, 0))),
    }
}

fn arc(share: f32) f32 {
    return 4 * share * (1 - share);
}

fn share_of(age: u16, whole: u16) f32 {
    return @min(1, @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(whole)));
}

// in the air it stands before what is behind it, down it is ground and blinks away
fn lies_or_flies(sorted: *Sorted, drawn: layout.Sprite, share: f32, left: u16, at: [2]f32) void {
    if (share < 1) return sorted.add_keyed(drawn, at[1]);
    if (left < blink_from and left % 8 < 4) return;
    sorted.add_ground(cell.flat(drawn));
}

// it creeps out over the turf, its gloss drifts, it blisters; at its end it dries inward
fn add_pool(sorted: *Sorted, age: u16, look: u8, at: [2]f32) void {
    const grown = @min(age, Loose.life.get(.pool) - age);
    const whole = look == @backingInt(fight_mob_cobra.Pool.whole);
    const shown: Drawn = shown: {
        if (grown < pool_small) break :shown .small;
        if (grown < pool_grows or !whole) break :shown .shrunk;
        break :shown if (age / gloss_ticks % 2 == 0) .pool1 else .pool2;
    };
    sorted.add_ground(cell.flat(posed.loose(.cobra, shown, at, 0)));
    const swells = age % blister_every / blister_step;
    if (grown < pool_grows or swells >= blisters.len) return;
    const spots = [_][2]f32{ .{ 5, 1 }, .{ -7, 2 }, .{ 1, -2 }, .{ -3, 3 }, .{ 7, 0 } };
    const spot = spots[age / blister_every % spots.len];
    const on = [2]f32{ at[0] + spot[0], at[1] + spot[1] };
    sorted.add_ground(cell.flat(posed.loose(.cobra, blisters[swells], on, 0)));
}

test "her skin follows her cracks: whole, eaten once, eaten twice, bare" {
    const t = std.testing;
    const Status = @import("../../entity/Status.zig");
    const Player = @import("../../Player.zig");
    var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.cobra});
    const statuses: Status = .{};
    const player: Player = undefined;
    const seen: MobSeen = .{
        .mobs = &mobs,
        .statuses = &statuses,
        .tick = 0,
        .player = &player,
        .grip = null,
    };
    mobs.face[0] = .{ 0, fixed.one };
    var out: [posed.most_skins]layout.Sprite = undefined;
    const looks = [_]?Drawn{ null, .walk_d1, .walk_d2, null };
    for (looks, 0..) |want, cracks| {
        mobs.state[0] = .chase;
        const shown = stance(seen, 0);
        try t.expectEqual(want, shown.loose);
        try t.expectEqual(@as(Pose, if (cracks == 3) .bare else .walk1), shown.pose);
        mobs.state[0] = .windup;
        try t.expectEqual(@as(Pose, if (cracks == 3) .bare else .low), stance(seen, 0).pose);
        try t.expectEqual(cracks == 1 or cracks == 2, skins(seen, 0, &out) == 1);
        mobs.shield[0].crack();
    }
}

test "a pool climbs her px by px: purple under its edge, her own skin over it, then none is left" {
    const t = std.testing;
    const Status = @import("../../entity/Status.zig");
    const Player = @import("../../Player.zig");
    const statuses: Status = .{};
    const player: Player = undefined;
    var out: [posed.most_skins]layout.Sprite = undefined;
    for (0..Shield.hot_at) |cracks| {
        var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.cobra});
        for (0..cracks) |_| mobs.shield[0].crack();
        const seen: MobSeen = .{
            .mobs = &mobs,
            .statuses = &statuses,
            .tick = 0,
            .player = &player,
            .grip = null,
        };
        try t.expect(climbed(&mobs, 0) == null);
        try t.expect(entity_mob_cobra.eat(&mobs, 0));

        var before: u8 = 0;
        while (mobs.timer[0] > entity_mob_cobra.writhe_ticks) : (mobs.timer[0] -= 1) {
            const up = climbed(&mobs, 0).?;
            try t.expect(up >= before);
            before = up;
            const layers: usize = if (cracks == 0) 3 else 4;
            try t.expectEqual(layers, skins(seen, 0, &out));
            const poison: layout.Size = @bitCast(out[0].size);
            try t.expectEqual(@backingInt(palette.Color.purple), poison.tint);
            for (out[2..layers]) |own| {
                const size: layout.Size = @bitCast(own.size);
                try t.expectEqual(0, size.tint);
                const cut = out[0].y + tall(out[0]) - own.y - tall(own);
                const whole_tiles = @as(u32, @intFromFloat(cut)) / layout.tile_px;
                try t.expectEqual(up / layout.tile_px, whole_tiles);
            }
        }
        try t.expectEqual(climbs_px, before);
        try t.expect(climbed(&mobs, 0) == null);
    }
}

fn tall(s: layout.Sprite) f32 {
    const size: layout.Size = @bitCast(s.size);
    return @floatFromInt(@as(u32, size.h) * layout.tile_px);
}
