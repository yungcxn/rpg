//! the coils of a spin under a foe, whoever gave it: they turn with it, one is lost at a bump

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Spin = @import("../../../entity/Status/Spin.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const coil = @import("../../../art/form/cyborg/drill/coil.zig");
const Scratch = @import("../../../art/form/cyborg/Scratch.zig");
const foe = @import("../../../system/weapon/foe.zig");
const Purse = @import("Purse.zig");
const Cover = @import("drill/Cover.zig");
const columns = @import("drill/columns.zig");
const view_mob = @import("../../mob.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");
const float = cyborg_ink.float;

/// what is past it is not drawn: grooves go first, then the foes last in the list
pub const max_sprites = 1000;

const frame_ticks = 2;
const over = 0.02;
const small_root = 7.5;
const big_root = 13;
const window = [2]usize{ 96, 96 };

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    // begin sets what it reads: a default would copy its whole 100 KB
    var layer: Layer = undefined;
    layer.begin(cam);
    var purse: Purse = .{ .sorted = sorted, .layer = &layer, .left = max_sprites };
    draws(&purse, game, cam, view);
}

fn draws(purse: *Purse, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const spin = &game.statuses.spin;
    const layer = purse.layer;
    var scratch: Scratch = undefined;
    for (&spin.bumps, 0..) |*bump, k| {
        const age = (game.tick -| bump.tick) / frame_ticks;
        if (!bump.live or age >= coil.bump_frames) continue;
        const at = [2]f64{ bump.at[0], bump.at[1] };
        begin(&scratch, at);
        coil.bump(layer.pen(), &scratch, at, age, .{
            .left = bump.left,
            .level = @min(bump.left, 2),
            .seed = k,
            .ground = at[1],
            .floor = at[1] + 16,
        });
        pays(purse, bump.at[1] + 2);
    }
    for (0..game.mobs.n) |i| {
        if (!spin.runs(.mob(i)) or !game.mobs.alive(i)) continue;
        const body = view_mob.sprite(game, i);
        if (!cull.casts_in(body, cam, view)) continue;
        const big = !foe.light(&game.mobs, i);
        const whirl = &spin.whirls[i + 1];
        const feet = fixed.px_float(game.mobs.feet(i));
        const at = [2]f64{ feet[0], feet[1] };
        const how: coil.Coils = .{
            .at = at,
            // a big one is turned a quarter for two at most: the third only lasts longer
            .stacks = if (big) @min(2, spin.stacks[i + 1]) else spin.stacks[i + 1],
            .turn = if (whirl.rate > 0) whirl.turn else float(game.tick) * still_turns,
            .wound = whirl.wound / frame_ticks,
            .stack_age = (Spin.stack_ticks - spin.left[i + 1]) / frame_ticks,
            .root = if (big) @as(f64, big_root) else small_root,
            .floor = at[1] + 16,
        };
        // it stands in them: its body hides most of their far half
        var cover: Cover = undefined;
        cover.begin();
        begin(&scratch, at);
        coil.coils(layer.pen(), &scratch, how, .front);
        cover.add(layer);
        pays(purse, cull.feet(body) + over);
        var stands = body;
        stands.y -= @round(whirl.perch);
        cover.add_body(layer, stands, 1);
        begin(&scratch, at);
        coil.coils(layer.pen(), &scratch, how, .behind);
        cover.hides(layer);
        pays(purse, cull.feet(body) - over);
    }
    for (&spin.grooves, 0..) |*groove, k| {
        const age = game.tick -| groove.tick;
        if (groove.stacks == 0 or age >= Spin.groove_ticks) continue;
        const from = [2]f64{ groove.from[0], groove.from[1] };
        const to = [2]f64{ groove.to[0], groove.to[1] };
        coil.groove(layer.pen(), from, to, age / frame_ticks, k, groove.stacks);
    }
    pays(purse, @floatFromInt(layer.corner[1]));
}

fn pays(purse: *Purse, key: f32) void {
    columns.pay(purse, key);
    purse.pay(key, max_sprites, .{});
}

// radians a tick the coils go round one that only stands turned
const still_turns = 0.2;

fn begin(scratch: *Scratch, at: [2]f64) void {
    scratch.begin(.{ at[0] - window[0] / 2, at[1] - window[1] / 2 }, window);
}

test "coils: a crowd that whirls and bumps stays within its sprites, the player a man" {
    const t = std.testing;
    const test_wheel = @import("../../../system/weapon/test_wheel.zig");
    const test_util = @import("../../../system/test_util.zig");
    const spun = @import("../../../system/weapon/spun.zig");
    var buffers: Sorted.Buffers(4096, 0) = .{};
    var game: Game = Game.init();
    game.mobs.n = 0;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    const near: [8][2]i32 = .{
        .{ 24, 0 },  .{ 50, 4 },  .{ 76, -6 },  .{ 30, 30 },
        .{ 56, 34 }, .{ 82, 28 }, .{ 40, -30 }, .{ 66, -34 },
    };
    test_wheel.placed(&game, .crab, 8, near);
    for (0..8) |i| spun.give(game.make_scene(), i, .{ .stacks = 3, .way = .{ 0.6, 0.2 } });
    var most: usize = 0;
    var held: usize = 0;
    var short: usize = 0;
    var layer: Layer = undefined;
    for (0..260) |_| {
        for (0..8) |i| game.mobs.hp[i] = 10_000;
        game.step(.empty);
        const at = game.player.drawn_at(0);
        var sorted = buffers.sorted();
        const cam: [2]f32 = .{ at[0] - 160, at[1] - 90 };
        layer.begin(cam);
        var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = max_sprites };
        draws(&purse, &game, cam, .{ 320, 180 });
        short += @intFromBool(purse.short > 0);
        most = @max(most, sorted.n);
        held += @intFromBool(sorted.n > 100);
    }
    errdefer std.debug.print("M coils {d}, {d} ticks, {d} short\n", .{ most, held, short });
    try t.expect(game.player.form == .human);
    try t.expectEqual(0, short);
    try t.expect(most > max_sprites / 3 and held > 100);
    for (&game.statuses.spin.stacks) |*stacks| stacks.* = 0;
    for (0..300) |_| game.step(.empty);
    var sorted = buffers.sorted();
    add(&sorted, &game, .{ 0, 0 }, .{ 320, 180 });
    try t.expectEqual(0, sorted.n);
}
