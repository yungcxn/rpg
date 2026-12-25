//! the butcher's poses by what he does, the hook on its chain, his two halves and the skull

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const fixed = @import("engine:fixed.zig");
const palette = @import("palette");
const game_fx_particle = @import("../../fx/particle.zig");
const Sorted = @import("engine:Sorted.zig");
const trig = @import("engine:trig.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const mob_pack = @import("../../art/mob/pack.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_butcher = @import("../../entity/mob/butcher.zig");
const fight_mob_butcher = @import("../../system/fight/mob/butcher.zig");
const chain_links = @import("../chain_links.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.butcher);
const LooseFrame = posed.LooseOf(.butcher);
const Stance = posed.Stance(.butcher);
const End = fight_mob_butcher.End;

pub const eye = [3]f32{ 16, 30, 38 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const runs = 2;
/// the chain in two runs and the hook
pub const max_sprites = runs * chain_links.max_sprites + 1 + smear_dots;

const step_ticks = 16;
// a blow or a throw is held so long, then he stands
const holds_ticks = 20;
const shakes_ticks = 8;
const folds_ticks = 16;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const thrown = mobs.strike(i).thrown;
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const comes: f32 = if (timer < shakes_ticks) shiver else 0;
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = if (steps) .walk2 else .walk1 },
        // the hook goes round overhead; for the horns he leans back with the cleaver put away
        .windup => .{ .pose = if (thrown) .wind else .pull2, .dx = comes },
        .lunge, .open, .stagger => .{ .pose = if (thrown) .throw else .gore },
        .recover => .{ .pose = recovers(mobs, i) },
        .own => switch (entity_mob_butcher.phase_of(mobs, i)) {
            .stalks, .throws, .returns => .{ .pose = .walk1 },
            .hauls => hauling(mobs, i),
            .rears => if (entity_mob_butcher.gapes(mobs, i))
                .{ .pose = .rear, .dx = comes }
            else
                .{ .pose = .pull2 },
            .reels => .{
                .pose = if (timer > folds_ticks) .rear else .walk1,
                .dx = if (timer > folds_ticks) shiver else 0,
            },
        },
        .down => .{ .pose = .walk1, .loose = ending(End.gone(mobs, i)) },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

fn recovers(mobs: *const Mobs, i: usize) Pose {
    if (entity_mob_butcher.phase_of(mobs, i) == .returns) return .throw;
    const strike = mobs.strike(i);
    const holds = !strike.thrown and mobs.timer[i] + holds_ticks > strike.recover;
    return if (holds) .gore else .walk1;
}

fn hauling(mobs: *const Mobs, i: usize) Stance {
    if (!entity_mob_butcher.jerks(mobs, i)) return .{ .pose = .throw };
    return .{ .pose = if (entity_mob_butcher.pull_of(mobs, i) % 2 == 0) .pull1 else .pull2 };
}

const tear_opens = 6;
const tear_wide = 14;
const leans = End.tears + 5;
const topples = End.tears + 11;

fn ending(gone: u16) ?LooseFrame {
    if (gone < tear_opens) return null;
    if (gone < tear_wide) return .tear1;
    if (gone < End.tears) return .tear2;
    if (gone < leans) return .apart;
    if (gone < topples) return .falls1;
    return if (gone < End.lands) .falls2 else .halves;
}

// px from his feet his fist holds the chain at (draw.py HAND)
const Hands = std.EnumArray(Pose, [2]f32);
const hands = std.EnumArray(mob_pack.Facing, Hands).init(.{
    .right = .init(.{
        .walk1 = .{ 17, -24 },
        .walk2 = .{ 17, -26 },
        .wind = .{ 18, -40 },
        .throw = .{ 27, -23 },
        .pull1 = .{ 20, -21 },
        .pull2 = .{ 19, -21 },
        .rear = .{ 19, -42 },
        .gore = .{ -6, -8 },
    }),
    .down = .init(.{
        .walk1 = .{ 16, -14 },
        .walk2 = .{ 17, -15 },
        .wind = .{ 15, -44 },
        .throw = .{ 9, -9 },
        .pull1 = .{ -2, -6 },
        .pull2 = .{ 4, -6 },
        .rear = .{ 20, -43 },
        .gore = .{ 25, -21 },
    }),
    .up = .init(.{
        .walk1 = .{ -16, -14 },
        .walk2 = .{ -17, -15 },
        .wind = .{ -15, -44 },
        .throw = .{ -12, -42 },
        .pull1 = .{ 11, -39 },
        .pull2 = .{ -12, -39 },
        .rear = .{ -20, -43 },
        .gore = .{ -25, -21 },
    }),
});

fn hand_at(mobs: *const Mobs, i: usize, stood: Stance) [2]f32 {
    const way = posed.drawn_way(mobs, i);
    const hand = hands.get(posed.facing_of(way)).get(stood.pose);
    const feet = posed.feet_at(mobs, i);
    const side: f32 = if (way == .left) -1 else 1;
    return .{ feet[0] + stood.dx + side * hand[0], feet[1] + hand[1] };
}

/// the hook where it is, on its chain; his skull at his end
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    if (mobs.state[i] == .down) return add_skull(sorted, mobs, i, feet);
    const hand = hand_at(mobs, i, stance(seen, i));
    if (mobs.state[i] == .windup and mobs.strike(i).thrown)
        return add_whirl(sorted, hand, entity_mob_butcher.hook.windup - mobs.timer[i], feet[1]);
    const phase = entity_mob_butcher.phase_of(mobs, i);
    const slack: f32 = switch (phase) {
        .throws => 1,
        .returns => 5,
        .hauls => if (entity_mob_butcher.jerks(mobs, i)) 0 else 3,
        .stalks, .rears, .reels => return,
    };
    const ground = fixed.px_float(mobs.own.of(i).place);
    const held = phase == .hauls and seen.player.grip != null;
    const lift = if (held) seen.player.hop_lift() else 0;
    const hook = [2]f32{ ground[0], ground[1] - fight_mob_butcher.chest - lift };
    // away from the eye the chain runs behind him
    const key = if (posed.drawn_way(mobs, i) == .up) ground[1] else @max(ground[1], feet[1]);
    add_chain(sorted, hand, hook, slack, key + key_bias.sword_front);
}

const overlap = 0.05;

fn add_chain(sorted: *Sorted, hand: [2]f32, hook: [2]f32, slack: f32, key: f32) void {
    const middle = [2]f32{ (hand[0] + hook[0]) / 2, (hand[1] + hook[1]) / 2 + slack };
    // the second run starts a link back: no gap where they meet
    const back_a_link = [2]f32{
        middle[0] - (hook[0] - hand[0]) * overlap,
        middle[1] - (hook[1] - hand[1]) * overlap,
    };
    for ([_][2][2]f32{ .{ hand, middle }, .{ back_a_link, hook } }) |run| {
        chain_links.add(sorted, .{ .hand = run[0], .head = run[1], .sag = slack / 4 }, 0, key);
    }
    const drawn = posed.loose(.butcher, .hook, hook, 0);
    const back = hook[0] < hand[0];
    sorted.add_keyed(cell.flat(if (back) posed.mirrored(drawn, hook[0]) else drawn), key);
}

const whirl_from = 9;
const whirl_wide = 18;
const whirl_out = 8;
const whirl_squash = 0.42;

// round over his head, faster and faster
fn add_whirl(sorted: *Sorted, hand: [2]f32, gone: u16, ground: f32) void {
    const ticks: f32 = @floatFromInt(gone);
    const whole: f32 = entity_mob_butcher.hook.windup;
    const angle = ticks * (0.3 + 0.2 * ticks / whole);
    const reach = whirl_from + (whirl_wide - whirl_from) * @min(1, ticks / whirl_out);
    const key = ground + key_bias.sword_front;
    // the way it came shines after it
    for (1..@max(1, @min(gone, smear_dots))) |back| {
        const was = angle - smear_gap * @as(f32, @floatFromInt(back));
        const tone = smear_tones[back * smear_tones.len / smear_dots];
        const dot = game_fx_particle.shape_cell(.blob, tone, true);
        const at = round_hand(hand, was, reach);
        const origin = game_fx_particle.origin;
        const drawn = cell.sprite(at[0] - origin[0], at[1] - origin[1], dot, 1, 1);
        sorted.add_keyed(cell.unlit(cell.flat(drawn)), key);
    }
    add_chain(sorted, hand, round_hand(hand, angle, reach), 0, key);
}

const smear_dots = 22;
const smear_gap = 0.085;
const smear_tones = [_]palette.Color{ .snow, .sand, .sky };

fn round_hand(hand: [2]f32, angle: f32, reach: f32) [2]f32 {
    return .{
        @floatCast(hand[0] + trig.cos(angle) * reach),
        @floatCast(hand[1] + trig.sin(angle) * reach * whirl_squash),
    };
}

// the skull hangs in the air a moment, drops between his halves and goes dark
const skull_from = 34;
const skull_waits = End.tears + 5;
const skull_falls = 0.32;
const dark_from = End.tears + 34;
const skull_lies = 3;

fn add_skull(sorted: *Sorted, mobs: *const Mobs, i: usize, feet: [2]f32) void {
    const gone = End.gone(mobs, i);
    if (gone < End.tears) return;
    const fell: f32 = @floatFromInt(gone -| skull_waits);
    const high = @max(0, skull_from - skull_falls * fell * fell);
    const blinks = gone >= dark_from or (gone + 8 >= dark_from and gone % 4 < 2);
    const drawn = posed.loose(
        .butcher,
        if (blinks) .skull_dark else .skull,
        .{ feet[0], feet[1] + skull_lies },
        high,
    );
    const left = posed.drawn_way(mobs, i) == .left;
    const skull = if (left) posed.mirrored(drawn, feet[0]) else drawn;
    sorted.add_keyed(skull, feet[1] + skull_lies + key_bias.lit);
}

test "his end only goes on: the seam, apart, down, and the halves stay" {
    var last: usize = 0;
    for (0..entity_mob_butcher.row.death + 1) |gone| {
        const frame = ending(@intCast(gone)) orelse continue;
        try std.testing.expect(@backingInt(frame) >= last);
        last = @backingInt(frame);
    }
    try std.testing.expectEqual(@backingInt(LooseFrame.halves), last);
}

test "a whole fight is drawn, hauled from every side and to his end, within his most sprites" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const game_overworld = @import("../../overworld.zig");
    const test_util = @import("../../system/test_util.zig");
    for ([_][2]i32{ .{ 90, 0 }, .{ -90, 0 }, .{ 0, 90 }, .{ 0, -90 } }) |off| {
        var game = Game.init_plain();
        test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.butcher});
        game.solid = .empty;
        const mobs = &game.mobs;
        mobs.state[0] = .chase;
        test_util.feet_at(&game, mobs.feet(0) + fixed.from_px(off));
        var chained: usize = 0;
        for (0..700) |_| {
            game.step(.empty);
            if (mobs.alive(0) and entity_mob_butcher.gapes(mobs, 0)) {
                _ = mobs.hit(0, game.player.feet_middle(), 1, 0);
            }
            if (mobs.shield[0].hot()) _ = mobs.hit(0, game.player.feet_middle(), 1, 0);
            var buffers: Sorted.Buffers(max_sprites + 1, 1) = .{};
            var sorted = buffers.sorted();
            const seen: MobSeen = .{
                .mobs = mobs,
                .statuses = &game.statuses,
                .tick = game.tick,
                .player = &game.player,
                .grip = game.grip,
            };
            _ = posed.sprite(.butcher, mobs, 0, stance(seen, 0));
            add(&sorted, seen, 0);
            try t.expect(sorted.n <= max_sprites);
            if (sorted.n > 20) chained += 1;
        }
        try t.expect(chained > 20);
    }
}
