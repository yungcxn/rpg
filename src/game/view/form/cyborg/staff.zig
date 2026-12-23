//! the cyborg's staff as drawn on the world

const std = @import("std");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../../fight/combat.zig");
const layout = @import("engine:shader/layout.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const shaft = @import("../../../art/form/cyborg/staff/shaft.zig");
const hand_grip = @import("hand_grip.zig");
const hands_staff = @import("../../../art/form/cyborg/hands/staff.zig");

/// the most sprites a frame, the test below finds the worst
pub const max_sprites = 400;

const over_body = 0.02;

// a pose's angle as he faces, 0 ahead and -90 up, and where along the staff his hand is
const Held = struct { deg: f64, slide: f64 };

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    if (player.in_hand() != .staff or player.mode != .attack) return;
    draw(layer, body, player.dir, player.gain, player.move, player.mode_ticks);
    // away from the viewer the staff is before him: his back hides its near end
    layer.put(sorted, if (player.dir == .up) feet_key - over_body else feet_key + over_body);
}

fn draw(
    layer: *Layer,
    body: layout.Sprite,
    dir: SheetStrip.Dir,
    level: usize,
    move: combat.Move,
    ticks: u32,
) void {
    const held = held_at(move, ticks) orelse return;
    const fist = hand_grip.at(.staff, &hands_staff.hands, .fist, body, dir) orelse return;
    const pen = layer.pen();
    var scratch: Scratch = undefined;
    const window = 128;
    scratch.begin(.{ fist[0] - window / 2, fist[1] - window / 2 }, .{ window, window });
    const flat = dir == .right or dir == .left;
    const feet = hand_grip.feet_of(body)[1];
    // seen from the side its lower end stands in the ground
    const floor = if (flat) feet + 7 else feet + window;
    const deg = hand_grip.turned(dir, held.deg);
    const look: shaft.Look = .{ .level = level, .floor = floor };
    _ = shaft.locked(pen, &scratch, fist, deg, held.slide, look);
    if (dir != .up) hand_grip.close(pen, body, fist);
    const spec_windup = 10;
    if (move != .light1 or ticks < spec_windup) return;
    const ahead = dir.ahead();
    const along: [2]f64 = .{ ahead[0], ahead[1] };
    const from: [2]f64 = .{ fist[0] + along[0] * 24, fist[1] + along[1] * 24 };
    shaft.lance(pen, from, along, 44, (ticks - spec_windup) / 2, 4, level);
}

fn held_at(move: combat.Move, ticks: u32) ?Held {
    if (move != .light1) return null;
    if (ticks < 10) return .{ .deg = -12, .slide = 8 };
    if (ticks < 14) return .{ .deg = 0, .slide = -9 };
    return .{ .deg = 0, .slide = -10 };
}

test "staff: every tick, facing and level within its sprites, none with another body" {
    const t = std.testing;
    const art_form_cyborg_staff = @import("../../../art/form/cyborg/staff.zig");
    const cell = @import("engine:sheet/cell.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites * 2, 0) = .{};
    var most: usize = 0;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (0..3) |level| for (0..30) |ticks| {
        const strip = art_form_cyborg_staff.stab.strips.get(dir);
        const frame = art_form_cyborg_staff.stab.beats[
            SheetStrip.beat_at(art_form_cyborg_staff.stab.beats, @intCast(ticks))
        ].frame;
        const tile = cell.at(strip.tx + frame * arm_band.cell, strip.ty);
        const body = cell.sprite(100, 60, tile, arm_band.cell, arm_band.cell);
        var sorted = buffers.sorted();
        layer.begin(.{ 0, 0 });
        draw(&layer, body, dir, level, .light1, @intCast(ticks));
        layer.put(&sorted, 0);
        try t.expect(sorted.n > 0);
        most = @max(most, sorted.n);
    };
    try t.expect(most <= max_sprites and most * 2 > max_sprites);
    layer.begin(.{ 0, 0 });
    draw(&layer, cell.sprite(100, 60, cell.at(0, 26), 3, 3), .down, 0, .light1, 3);
    var none = buffers.sorted();
    layer.put(&none, 0);
    try t.expectEqual(@as(usize, 0), none.n);
}
