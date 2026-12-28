//! the buster in his fist whatever he does with it, its mouth: a load, a shot, a sphere start there

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Layer = @import("../../../fight/Layer.zig");
const Air = @import("Air.zig");
const at_rest = @import("../at_rest.zig");
const hand_grip = @import("../hand_grip.zig");
const arm_band = @import("../../../../art/form/cyborg/arm_band.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const cyborg_rest = @import("../../../../art/form/cyborg/rest.zig");
const Scratch = @import("../../../../art/form/cyborg/Scratch.zig");
const globe = @import("../../../../art/form/cyborg/buster/globe.zig");
const load_light = @import("../../../../art/form/cyborg/buster/load_light.zig");
const art_form_cyborg_buster = @import("../../../../art/form/cyborg/buster.zig");
const hands_buster = @import("../../../../art/form/cyborg/hands/buster.zig");
const load = @import("../../../../fight/form/cyborg/load.zig");
const Worlds = @import("../../../../system/weapon/Buster/Worlds.zig");
const flown = @import("../../../../system/weapon/Buster/flown.zig");

const poses = art_form_cyborg_buster.poses;
const band = arm_band.bands.get(.buster);

/// how the gun stands on his fist in a frame: degrees its mouth is thrown up from where he aims,
/// 1 whole, less: folded into his arm; px it is thrown aside from the front, clear of his face
const Stands = struct { up: f64 = 0, grown: f64 = 1, aside: f64 = 0 };
const Pose = struct { name: []const u8, frames: []const Stands };
const aimed: [6]Stands = @splat(.{});
const held_in = [_]Pose{
    .{ .name = "bu_aim2", .frames = &aimed },
    .{ .name = "bu_aim3", .frames = &aimed },
    .{ .name = "bu_tap", .frames = &.{ .{}, .{ .up = 18 }, .{ .up = 6 } } },
    .{ .name = "bu_fire", .frames = &.{ .{}, .{ .up = 30 }, .{ .up = 20 }, .{ .up = 6 } } },
    .{ .name = "bu_full", .frames = &.{
        .{},                       .{ .up = 26 }, .{ .up = 48, .aside = 5 },
        .{ .up = 54, .aside = 5 }, .{ .up = 8 },
    } },
    // the heavy: it lets the sphere out, then folds away, the rest is his bare fist's
    .{ .name = "bu_push", .frames = &.{ .{}, .{}, .{ .grown = 0.2 } } },
};

const stands_at = blk: {
    var out: [band.room()]?Stands = @splat(null);
    for (held_in) |own| for (poses, 0..) |pose, i| {
        if (!std.mem.eql(u8, pose.name, own.name)) continue;
        if (pose.frames.len != own.frames.len) @compileError(own.name ++ ": not every frame");
        const first = band.spot_of(poses, i);
        for (own.frames, first..) |frame, spot| out[spot] = frame;
    };
    break :blk out;
};

// where he aims, by facing: right, down, up; from the front it is seen into its mouth
const aims = [arm_band.facings]f64{ -14, 84, -84 };
const long = [arm_band.facings]f64{ 1, 0.1, 1 };
// px from his fist down to its lowest, the last row of the world it may cover
const reach = [arm_band.facings]f64{ 5, 6, 4 };
const ground = 3;

/// the gun as he holds it in the body shown, null: his fist is bare
pub fn held(body: layout.Sprite, dir: SheetStrip.Dir, level: usize, t: usize) ?cyborg_rest.Held {
    if (at_rest.held(.buster, body, dir, level, t)) |own| return own;
    const shown: layout.Cell = @bitCast(body.cell);
    const spot = band.spot_at(shown.tx, shown.ty) orelse return null;
    return at(spot, hand_grip.feet_of(body), dir, level, t);
}

fn at(
    spot: usize,
    feet: [2]f64,
    dir: SheetStrip.Dir,
    level: usize,
    t: usize,
) ?cyborg_rest.Held {
    const stands = stands_at[spot] orelse return null;
    const facing: usize = switch (dir) {
        .right, .left => 0,
        .down => 1,
        .up => 2,
    };
    const fist = hands_buster.hands.at(.fist, dir, spot);
    // up and down the screen a kick is seen in his arm alone
    const deg = if (facing == 0) aims[0] - stands.up else aims[facing];
    const aside = if (facing == 1) stands.aside else 0;
    return .{
        .at = .{ feet[0] + fist[0] - aside, feet[1] + @min(fist[1], ground - reach[facing]) },
        .deg = if (dir == .left) 180 - deg else deg,
        .level = level,
        .t = t,
        .grown = long[facing] * stands.grown,
        .floor = feet[1] + ground,
    };
}

/// the middle of what stands `off` px before the mouth, null: no gun is out
pub fn before_mouth(body: layout.Sprite, dir: SheetStrip.Dir, off: f64) ?[2]f64 {
    const own = held(body, dir, 0, 0) orelse return null;
    return cyborg_ink.polar(cyborg_rest.mouth_of(own), own.deg, off);
}

/// where a shot is seen `way` px on over this ground px: out of the mouth, then over its lane
pub fn flies(ground_px: [2]f32, dir: SheetStrip.Dir, way: f32, stage: usize) [2]f64 {
    return flown.drifts_from(leaves.get(dir)[stage], ground_px, dir, way);
}

// from the ground a shot starts on to where it stands before the mouth as it leaves
const leaves: std.EnumArray(SheetStrip.Dir, [load.stages + 1][2]f32) = blk: {
    @setEvalBranchQuota(100_000);
    var out: std.EnumArray(SheetStrip.Dir, [load.stages + 1][2]f32) = undefined;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (out.getPtr(dir), 0..) |*own, stage| {
        const gun = at(released(stage), .{ 0, soles }, dir, 0, 0).?;
        const seen = cyborg_ink.polar(cyborg_rest.mouth_of(gun), gun.deg, globe.radius[stage]);
        const far = Worlds.from_feet[stage];
        const ahead = dir.ahead();
        own.* = .{ @floatCast(seen[0] - far * ahead[0]), @floatCast(seen[1] - far * ahead[1]) };
    };
    break :blk out;
};
/// px from the middle of his feet's box down to where his bodies stand
const soles = 2;

// the body of the tick a shot of a stage leaves on
fn released(stage: usize) usize {
    const name = switch (stage) {
        0 => "bu_tap",
        load.stages => "bu_full",
        else => "bu_fire",
    };
    for (poses, 0..) |pose, i| if (std.mem.eql(u8, pose.name, name)) return band.spot_of(poses, i);
    unreachable;
}

/// in the bodies of his arm; in his own at_rest.zig draws it
pub fn add(air: Air, tint: ?load_light.Tint) void {
    const shown: layout.Cell = @bitCast(air.body.cell);
    if (band.spot_at(shown.tx, shown.ty) == null) return;
    const player = &air.game.player;
    const gun = held(air.body, air.dir, player.gain, air.game.tick / Air.frame_ticks) orelse return;
    var scratch: Scratch = undefined;
    scratch.begin(.{ gun.at[0] - window / 2, gun.at[1] - window / 2 }, .{ window, window });
    const burning: Lit = .{ .pen = air.pen(), .burning = air.pen(), .tint = tint };
    var steel = burning;
    steel.pen = cyborg_ink.in_light(air.pen(), &.{});
    cyborg_rest.draw(steel, burning, &scratch, .buster, gun);
    // on his arm from behind too, under the light of a load
    air.pay(air.feet_key + Air.over / 4.0, sprites_most);
}

const window = 40;
const sprites_most = 90;

// the gun's own px in the light of a load, as his body's (loaded.zig Figure)
const Lit = struct {
    pen: Layer.Pen,
    burning: Layer.Pen,
    tint: ?load_light.Tint,

    pub fn put(lit: Lit, x: f64, y: f64, color: palette.Color) void {
        const turned = if (lit.tint) |tint| tint.of(x, y, color) else null;
        if (turned) |own| lit.burning.put(x, y, own) else lit.pen.put(x, y, color);
    }

    pub fn kept(lit: Lit, x: f64, y: f64, share: f64) bool {
        return lit.pen.kept(x, y, share);
    }
};

test "buster: the gun is in his fist in every frame he aims, shoots or lets the sphere out in" {
    const t = std.testing;
    const cell = @import("engine:sheet/cell.zig");
    for (std.enums.values(SheetStrip.Dir)) |dir| for (0..band.room()) |spot| {
        const facing: arm_band.Facing = switch (dir) {
            .right, .left => .right,
            .down => .down,
            .up => .up,
        };
        const tile = band.tile_of(facing, spot);
        const body = cell.sprite(100, 60, cell.at(tile[0], tile[1]), 3, 3);
        const own = held(body, dir, 0, 0);
        try t.expectEqual(stands_at[spot] != null, own != null);
        const gun = own orelse continue;
        const mouth = before_mouth(body, dir, 0).?;
        const ahead = dir.ahead();
        const far = (mouth[0] - gun.at[0]) * ahead[0] + (mouth[1] - gun.at[1]) * ahead[1];
        // thrown all the way up it still points on
        try t.expect(far > 2);
    };
}

test "buster: a shot is first seen where it stood before the mouth, then over its lane" {
    const t = std.testing;
    const Game = @import("../../../../Game.zig");
    const player_look = @import("../../../../player/look.zig");
    const test_util = @import("../../../../system/test_util.zig");
    const test_buster = @import("../../../../system/weapon/test_buster.zig");
    for (std.enums.values(SheetStrip.Dir)) |dir| for (0..load.stages + 1) |stage| {
        var game: Game = test_buster.armed(3, dir);
        game.mobs.n = 0;
        const holds: u16 = if (stage == 0) 2 else load.at[stage - 1] + 4;
        test_buster.wait(&game, test_util.press(.attack), holds);
        var before: [2]f64 = undefined;
        const world = &game.runs.buster.worlds.list[0];
        while (world.phase == .none) {
            const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 1));
            before = before_mouth(body, dir, globe.radius[stage]).?;
            game.step(.empty);
        }
        const seen = flies(world.at, dir, world.way, stage);
        errdefer std.debug.print("{t} {d}: {any} then {any}\n", .{ dir, stage, before, seen });
        try t.expectEqual(stage, world.stage);
        for (before, seen) |was, is| try t.expect(@abs(was - is) <= 1.5);
        const lane = flies(world.at, dir, 100, stage);
        try t.expectEqual(flown.seen(world.at, dir, 100), lane);
    };
}
