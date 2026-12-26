//! the breath a foe has lost: with every pant a torn wisp a second left, up from its eyes

const std = @import("std");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Status = @import("../../../entity/Status.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const cyborg_arms = @import("arms.zig");
const cyborg_breath = @import("../../../art/form/cyborg/breath.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const key_bias = @import("../../key_bias.zig");
const view_mob = @import("../../mob.zig");
const float = cyborg_ink.float;

const second = 60;
const pant = 30;
// the next wisp of a pant leaves this many ticks after the one before, this far beside it
const apart_ticks = 4;
const apart_px = 7;
// foes past these go without
const most_foes = 8;
const most_a_foe = 110;

pub const max_sprites = most_foes * most_a_foe;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    // begin sets what it reads: a default would copy its whole 100 KB
    var layer: Layer = undefined;
    var foes: usize = 0;
    for (0..game.mobs.n) |i| {
        const left = game.statuses.breath.left[@backingInt(Status.Carrier.mob(i))];
        if (left == 0 or !game.mobs.alive(i)) continue;
        const body = view_mob.sprite(game, i);
        var held = body;
        cyborg_arms.lift(game, i, &held);
        // none while it flies: on the coils of its spin it still stands
        const perched = body.y - @round(game.statuses.spin.whirls[i + 1].perch);
        const flies = held.y != body.y and held.y != perched;
        if (flies or !cull.casts_in(body, cam, view)) continue;
        if (foes == most_foes) return;
        foes += 1;
        const at = game.mobs.drawn_at(i) - @Vector(2, f32){ 0, body.y - held.y };
        const eye = view_mob.eye.get(game.mobs.kind[i]);
        layer.begin(cam);
        pants(layer.pen(), .{ at[0] + eye[0], at[1] + eye[1] - eye[2] }, left, i);
        layer.put(sorted, cull.feet(body) + key_bias.lit);
    }
}

fn pants(pen: anytype, mouth: [2]f64, left: u16, seed: usize) void {
    const age = pant - 1 - (left - 1) % pant;
    const born = left + age;
    const count = std.math.divCeil(usize, born, second) catch unreachable;
    for (0..count) |k| {
        const since = cyborg_ink.since(age, k * apart_ticks) orelse continue;
        const side = apart_px * (float(k) - float(count - 1) / 2);
        cyborg_breath.wisp(pen, mouth, since / 2, side, k + seed + born / pant);
    }
}

test "wisps: one a second left, in their sprites; the last pant ends as the breath is back" {
    const t = std.testing;
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var most: [4]usize = @splat(0);
    for (1..3 * second + 1) |left| {
        var sorted = buffers.sorted();
        layer.begin(.{ 0, 0 });
        pants(layer.pen(), .{ 100, 60 }, @intCast(left), 0);
        layer.put(&sorted, 0);
        const seconds = (left + second - 1) / second;
        most[seconds] = @max(most[seconds], sorted.n);
    }
    try t.expect(0 < most[1] and most[1] < most[2] and most[2] < most[3]);
    try t.expect(most[3] <= most_a_foe and most[3] * 3 > most_a_foe * 2);
}

test "wisps: one without breath pants on the coils of its spin too, up where its mouth is" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    const spun = @import("../../../system/weapon/spun.zig");
    var buffers: Sorted.Buffers(max_sprites, 0) = .{};
    var tops: [2]f32 = undefined;
    for ([_]u8{ 0, 3 }, &tops) |stacks, *top| {
        var game: Game = Game.init();
        _ = test_util.mob_target(&game, 60);
        spun.give(game.make_scene(), 0, .{ .stacks = stacks });
        for (0..40) |_| game.step(.empty);
        game.mobs.face[0] = .{ 0, 256 };
        const at = fixed.px_float(game.mobs.feet(0));
        game.statuses.breath.left[1] = 40;
        var sorted = buffers.sorted();
        add(&sorted, &game, .{ at[0] - 160, at[1] - 90 }, .{ 320, 180 });
        try t.expect(sorted.n > 3);
        top.* = at[1];
        for (sorted.items[0..sorted.n]) |item| top.* = @min(top.*, item.s.y);
        top.* -= at[1];
    }
    errdefer std.debug.print("M {any}\n", .{tops});
    try t.expect(tops[1] < tops[0] - 6);
}
