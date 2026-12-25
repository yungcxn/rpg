//! tests: the player as drawn: strips, frames, poses, crescents and overlay cells per form

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../fight/combat.zig");
const class = @import("../fight/class.zig");
const Player = @import("../Player.zig");
const player_pace = @import("pace.zig");
const base_ink = @import("../art/base/ink.zig");
const art_player = @import("../art/player.zig");
const player_pack = @import("../art/player/pack.zig");
const stored = @import("../art/base/stored.zig");
const fight_blade = @import("../view/fight/blade.zig");
const blade_room = @import("blade_room");
const base_sheet = @import("../art/base/sheet.zig");
const art_form_wolf = @import("../art/form/wolf.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const Pose = @import("Pose.zig");
const Form = @import("Form.zig");
const fight_form = @import("../fight/form.zig");
const branch = @import("../fight/branch.zig");
const player_look = @import("look.zig");
const game_overworld = @import("../overworld.zig");
const solid = &game_overworld.grids.solid;

test "walk animation cycles six frames" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    var seen: [6]bool = @splat(false);
    for (0..6 * Player.walk_frame_ticks) |_| {
        player.update(.{ .x = 1 }, solid);
        seen[player_look.frame(&player)] = true;
    }
    for (seen) |s| try std.testing.expect(s);
}

test "the run shows its own strip, six frames at five ticks, the walk its own" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.update(.{ .x = 1, .run = true }, solid);
    try testing.expectEqual(Player.Mode.run, player.mode);
    try testing.expectEqual(art_player.run.get(.right), player_look.strip(&player));
    var seen: [6]bool = @splat(false);
    for (0..6 * Player.run_frame_ticks) |_| {
        player.update(.{ .x = 1, .run = true }, solid);
        seen[player_look.frame(&player)] = true;
    }
    for (seen) |s| try testing.expect(s);
    player.update(.{ .x = 1 }, solid);
    try testing.expectEqual(art_player.move.get(.right), player_look.strip(&player));
    player.form = .wolf;
    player.update(.{ .x = 1, .run = true }, solid);
    try testing.expectEqual(
        art_form_wolf.levels[0].look.run.get(.right),
        player_look.strip(&player),
    );
}

test "the wolf idles slower than the traveler" {
    var player = Player.init(fixed.from_px(game_overworld.built.spawn));
    player.form = .wolf;
    player.mode = .idle;
    player.mode_ticks = player_pace.idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 0), player_look.frame(&player));
    player.mode_ticks = Form.forms.get(.wolf).idle_ticks;
    try std.testing.expectEqual(@as(u32, 1), player_look.frame(&player));
    player.form = .human;
    player.mode_ticks = player_pace.idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 1), player_look.frame(&player));
}

test "drawn between ticks: even steps on a 180 hz display, no blend across a jump" {
    const testing = std.testing;
    // near the corner: at the start's px a float is as coarse as the tolerance
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    var last: ?f32 = null;
    for (0..10) |_| {
        player.update(.{ .x = 1 }, solid);
        for (0..3) |k| {
            const x = player_look.sprite_at(&player, @as(f32, @floatFromInt(k)) / 3).x;
            if (last) |l| try testing.expectApproxEqAbs(
                @as(f32, player_pace.walk_speed) / fixed.one / 3,
                x - l,
                1e-4,
            );
            last = x;
        }
    }
    player.place(fixed.from_px(.{ 10, 20 }));
    try testing.expectEqual(@as(f32, 10), player_look.sprite_at(&player, 0).x);
}

test "a hit flashes white for its first ticks, then the flinch pose shows" {
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.knock = .{ fixed.sub(3), 0 };
    try std.testing.expectEqual(art_player.hurt_flash.get(.down).tx, player_look.strip(&player).tx);
    player.knock = .{ fixed.sub(1), 0 };
    try std.testing.expectEqual(art_player.hurt.get(.down).tx, player_look.strip(&player).tx);
    player.knock = .{ fixed.sub(0.1), 0 };
    try std.testing.expect(!player.flinching());
}

test "a swing shows wind up, then the lunge through slash and contact, then recovers" {
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    const move_spec = class.spec(.hedgecutter, .light1);
    const out_end = move_spec.windup + move_spec.active;
    const mid_out = move_spec.windup + move_spec.active / 2;
    const want = [_][2]u32{
        .{ 0, 0 },       .{ move_spec.windup, 1 }, .{ mid_out, 1 },
        .{ out_end, 2 }, .{ out_end + 5, 3 },      .{ move_spec.total() - 1, 3 },
    };
    for (want) |w| {
        player.mode_ticks = w[0];
        try std.testing.expectEqual(w[1], player_look.frame(&player));
    }
}

test "a level's body stands on the figure's feet, a wide or tall strip's grows around them" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    const levels = player_pack.levels;
    const at = stored.stand(player_look.sprite(&player));
    for ([_]Player.Mode{ .idle, .walk, .run, .roll, .attack }) |mode| {
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            var bodies: [levels]?u16 = undefined;
            for (&bodies, 1..) |*body, level| {
                player.mode = mode;
                player.dir = dir;
                player.level = @intCast(level);
                const drawn = player_look.drawn(&player, player_look.sprite(&player));
                const size: layout.Size = @bitCast(drawn.size);
                const middle = drawn.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2;
                const bottom = drawn.y + @as(f32, @floatFromInt(size.h)) * layout.tile_px;
                try testing.expectEqual(at[0], middle + @as(f32, @floatFromInt(size.feet_x)));
                try testing.expectEqual(at[1], bottom - @as(f32, @floatFromInt(size.feet_up)));
                body.* = layout.body_of(drawn);
                try testing.expect(body.* != null);
            }
            // each level is another man to look at
            for (bodies[1..], bodies[0 .. levels - 1]) |one, before| {
                try testing.expect(one.? != before.?);
            }
        }
    }
    player.level = 1;
    player.mode = .idle;
    player.form = .wolf;
    const ws = player_look.sprite(&player);
    const wb = player_look.drawn(&player, ws);
    const size: layout.Size = @bitCast(wb.size);
    try testing.expectEqual(player_look.strip(&player).h, size.h);
    try testing.expectEqual(
        ws.y + 2 * layout.tile_px,
        wb.y + @as(f32, @floatFromInt(size.h)) * layout.tile_px,
    );
    try testing.expectEqual(
        ws.x + layout.tile_px,
        wb.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px / 2,
    );
}

test "every frame of every strip of his has a body at every level, his hands reach out from 3" {
    const testing = std.testing;
    @setEvalBranchQuota(10_000);
    var strips: std.ArrayList(SheetStrip.Strips) = .empty;
    defer strips.deinit(testing.allocator);
    inline for (.{ "idle", "move", "run", "roll", "hurt", "hurt_flash" }) |name| {
        try strips.append(testing.allocator, @field(art_player.look, name));
        for (art_player.ebur.in_hand) |look| {
            try strips.append(testing.allocator, @field(look, name));
        }
    }
    try strips.appendSlice(testing.allocator, &art_player.arcs.values);
    try strips.appendSlice(testing.allocator, &.{
        art_player.held,            art_player.lift,
        art_player.carry,           art_player.throw,
        art_player.read_fire,       art_player.read_thunder,
        art_player.read_glove,      art_player.kitty.idle_body,
        art_player.kitty.move_body, art_player.kitty.aim_body,
        art_player.kitty.run_body,  art_player.ebur.loose,
        art_player.ebur.walk,
    });
    for (std.enums.values(SheetStrip.Dir)) |dir| for (strips.items) |list| {
        const strip = list.get(dir);
        for (0..strip.frames) |frame| for (1..player_pack.levels + 1) |level| {
            const tile: layout.Cell = @bitCast(strip.cell(@intCast(frame)));
            const shown = player_pack.table.shown(@intCast(level), .{ tile.tx, tile.ty }) orelse
                return error.NoBody;
            if (level < 3) try testing.expectEqual(player_pack.Reach{}, shown.reach);
        };
    };
}

test "in a wide coat the blade goes out with the hand that holds it" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    player.dir = .up;
    player.move = .light2;
    const figure = player_look.sprite(&player);
    const at_first = fight_blade.held(&player, 0, figure).?;
    player.level = 5;
    const hand = player_look.reach(&player).hand;
    try testing.expectEqual([2]i8{ -3, 2 }, hand);
    const at_last = fight_blade.held(&player, 0, figure).?;
    try testing.expectEqual(at_first.x + @as(f32, @floatFromInt(hand[0])), at_last.x);
    try testing.expectEqual(at_first.y + @as(f32, @floatFromInt(hand[1])), at_last.y);
}

test "the chain shows its own arcs: swing, backhand, chop; the wolf keeps its claws" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    player.dir = .right;
    const shown = [_]SheetStrip.Arc{ .swing, .back, .chop, .thrust };
    for ([_]combat.Move{ .light1, .light2, .light3, .sprint_attack }, shown) |m, a| {
        player.move = m;
        try testing.expectEqual(art_player.arcs.get(a).get(.right), player_look.strip(&player));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(player.weapon), a),
            player_look.blade_block(&player),
        );
    }
    player.form = .wolf;
    try testing.expectEqual(
        art_form_wolf.levels[0].look.swing.get(.right),
        player_look.strip(&player),
    );
}

test "own frames: the second heavy sweeps wide, Glowy's stab lunges" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    player.dir = .up;
    const cases = [_]struct {
        w: combat.Weapon,
        m: combat.Move,
        a: SheetStrip.Arc,
    }{
        .{ .w = .hedgecutter, .m = .heavy2, .a = .sweep },
        .{ .w = .bridgebreaker, .m = .heavy2, .a = .sweep },
        .{ .w = .glowy, .m = .light4, .a = .stab },
        .{ .w = .glowy, .m = .heavy2, .a = .stab },
        .{ .w = .glowy, .m = .sprint_attack, .a = .thrust },
        .{ .w = .hedgecutter, .m = .light1, .a = .swing },
    };
    for (cases) |c| {
        player.weapon = c.w;
        player.move = c.m;
        try testing.expectEqual(art_player.arcs.get(c.a).get(.up), player_look.strip(&player));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(c.w), c.a),
            player_look.blade_block(&player),
        );
    }
    const sweep = art_player.sword.block(@backingInt(combat.Weapon.hedgecutter), .sweep);
    const wide = art_player.sword.block(@backingInt(combat.Weapon.bridgebreaker), .sweep);
    try testing.expect(!std.meta.eql(sweep, wide));
    for ([_]SheetStrip.Arc{ .swing, .back, .chop, .thrust }) |a| {
        const plain = art_player.sword.block(@backingInt(combat.Weapon.hedgecutter), a);
        try testing.expect(!std.meta.eql(sweep, plain));
        const stab = art_player.sword.block(@backingInt(combat.Weapon.glowy), .stab);
        try testing.expect(
            !std.meta.eql(stab, art_player.sword.block(@backingInt(combat.Weapon.glowy), a)),
        );
    }
}

test "the old blades' branch moves: their own bodies, blades and crescents" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    const cases = [_]struct {
        w: combat.Weapon,
        m: combat.Move,
        body: SheetStrip.Strips,
        a: SheetStrip.Arc,
    }{
        .{
            .w = .hedgecutter,
            .m = .back_cut,
            .body = art_player.arcs.get(.back_cut),
            .a = .back_cut,
        },
        .{ .w = .glowy, .m = .back_cut, .body = art_player.arcs.get(.back_cut), .a = .back_cut },
        .{ .w = .hedgecutter, .m = .side_cut, .body = art_player.arcs.get(.turn), .a = .turn },
        .{ .w = .glowy, .m = .side_cut, .body = art_player.arcs.get(.turn), .a = .turn },
        .{
            .w = .bridgebreaker,
            .m = .lunge,
            .body = art_player.arcs.get(.long_lunge),
            .a = .long_lunge,
        },
        .{ .w = .hedgecutter, .m = .late_light, .body = art_player.held, .a = .chop },
        .{ .w = .glowy, .m = .late_light, .body = art_player.held, .a = .chop },
    };
    for (cases) |c| for (std.enums.values(SheetStrip.Dir)) |d| {
        player.weapon = c.w;
        player.move = c.m;
        player.dir = d;
        try testing.expectEqual(c.body.get(d), player_look.strip(&player));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(c.w), c.a),
            player_look.blade_block(&player),
        );
    };
    for ([_]SheetStrip.Arc{ .back_cut, .turn }) |a| {
        try testing.expect(
            !std.meta.eql(art_player.sword.block(0, a), art_player.sword.block(2, a)),
        );
        try testing.expect(
            !std.meta.eql(art_player.sword.block(0, a), art_player.sword.block(0, .back)),
        );
    }
}

// the moves a class reaches: every plain move, and the branch moves its rows lead to
fn reached(w: combat.Weapon) std.EnumSet(combat.Move) {
    var out: std.EnumSet(combat.Move) = .full;
    for (branch.targets) |target| out.remove(target);
    for (std.enums.values(combat.Move)) |m| for (branch.of(
        w,
        m,
    )) |b| out.insert(b.to);
    return out;
}

test "every own crescent a reachable blade move shows is drawn, on the slash and contact only" {
    const testing = std.testing;
    for ([_]combat.Weapon{ .hedgecutter, .bridgebreaker, .glowy }) |w| {
        var moves = reached(w).iterator();
        while (moves.next()) |m| {
            const move_spec = class.spec(w, m);
            if (move_spec.smear == .baked or !move_spec.blade()) continue;
            const own = art_player.sword.smeared(
                @backingInt(w),
                move_spec.smear,
            ) orelse return error.NoSmear;
            const arc = Pose.poses.get(move_spec.motion).arc;
            const block = art_player.sword.block(@backingInt(w), arc);
            for (0..art_player.sword.looks) |l| for (std.enums.values(SheetStrip.Dir)) |d| {
                for (0..art_player.sword.frames) |f| {
                    const phase: u32 = @intCast(f);
                    const blade_look: art_player.sword.BladeLook = @intCast(l);
                    const shown = art_player.sword.frame(block, own, blade_look, d, phase) orelse
                        return error.NoBlade;
                    const plain = art_player.sword.frame(block, null, blade_look, d, phase) orelse
                        return error.NoBlade;
                    const smeared = phase >= 1 and phase <= 2;
                    try testing.expectEqual(smeared, shown.cell != plain.cell);
                    const cell: layout.Cell = @bitCast(shown.cell);
                    var drawn: u8 = 0;
                    for (0..shown.w) |x| for (0..shown.h) |y| {
                        if (!base_sheet.tile_empty(cell.tx + x, cell.ty + y)) drawn += 1;
                    };
                    try testing.expect(drawn > 0);
                }
            };
        }
    }
}

test "every move of every form and class shows frames its body strip has" {
    for (std.enums.values(combat.Weapon)) |w| for (std.enums.values(combat.Move)) |m| {
        const move_spec = class.spec(w, m);
        const move_pose = Pose.poses.get(move_spec.motion);
        for (std.enums.values(SheetStrip.Dir)) |d| for (move_pose.frames) |frame_index| {
            try std.testing.expect(frame_index < move_pose.body.get(d).frames);
        };
    };
    for (std.enums.values(fight_form.Id)) |id| {
        const form = Form.forms.get(id);
        if (form.weapon) |w| try std.testing.expect(@backingInt(w) >= class.in_hand);
    }
}

// a blade or smear inked on its blade cell's outer px row or column was cut there when drawn:
// its packed box at its place in the cell, the tiles on the cell's border checked
fn cut_sides(shown: art_player.sword.Shown) [4]bool {
    const cell: layout.Cell = @bitCast(shown.cell);
    const cell_tile = [2]usize{
        shown.at[0] / layout.tile_px,
        shown.at[1] / layout.tile_px,
    };
    const cell_tiles = [2]usize{
        blade_room.cell_px[0] / layout.tile_px,
        blade_room.cell_px[1] / layout.tile_px,
    };
    var sides = [4]bool{ false, false, false, false };
    for (0..shown.w) |x| for (0..shown.h) |y| {
        const tile = base_ink.tile(cell.tx + x, cell.ty + y);
        if (tile.x1 == 0) continue;
        if (cell_tile[0] + x == 0 and tile.x0 == 0) sides[0] = true;
        const right_edge = cell_tile[0] + x == cell_tiles[0] - 1;
        if (right_edge and tile.x1 == layout.tile_px) sides[1] = true;
        if (cell_tile[1] + y == 0 and tile.y0 == 0) sides[2] = true;
        const bottom_edge = cell_tile[1] + y == cell_tiles[1] - 1;
        if (bottom_edge and tile.y1 == layout.tile_px) sides[3] = true;
    };
    return sides;
}

test "no blade or smear any form or class shows is cut at its overlay cell's edge" {
    var hits: usize = 0;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    for (std.enums.values(fight_form.Id)) |id| for (std.enums.values(combat.Weapon)) |w| {
        player.form = id;
        player.weapon = w;
        const armed = Form.forms.get(id).weapon != null and w != .hedgecutter;
        if (player.fighter() == .strikes or armed) continue;
        var moves = reached(player.fighter()).iterator();
        while (moves.next()) |m| {
            player.move = m;
            for (0..art_player.sword.looks) |l| for (std.enums.values(SheetStrip.Dir)) |d| {
                for (0..art_player.sword.frames) |f| {
                    const phase: u32 = @intCast(f);
                    const blade_look: art_player.sword.BladeLook = @intCast(l);
                    const blade = player_look.blade_block(&player);
                    const shown = art_player.sword.frame(
                        blade,
                        player_look.smeared(&player),
                        blade_look,
                        d,
                        phase,
                    ) orelse
                        continue;
                    const cell: layout.Cell = @bitCast(shown.cell);
                    const sides = cut_sides(shown);
                    if (std.mem.allEqual(bool, &sides, false)) continue;
                    hits += 1;
                    std.debug.print("cut: {t} {t} {t} {t} phase {d} cell {d},{d}", .{
                        id, player.fighter(), m, d, phase, cell.tx, cell.ty,
                    });
                    for (sides, "lrud") |cut, side| if (cut) std.debug.print(" {c}", .{side});
                    std.debug.print("\n", .{});
                }
            };
        }
    };
    try std.testing.expectEqual(@as(usize, 0), hits);
}

test "a parry holds the overlay's wind up; a cast reads, flares; the howl rears, then howls" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    player.weapon = .hedgecutter;
    player.move = .parry;
    player.mode_ticks = player.spec().windup;
    try testing.expectEqual(@as(u32, 0), player.swing_phase());
    try testing.expectEqual(@as(u32, 0), player_look.frame(&player));
    for ([_]combat.Weapon{ .thunder, .fire }) |w| {
        player.weapon = w;
        player.move = .light1;
        player.mode_ticks = 0;
        try testing.expectEqual(@as(u32, 1), player_look.frame(&player));
        player.mode_ticks = player.spec().windup + 1;
        try testing.expectEqual(@as(u32, 2), player_look.frame(&player));
        player.move = .charge;
        player.mode_ticks = 40;
        try testing.expectEqual(@as(u32, 1), player_look.frame(&player));
    }
    player.form = .wolf;
    player.move = .howl;
    player.mode_ticks = player.spec().windup;
    try testing.expectEqual(@as(u32, 0), player.swing_phase());
    try testing.expectEqual(@as(u32, 1), player_look.frame(&player));
    try testing.expectEqual(art_form_wolf.levels[0].howl.get(.down), player_look.strip(&player));
}

test "the wolf's overlays: claws for its claws and howl, a two paw rake for the pounce" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    player.form = .wolf;
    for ([_]combat.Move{ .light1, .light2, .light3, .howl }) |m| {
        player.move = m;
        const claws = art_player.sword.block(art_player.sword.claws, .swing);
        try testing.expectEqual(claws, player_look.blade_block(&player));
    }
    for ([_]combat.Move{ .heavy, .charge, .charged }) |m| {
        player.move = m;
        try testing.expectEqual(art_player.sword.pounce, player_look.blade_block(&player));
    }
    player.form = .human;
    player.move = .heavy;
    try testing.expectEqual(
        art_player.sword.block(@backingInt(player.weapon), .chop),
        player_look.blade_block(&player),
    );
}

test "the wolf draws the cells of the skill tree's scariness level in every action" {
    inline for (0..8) |scariness| {
        const cells = art_form_wolf.at(scariness);
        var player = Player.init(fixed.from_px(game_overworld.built.spawn));
        player.form = .wolf;
        player.scariness = scariness;
        player.mode = .idle;
        try std.testing.expectEqual(cells.look.idle.get(.down), player_look.strip(&player));
        player.mode = .roll;
        try std.testing.expectEqual(cells.look.roll.get(.down), player_look.strip(&player));
        player.mode = .morph;
        try std.testing.expectEqual(cells.morph, player_look.strip(&player));
        player.mode = .attack;
        player.move = .howl;
        try std.testing.expectEqual(cells.howl.get(.down), player_look.strip(&player));
        player.move = .heavy;
        try std.testing.expectEqual(cells.pounce.get(.down), player_look.strip(&player));
        player.move = .light1;
        try std.testing.expectEqual(cells.look.swing.get(.down), player_look.strip(&player));
    }
}

test "every mode of every form shows a frame its strip has, the whole dash through" {
    for (std.enums.values(fight_form.Id)) |id| {
        // his frames are the store's (player/form/test_pirate.zig)
        if (id == .pirate) continue;
        var player = Player.init(fixed.from_px(game_overworld.built.spawn));
        player.form = id;
        player.update(.{ .press = .roll, .x = 1 }, solid);
        var seen: [16]bool = @splat(false);
        const frames = player_look.strip(&player).frames;
        while (player.mode == .roll) : (player.update(.{ .x = 1 }, solid)) {
            try std.testing.expect(player_look.frame(&player) < player_look.strip(&player).frames);
            seen[player_look.frame(&player)] = true;
        }
        var shown: usize = 0;
        for (seen) |s| shown += @intFromBool(s);
        try std.testing.expectEqual(@as(usize, frames), shown);
    }
}

test "Fallow's charged spin draws its whirl's ring on every turn, the spin's frames round it" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.mode = .attack;
    player.weapon = .fallow;
    player.move = .charged;
    const move_spec = player.spec();
    const class_index = player_look.blade_class(&player);
    const whirl = art_player.sword.whirl(class_index).?;
    const spin = art_player.sword.block(class_index, .spin);
    for (0..move_spec.windup + move_spec.active + move_spec.recover) |k| {
        player.mode_ticks = @intCast(k);
        const want = if (move_spec.out(player.mode_ticks)) whirl else spin;
        try testing.expectEqual(want, player_look.blade_block(&player));
    }
    player.move = .charge;
    player.mode_ticks = move_spec.windup;
    try testing.expectEqual(spin, player_look.blade_block(&player));
    player.weapon = .hedgecutter;
    try testing.expectEqual(null, art_player.sword.whirl(player_look.blade_class(&player)));
}

test "ebur: the bow body by level, its light over it past the first, none while flinching" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.weapon = .ebur;
    player.mode = .attack;
    player.move = .light1;
    player.dir = .right;
    const first = art_player.ebur.loose.get(.right);
    try testing.expectEqual(first, player_look.strip(&player));
    try testing.expectEqual(null, player_look.glow(&player, player_look.sprite(&player)));
    player.gain = 2;
    const top = player_look.strip(&player);
    const placed = player_look.sprite(&player);
    try testing.expectEqual(first.ty + 2 * art_player.ebur.level_rows, top.ty);
    const lit: layout.Cell = @bitCast(player_look.glow(&player, placed).?.cell);
    try testing.expect(lit.glow);
    try testing.expectEqual(@as(u32, top.ty) + art_player.ebur.glow_rows, lit.ty);
    player.knock = .{ fixed.sub(4.0), 0 };
    try testing.expect(player.flinching());
    try testing.expectEqual(null, player_look.glow(&player, placed));
}

test "ebur: carried at idle, walk, run and the flinch per level, lit past the first; bare else" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.weapon = .ebur;
    player.dir = .left;
    const in_hand = &art_player.ebur.in_hand;
    try testing.expectEqual(in_hand[0].idle.get(.left), player_look.strip(&player));
    try testing.expectEqual(null, player_look.glow(&player, player_look.sprite(&player)));
    player.gain = 1;
    player.mode = .walk;
    try testing.expectEqual(in_hand[1].move.get(.left), player_look.strip(&player));
    try testing.expectEqual(
        in_hand[0].move.get(.left).ty + art_player.ebur.level_rows,
        player_look.strip(&player).ty,
    );
    try testing.expect(player_look.glow(&player, player_look.sprite(&player)) != null);
    player.mode = .run;
    try testing.expectEqual(in_hand[1].run.get(.left), player_look.strip(&player));
    player.mode = .roll;
    try testing.expectEqual(art_player.roll.get(.left), player_look.strip(&player));
    try testing.expectEqual(null, player_look.glow(&player, player_look.sprite(&player)));
    player.mode = .idle;
    player.knock = .{ fixed.sub(4.0), 0 };
    try testing.expectEqual(in_hand[1].hurt_flash.get(.left), player_look.strip(&player));
    try testing.expectEqual(null, player_look.glow(&player, player_look.sprite(&player)));
    player.knock = .{ 0, 0 };
    player.weapon = .hedgecutter;
    try testing.expectEqual(art_player.idle.get(.left), player_look.strip(&player));
}

test "ebur: the wind up draws nock, half, full; off a held draw the release starts full" {
    const testing = std.testing;
    var player = Player.init(fixed.from_px(.{ 100, 100 }));
    player.weapon = .ebur;
    player.mode = .attack;
    player.move = .light1;
    const windup = player.spec().windup;
    var last: u32 = 0;
    for (0..windup) |tick| {
        player.mode_ticks = @intCast(tick);
        const shown = player_look.frame(&player);
        try testing.expect(shown >= last and shown <= 2);
        last = shown;
    }
    try testing.expectEqual(@as(u32, 2), last);
    player.mode_ticks = windup;
    try testing.expectEqual(@as(u32, 3), player_look.frame(&player));
    player.move = .light2;
    player.mode_ticks = 0;
    try testing.expectEqual(@as(u32, 2), player_look.frame(&player));
}

test "every move of every set of the vampire draws a frame of his own at every body level" {
    for (std.enums.values(@FieldType(@FieldType(Player, "sets"), "set"))) |set| {
        var player = Player.init(fixed.from_px(game_overworld.built.spawn));
        player.form = .vampire;
        player.sets.set = set;
        player.mode = .attack;
        for (1..4) |coat| for (std.enums.values(combat.Move)) |move| {
            player.coat = @intCast(coat);
            player.move = move;
            // a move the set does not have is the hedgecutter's, never pressed
            const motion = player.spec().motion;
            if (motion == class.spec(.hedgecutter, move).motion) continue;
            const body = player_look.drawn(&player, player_look.sprite(&player));
            const size: layout.Size = @bitCast(body.size);
            try std.testing.expect(size.h == 2 and size.w >= 1 and size.w <= 3);
        };
    }
}
