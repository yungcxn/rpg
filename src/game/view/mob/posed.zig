//! a packed mob as a sprite: the frame of its pose stood on its feet; its kind says which pose

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const base_ink = @import("../../art/base/ink.zig");
const mob_pack = @import("../../art/mob/pack.zig");
const Mobs = @import("../../entity/Mobs.zig");
const mob_kind = @import("../../entity/mob/kind.zig");
const entity_mob = @import("../../entity/mob.zig");

const tile_px = layout.tile_px;

/// the poses a kind's png has
pub fn PoseOf(comptime kind: entity_mob.Kind) type {
    return mob_pack.sheet(mob_of(kind)).Pose;
}

/// what flies or lies alone in a kind's png
pub fn LooseOf(comptime kind: entity_mob.Kind) type {
    return mob_pack.sheet(mob_of(kind)).Loose;
}

/// how a kind stands this tick: its pose (a loose frame in its stead), `deep` px of it under the
/// ground or `high` px over it, `low` px its bars come down with him (up, under 0), `dx` px aside;
/// `gone`: nothing of the body is seen
pub fn Stance(comptime kind: entity_mob.Kind) type {
    return struct {
        pose: PoseOf(kind),
        loose: ?LooseOf(kind) = null,
        deep: u8 = 0,
        low: i8 = 0,
        high: u8 = 0,
        dx: f32 = 0,
        gone: bool = false,
    };
}

/// a body has so many layers of its own over it at most
pub const most_skins = 4;

pub fn sprite(
    comptime kind: entity_mob.Kind,
    mobs: *const Mobs,
    i: usize,
    stance: Stance(kind),
) layout.Sprite {
    const dir = SheetStrip.facing(mobs.face[i]);
    const frame = if (stance.loose) |what|
        mob_pack.loose(mob_of(kind), what)
    else
        mob_pack.frame(mob_of(kind), facing_of(dir), stance.pose);
    const feet = feet_in(mob_kind.table.getPtrConst(kind));
    const at = mobs.drawn_at(i);
    const flip = dir == .left;
    const feet_x = if (flip) -frame.feet_x else frame.feet_x;
    const left = -@as(i32, feet_x) - @divExact(@as(i32, frame.w) * tile_px, 2);
    // whole tiles under the ground are left out, the px over them end at its feet (cell.buried)
    const h = @max(1, frame.h -| stance.deep / tile_px);
    const feet_up = @as(i32, frame.feet_up) + stance.deep % tile_px - stance.high;
    const top = feet_up - @as(i32, h) * tile_px;
    var sheet_cell: layout.Cell = @bitCast(cell.at(frame.tx, frame.ty));
    if (stance.gone) sheet_cell = @bitCast(cell.empty);
    sheet_cell.flip = flip;
    const drawn = cell.sprite(
        at[0] + @as(f32, @floatFromInt(feet[0] + left)) + stance.dx,
        at[1] + @as(f32, @floatFromInt(feet[1] + top)),
        @bitCast(sheet_cell),
        frame.w,
        h,
    );
    const standing = cell.feet_x(cell.feet_up(drawn, held(i6, feet_up)), held(i5, feet_x));
    return if (stance.deep > 0) cell.buried(standing) else standing;
}

/// the way a kind is drawn facing
pub fn drawn_way(mobs: *const Mobs, i: usize) SheetStrip.Dir {
    return SheetStrip.facing(mobs.face[i]);
}

/// the px of ground its frames stand on
pub fn feet_at(mobs: *const Mobs, i: usize) [2]f32 {
    const feet = feet_in(mobs.row(i));
    const at = mobs.drawn_at(i);
    return .{
        at[0] + @as(f32, @floatFromInt(feet[0])),
        at[1] + @as(f32, @floatFromInt(feet[1])),
    };
}

/// a loose frame of a kind `high` px over the spot of ground `at`
pub fn loose(
    comptime kind: entity_mob.Kind,
    what: LooseOf(kind),
    at: [2]f32,
    high: f32,
) layout.Sprite {
    const frame = mob_pack.loose(mob_of(kind), what);
    const lifted = @as(i32, frame.feet_up) - @as(i32, @intFromFloat(@round(high)));
    const left = -@as(i32, frame.feet_x) - @divExact(@as(i32, frame.w) * tile_px, 2);
    const top = lifted - @as(i32, frame.h) * tile_px;
    const drawn = cell.sprite(
        @floor(at[0]) + @as(f32, @floatFromInt(left)),
        @floor(at[1]) + @as(f32, @floatFromInt(top)),
        cell.at(frame.tx, frame.ty),
        frame.w,
        frame.h,
    );
    return cell.feet_x(cell.feet_up(drawn, held(i6, lifted)), held(i5, frame.feet_x));
}

/// a standing sprite `deep` px down in the ground, less than its height
pub fn sunk(s: layout.Sprite, deep: u8) layout.Sprite {
    if (deep == 0) return s;
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.h -= @intCast(deep / tile_px);
    size.feet_up = held(i6, @as(i32, size.feet_up) + deep % tile_px);
    out.size = @bitCast(size);
    out.y += @floatFromInt(deep);
    return cell.buried(out);
}

/// a loose frame's sprite turned the other way about the ground at `x`
pub fn mirrored(s: layout.Sprite, x: f32) layout.Sprite {
    var out = s;
    var sheet_cell: layout.Cell = @bitCast(s.cell);
    sheet_cell.flip = !sheet_cell.flip;
    out.cell = @bitCast(sheet_cell);
    const size: layout.Size = @bitCast(s.size);
    const wide = @as(f32, @floatFromInt(@as(u32, size.w) * tile_px));
    out.x = 2 * @floor(x) - s.x - wide;
    return cell.feet_x(out, 0 -| size.feet_x);
}

/// px from the sprite's corner down to the ink over its body in `poses`, over it when negative
pub fn top_of(comptime kind: entity_mob.Kind, comptime poses: []const PoseOf(kind)) f32 {
    @setEvalBranchQuota(100_000);
    const row = mob_kind.table.getPtrConst(kind);
    const feet = feet_in(row);
    var top: i32 = std.math.maxInt(i32);
    for (std.enums.values(mob_pack.Facing)) |facing| for (poses) |pose| {
        const frame = mob_pack.frame(mob_of(kind), facing, pose);
        const w = @as(i32, frame.w) * tile_px;
        const feet_in_frame = @divExact(w, 2) + frame.feet_x;
        const from = @max(0, feet_in_frame - @divExact(row.size, 2));
        const to = @min(w, feet_in_frame + @divExact(row.size, 2));
        const cell_left = @as(i32, frame.tx) * tile_px;
        const inked = base_ink.top_of(
            @intCast(cell_left + from),
            @intCast(cell_left + to),
            frame.ty,
            frame.h,
        );
        const frame_top = feet[1] + frame.feet_up - @as(i32, frame.h) * tile_px;
        top = @min(top, frame_top + @as(i32, @intCast(inked)));
    };
    return @floatFromInt(top);
}

// the mob's png has its kind's name
fn mob_of(comptime kind: entity_mob.Kind) mob_pack.Mob {
    return @field(mob_pack.Mob, @tagName(kind));
}

pub fn facing_of(dir: SheetStrip.Dir) mob_pack.Facing {
    return switch (dir) {
        .right, .left => .right,
        .down => .down,
        .up => .up,
    };
}

// where its feet are in the sprite's box: under the middle of its base
fn feet_in(row: *const mob_kind.KindRow) [2]i32 {
    return .{ @divExact(row.size, 2), row.base[1] + row.base[3] };
}

// the sprite's own field holds no more: a frame hanging lower keeps its place, its shadow turns
// about the nearest it can say
fn held(comptime Field: type, px: i32) Field {
    return std.math.lossyCast(Field, px);
}

test "a packed mob stands on its feet in every pose and way, left mirroring right, buried or not" {
    const t = std.testing;
    var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.ogre});
    const row = mobs.row(0);
    const ground = mobs.drawn_at(0)[1] + @as(f32, @floatFromInt(row.base[1] + row.base[3]));
    const middle = mobs.drawn_at(0)[0] + mobs.size_px(0) / 2;
    const ways = [_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    for (std.enums.values(PoseOf(.ogre))) |pose| for ([_]u8{ 0, 1, 9, 15, 16, 30 }) |deep| {
        var drawn: [ways.len]layout.Sprite = undefined;
        for (ways, &drawn) |way, *slot| {
            mobs.face[0] = fixed.from_px(way);
            slot.* = sprite(.ogre, &mobs, 0, .{ .pose = pose, .deep = deep });
            const size: layout.Size = @bitCast(slot.size);
            try t.expectEqual(ground, cull.feet(slot.*));
            const wide = @as(f32, @floatFromInt(size.w)) * tile_px;
            const feet_x: f32 = @floatFromInt(size.feet_x);
            try t.expectEqual(middle, slot.x + wide / 2 + feet_x);
        }
        const right: layout.Cell = @bitCast(drawn[0].cell);
        const left: layout.Cell = @bitCast(drawn[1].cell);
        try t.expect(!right.flip and left.flip and right.tx == left.tx and right.ty == left.ty);
    };
}

test "the top over a packed mob's body is its highest inked px there, read off the sheet" {
    const base_sheet = @import("../../art/base/sheet.zig");
    const poses = [_]PoseOf(.ogre){ .walk1, .walk2 };
    var mobs = Mobs.init(&.{.{ 640, 480 }}, &.{.ogre});
    const corner = mobs.drawn_at(0);
    var top: f32 = std.math.floatMax(f32);
    for ([_][2]i32{ .{ 1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| for (poses) |pose| {
        mobs.face[0] = fixed.from_px(way);
        const drawn = sprite(.ogre, &mobs, 0, .{ .pose = pose });
        const size: layout.Size = @bitCast(drawn.size);
        const shown: layout.Cell = @bitCast(drawn.cell);
        for (0..@as(usize, size.h) * tile_px) |y| for (0..@as(usize, size.w) * tile_px) |x| {
            const across = drawn.x + @as(f32, @floatFromInt(x)) - corner[0];
            if (across < 0 or across >= mobs.size_px(0)) continue;
            const from = [2]usize{ @as(usize, shown.tx) * tile_px, @as(usize, shown.ty) * tile_px };
            if (base_sheet.pixel(from[0] + x, from[1] + y) == 0) continue;
            top = @min(top, drawn.y + @as(f32, @floatFromInt(y)) - corner[1]);
        };
    };
    try std.testing.expectEqual(top, top_of(.ogre, &poses));
}
