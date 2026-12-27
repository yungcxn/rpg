//! fight effects on the world: shots, crescents and their mist, the nova ring

const std = @import("std");
const Game = @import("../../Game.zig");
const Sorted = @import("engine:Sorted.zig");
const art_fx = @import("../../art/fx.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const palette = @import("palette");
const Shots = @import("../../entity/Shots.zig");
const Glowy = @import("../../system/weapon/Glowy.zig");
const FxRing = @import("../../fx/Ring.zig");
const art_player = @import("../../art/player.zig");
const blade_room = @import("blade_room");
const Skilltree = @import("../../Skilltree.zig");
const fixed = @import("engine:fixed.zig");

const nova_lift = 10;
const shot_frame_ticks = 4;

pub fn add_shots(sorted: *Sorted, game: *const Game) void {
    const shots = &game.shots;
    for (0..shots.n) |i| {
        if (shots.kind[i] == .glowy) {
            add_thrown(sorted, shots, i, &game.runs.glowy, &game.skilltree);
            continue;
        }
        if (headed.get(shots.kind[i])) |headings| {
            add_headed(sorted, shots, i, headings);
            continue;
        }
        const frames = shot_frames.get(shots.kind[i]);
        const spec = Shots.specs.getPtrConst(shots.kind[i]);
        const age = shots.age[i];
        const life = spec.speeds.len;
        const arc: f32 = arc: {
            if (spec.blast) break :arc Shots.lob(age, life);
            if (spec.bounce) break :arc Shots.hop(age, life);
            break :arc 0;
        };
        const center = fixed.px_float(shots.pos[i]);
        const at = [2]f32{
            center[0] - layout.tile_px / 2,
            center[1] - layout.tile_px / 2 - arc,
        };
        const frame = frames[game.tick / shot_frame_ticks % frames.len];
        sorted.add_keyed(cell.sprite(at[0], at[1], frame, 1, 1), ground_key(shots, i));
    }
}

// it sorts by the ground under it
fn ground_key(shots: *const Shots, i: usize) f32 {
    return fixed.px_float(shots.ground(i))[1];
}

// Kittygun's rounds and Ebur's arrows: the cell of the heading nearest its flight, up to down by
// `heading_degrees`, mirrored flying left, centred on the shot
fn add_headed(
    sorted: *Sorted,
    shots: *const Shots,
    i: usize,
    headings: SheetStrip,
) void {
    const dir = fixed.to_float(shots.dir[i]);
    const degrees = std.math.radiansToDegrees(std.math.atan2(dir[1], @abs(dir[0])));
    const heading: u32 = @intFromFloat(@round((degrees + 90) / heading_degrees));
    var sheet_cell: layout.Cell = @bitCast(headings.cell(heading));
    sheet_cell.flip = dir[0] < 0;
    const at = fixed.px_float(shots.pos[i]) + quiver(shots, i, dir);
    const tiles: @Vector(2, f32) = .{ @floatFromInt(headings.w), @floatFromInt(headings.h) };
    const corner = at - tiles * @as(@Vector(2, f32), @splat(layout.tile_px / 2));
    const sprite = cell.sprite(corner[0], corner[1], @bitCast(sheet_cell), headings.w, headings.h);
    sorted.add_keyed(sprite, ground_key(shots, i));
}

// a lodged arrow shakes a px across its flight, every `quiver_ticks`, for its first
// `quiver_span` ticks
const quiver_ticks = 2;
const quiver_span = 16;

fn quiver(shots: *const Shots, i: usize, dir: @Vector(2, f32)) @Vector(2, f32) {
    if (!shots.lodged(i)) return @splat(0);
    const ticks = shots.lodged_ticks(i);
    if (ticks >= quiver_span or ticks / quiver_ticks % 2 == 0) return @splat(0);
    return @round(@Vector(2, f32){ -dir[1], dir[0] });
}

const heading_degrees = 22.5;
// the shots drawn turned to their heading (add_headed)
const headed = std.EnumArray(Shots.Kind, ?SheetStrip).init(.{
    .inferno = null,
    .fire_ball = null,
    .glowy = null,
    .bullet = art_fx.bullet,
    .pellet = art_fx.pellet,
    .slug = art_fx.slug,
    .arrow = art_fx.arrow,
    .light_arrow = art_fx.arrow_light,
    .fan_arrow = art_fx.arrow,
    .fan_ember_arrow = art_fx.arrow_ember,
    .fan_light_arrow = art_fx.arrow_light,
    .piercing = art_fx.piercing,
    .piercing_slow = art_fx.piercing_ember,
    .light_piercing = art_fx.piercing_light,
});

// Glowy thrown: its turns about the middle drawn by the subpixels it has flown
// (Glowy.flown), so it spins with its speed, slowly at rest and not at all stuck
// in a body; flying fast its tip's path trails it
fn add_thrown(
    sorted: *Sorted,
    shots: *const Shots,
    i: usize,
    glowy: *const Glowy,
    skilltree: *const Skilltree,
) void {
    const spec = Shots.specs.getPtrConst(.glowy);
    const turn_length = comptime fixed.sub(Glowy.turn_px) / thrown_turns;
    const turn = @as(u32, @intCast(@divFloor(glowy.flown, turn_length))) % thrown_turns;
    const resting = shots.age[i] >= spec.speeds.len and !shots.homing(i);

    const facings = [_]SheetStrip.Dir{ .right, .down, .up };
    const per_facing: u32 = thrown_turns / facings.len;
    const look = skilltree.blade_gain(.glowy);
    const sword = art_player.sword;
    const facing = facings[turn / per_facing];
    const fast = !resting and Shots.speed_at(spec, shots.age[i]) >= thrown_fast;
    const turns = if (fast) sword.thrown_fast else sword.thrown;
    const frame = sword.frame(turns, null, look, facing, turn % per_facing) orelse return;
    const room = blade_room.room;
    const at = fixed.px_float(shots.pos[i]);
    const box = [2]f32{ @floatFromInt(frame.at[0]), @floatFromInt(frame.at[1]) };
    const x = at[0] - thrown_middle - @as(f32, @floatFromInt(room.left)) + box[0];
    const y = at[1] - thrown_middle - @as(f32, @floatFromInt(room.up)) + box[1];
    const sprite = cell.sprite(x, y, frame.cell, frame.w, frame.h);
    sorted.add_keyed(sprite, ground_key(shots, i));
}

const thrown_turns = 12;
const thrown_fast = fixed.sub(4);
// the blade's middle in its spec frames (assets/blades/glowy/thrown_<facing>.txt)
const thrown_middle = 24;

pub fn add_nova(sorted: *Sorted, ring: *const FxRing) void {
    if (ring.age >= FxRing.ticks) return;

    const frame = @as(usize, ring.age) * art_fx.nova.len / FxRing.ticks;
    const center = fixed.px_float(ring.at);
    const at = [2]f32{
        center[0] - 1.5 * layout.tile_px,
        center[1] - 1.5 * layout.tile_px - nova_lift,
    };
    var sheet_cell: layout.Cell = @bitCast(art_fx.nova[frame]);
    if (ring.kind == .fire) sheet_cell.tint = @backingInt(palette.Tint.burn);
    const sprite = cell.sprite(at[0], at[1], @bitCast(sheet_cell), 3, 3);
    sorted.add_keyed(cell.flat(sprite), center[1] + layout.tile_px);
}

// Glowy thrown and the headed rounds are drawn their own way: no frames
const shot_frames = std.EnumArray(Shots.Kind, []const u32).init(.{
    .inferno = &art_fx.inferno,
    .fire_ball = &art_fx.fire_ball,
    .glowy = &.{},
    .bullet = &.{},
    .pellet = &.{},
    .slug = &.{},
    .arrow = &.{},
    .light_arrow = &.{},
    .fan_arrow = &.{},
    .fan_ember_arrow = &.{},
    .fan_light_arrow = &.{},
    .piercing = &.{},
    .piercing_slow = &.{},
    .light_piercing = &.{},
});

test "effects: a flying shot is drawn on its box, every heading" {
    var game = Game.init_plain();
    const headings = [_]@Vector(2, i32){ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };
    for ([_]Shots.Kind{ .fire_ball, .inferno }) |kind| for (headings) |dir| {
        game.shots.n = 0;
        const at = fixed.from_px(.{ 200, 200 });
        game.shots.spawn(kind, .player, at, fixed.from_px(dir), 10);
        var buffers: Sorted.Buffers(64, 0) = .{};
        var sorted = buffers.sorted();
        add_shots(&sorted, &game);
        const sprite = sorted.items[0].s;
        const size: layout.Size = @bitCast(sprite.size);
        const tile: f32 = layout.tile_px;
        const width: f32 = @floatFromInt(size.w);
        const height: f32 = @floatFromInt(size.h);
        const middle = [2]f32{ sprite.x + tile * width / 2, sprite.y + tile * height / 2 };
        const box_middle = fixed.px_float(fixed.middle(game.shots.box(0)));
        try std.testing.expectEqual(box_middle[0], middle[0]);
        try std.testing.expectEqual(box_middle[1], middle[1]);
    };
}

test "effects: a nova or fire ring is drawn about its spot (it drew 256x off, at 0, 0)" {
    const half_px: @Vector(2, i32) = @splat(fixed.one / 2);
    const at = fixed.from_px(.{ 1000, 600 }) + half_px;
    for (std.enums.values(FxRing.Kind)) |kind| {
        var ring: FxRing = .{};
        ring.start(at, kind);
        var buffers: Sorted.Buffers(8, 0) = .{};
        var sorted = buffers.sorted();
        add_nova(&sorted, &ring);
        const sprite = sorted.items[0].s;
        try std.testing.expectEqual(1000 - 1.5 * layout.tile_px, sprite.x);
        try std.testing.expectEqual(600 - 1.5 * layout.tile_px - nova_lift, sprite.y);
    }
}

test "effects: a round or arrow shows the cell of its heading, mirrored, centred on the shot" {
    var game = Game.init_plain();
    const one = fixed.one;
    const cases = [_]struct { dir: @Vector(2, i32), heading: u32, flip: bool }{
        .{ .dir = .{ 0, -one }, .heading = 0, .flip = false },
        .{ .dir = .{ 181, -181 }, .heading = 2, .flip = false },
        .{ .dir = .{ -one, 0 }, .heading = 4, .flip = true },
        .{ .dir = .{ -237, 98 }, .heading = 5, .flip = true },
        .{ .dir = .{ 0, one }, .heading = 8, .flip = false },
    };
    const rounds = [_]Shots.Kind{ .bullet, .pellet, .arrow, .light_arrow, .piercing_slow };
    const strips = [_]SheetStrip{
        art_fx.bullet,
        art_fx.pellet,
        art_fx.arrow,
        art_fx.arrow_light,
        art_fx.piercing_ember,
    };
    for (rounds, strips) |kind, strip| for (cases) |case| {
        game.shots.n = 0;
        game.shots.spawn(kind, .player, fixed.from_px(.{ 200, 200 }), case.dir, 10);
        var buffers: Sorted.Buffers(8, 0) = .{};
        var sorted = buffers.sorted();
        add_shots(&sorted, &game);
        const sheet_cell: layout.Cell = @bitCast(sorted.items[0].s.cell);
        const want: layout.Cell = @bitCast(strip.cell(case.heading));
        try std.testing.expectEqual(want.tx, sheet_cell.tx);
        try std.testing.expectEqual(case.flip, sheet_cell.flip);
        const size: layout.Size = @bitCast(sorted.items[0].s.size);
        try std.testing.expectEqual(strip.w, size.w);
        const half: f32 = @floatFromInt(@as(u32, strip.w) * layout.tile_px / 2);
        try std.testing.expectEqual(200 - half, sorted.items[0].s.x);
    };
}
