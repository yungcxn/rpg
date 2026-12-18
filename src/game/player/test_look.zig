//! tests: the player as drawn: strips, frames, poses, crescents and overlay cells per form

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_class = @import("../fight/class.zig");
const Player = @import("../Player.zig");
const pace = @import("pace.zig");
const art_base_ink = @import("../art/base/ink.zig");
const art_player = @import("../art/player.zig");
const blade_room = @import("blade_room");
const art_base_sheet = @import("../art/base/sheet.zig");
const art_form_wolf = @import("../art/form/wolf.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const Pose = @import("Pose.zig");
const Form = @import("Form.zig");
const fight_form = @import("../fight/form.zig");
const fight_branch = @import("../fight/branch.zig");
const look = @import("look.zig");
const overworld = &@import("../overworld.zig").baked;

test "walk animation cycles six frames" {
    var player = Player.init(overworld.spawn);
    var seen: [6]bool = @splat(false);
    for (0..6 * Player.walk_frame_ticks) |_| {
        player.update(.{ .x = 1 }, &overworld.solid);
        seen[look.frame(&player)] = true;
    }
    for (seen) |s| try std.testing.expect(s);
}

test "the run shows its own strip, six frames at five ticks, the walk its own" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    player.update(.{ .x = 1, .run = true }, &overworld.solid);
    try testing.expectEqual(Player.Mode.run, player.mode);
    try testing.expectEqual(art_player.run.get(.right), look.strip(&player));
    var seen: [6]bool = @splat(false);
    for (0..6 * Player.run_frame_ticks) |_| {
        player.update(.{ .x = 1, .run = true }, &overworld.solid);
        seen[look.frame(&player)] = true;
    }
    for (seen) |s| try testing.expect(s);
    player.update(.{ .x = 1 }, &overworld.solid);
    try testing.expectEqual(art_player.move.get(.right), look.strip(&player));
    player.form = .wolf;
    player.update(.{ .x = 1, .run = true }, &overworld.solid);
    try testing.expectEqual(art_form_wolf.levels[0].look.run.get(.right), look.strip(&player));
}

test "the wolf idles slower than the traveler" {
    var player = Player.init(overworld.spawn);
    player.form = .wolf;
    player.mode = .idle;
    player.mode_ticks = pace.idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 0), look.frame(&player));
    player.mode_ticks = Form.forms.get(.wolf).idle_ticks;
    try std.testing.expectEqual(@as(u32, 1), look.frame(&player));
    player.form = .human;
    player.mode_ticks = pace.idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 1), look.frame(&player));
}

test "drawn between ticks: even steps on a 180 hz display, no blend across a jump" {
    const testing = std.testing;
    var player = Player.init(overworld.spawn);
    var last: ?f32 = null;
    for (0..10) |_| {
        player.update(.{ .x = 1 }, &overworld.solid);
        for (0..3) |k| {
            const x = look.sprite_at(&player, @as(f32, @floatFromInt(k)) / 3).x;
            if (last) |l| try testing.expectApproxEqAbs(
                @as(f32, pace.walk_speed) / engine_fixed.one / 3,
                x - l,
                1e-4,
            );
            last = x;
        }
    }
    player.place(engine_fixed.from_floats(.{ 10, 20 }));
    try testing.expectEqual(@as(f32, 10), look.sprite_at(&player, 0).x);
}

test "a hit flashes white for its first ticks, then the flinch pose shows" {
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.knock = .{ engine_fixed.sub(3), 0 };
    try std.testing.expectEqual(art_player.hurt_flash.get(.down).tx, look.strip(&player).tx);
    player.knock = .{ engine_fixed.sub(1), 0 };
    try std.testing.expectEqual(art_player.hurt.get(.down).tx, look.strip(&player).tx);
    player.knock = .{ engine_fixed.sub(0.1), 0 };
    try std.testing.expect(!player.flinching());
}

test "a swing shows wind up, then the lunge through slash and contact, then recovers" {
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    const move_spec = fight_class.spec(.hedgecutter, .light1);
    const out_end = move_spec.windup + move_spec.active;
    const mid_out = move_spec.windup + move_spec.active / 2;
    const want = [_][2]u32{
        .{ 0, 0 },       .{ move_spec.windup, 1 }, .{ mid_out, 1 },
        .{ out_end, 2 }, .{ out_end + 5, 3 },      .{ move_spec.total() - 1, 3 },
    };
    for (want) |w| {
        player.mode_ticks = w[0];
        try std.testing.expectEqual(w[1], look.frame(&player));
    }
}

test "a wide or tall strip's body grows around the same feet and center" {
    const testing = std.testing;
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    player.dir = .right;
    const sprite = look.sprite(&player);
    const b = look.drawn(&player, sprite);
    const w = @as(engine_shader_layout.Size, @bitCast(b.size)).w;
    try testing.expectEqual(art_player.swing.get(.right).w, w);
    try testing.expect(w > 1);
    const wf: f32 = @floatFromInt(w);
    const drawn_middle = b.x + wf * engine_shader_layout.tile_px / 2;
    try testing.expectEqual(sprite.x + engine_shader_layout.tile_px / 2, drawn_middle);
    try testing.expectEqual(sprite.y, b.y);
    player.mode = .idle;
    try testing.expectEqual(look.sprite(&player), look.drawn(&player, look.sprite(&player)));
    player.form = .wolf;
    const ws = look.sprite(&player);
    const wb = look.drawn(&player, ws);
    const size: engine_shader_layout.Size = @bitCast(wb.size);
    try testing.expectEqual(look.strip(&player).h, size.h);
    try testing.expectEqual(
        ws.y + 2 * engine_shader_layout.tile_px,
        wb.y + @as(f32, @floatFromInt(size.h)) * engine_shader_layout.tile_px,
    );
    try testing.expectEqual(
        ws.x + engine_shader_layout.tile_px,
        wb.x + @as(f32, @floatFromInt(size.w)) * engine_shader_layout.tile_px / 2,
    );
}

test "the chain shows its own arcs: swing, backhand, chop; the wolf keeps its claws" {
    const testing = std.testing;
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    player.dir = .right;
    const shown = [_]EngineSheetStrip.Arc{ .swing, .back, .chop, .thrust };
    for ([_]fight_combat.Move{ .light1, .light2, .light3, .sprint_attack }, shown) |m, a| {
        player.move = m;
        try testing.expectEqual(art_player.arcs.get(a).get(.right), look.strip(&player));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(player.weapon), a),
            look.blade_block(&player),
        );
    }
    player.form = .wolf;
    try testing.expectEqual(art_form_wolf.levels[0].look.swing.get(.right), look.strip(&player));
}

test "own frames: the second heavy sweeps wide, Glowy's stab lunges" {
    const testing = std.testing;
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    player.dir = .up;
    const cases = [_]struct {
        w: fight_combat.Weapon,
        m: fight_combat.Move,
        a: EngineSheetStrip.Arc,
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
        try testing.expectEqual(art_player.arcs.get(c.a).get(.up), look.strip(&player));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(c.w), c.a),
            look.blade_block(&player),
        );
    }
    const sweep = art_player.sword.block(@backingInt(fight_combat.Weapon.hedgecutter), .sweep);
    const wide = art_player.sword.block(@backingInt(fight_combat.Weapon.bridgebreaker), .sweep);
    try testing.expect(!std.meta.eql(sweep, wide));
    for ([_]EngineSheetStrip.Arc{ .swing, .back, .chop, .thrust }) |a| {
        const plain = art_player.sword.block(@backingInt(fight_combat.Weapon.hedgecutter), a);
        try testing.expect(!std.meta.eql(sweep, plain));
        const stab = art_player.sword.block(@backingInt(fight_combat.Weapon.glowy), .stab);
        try testing.expect(
            !std.meta.eql(stab, art_player.sword.block(@backingInt(fight_combat.Weapon.glowy), a)),
        );
    }
}

test "the old blades' branch moves: their own bodies, blades and crescents" {
    const testing = std.testing;
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    const cases = [_]struct {
        w: fight_combat.Weapon,
        m: fight_combat.Move,
        body: EngineSheetStrip.Strips,
        a: EngineSheetStrip.Arc,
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
    for (cases) |c| for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        player.weapon = c.w;
        player.move = c.m;
        player.dir = d;
        try testing.expectEqual(c.body.get(d), look.strip(&player));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(c.w), c.a),
            look.blade_block(&player),
        );
    };
    for ([_]EngineSheetStrip.Arc{ .back_cut, .turn }) |a| {
        try testing.expect(
            !std.meta.eql(art_player.sword.block(0, a), art_player.sword.block(2, a)),
        );
        try testing.expect(
            !std.meta.eql(art_player.sword.block(0, a), art_player.sword.block(0, .back)),
        );
    }
}

// the moves a class reaches: every plain move, and the branch moves its rows lead to
fn reached(w: fight_combat.Weapon) std.EnumSet(fight_combat.Move) {
    var out: std.EnumSet(fight_combat.Move) = .full;
    for (fight_branch.targets) |target| out.remove(target);
    for (std.enums.values(fight_combat.Move)) |m| for (fight_branch.of(
        w,
        m,
    )) |b| out.insert(b.to);
    return out;
}

test "every own crescent a reachable blade move shows is drawn, on the slash and contact only" {
    const testing = std.testing;
    for ([_]fight_combat.Weapon{ .hedgecutter, .bridgebreaker, .glowy }) |w| {
        var moves = reached(w).iterator();
        while (moves.next()) |m| {
            const move_spec = fight_class.spec(w, m);
            if (move_spec.smear == .baked or !move_spec.blade()) continue;
            const own = art_player.sword.smeared(
                @backingInt(w),
                move_spec.smear,
            ) orelse return error.NoSmear;
            const arc = Pose.poses.get(move_spec.motion).arc;
            const block = art_player.sword.block(@backingInt(w), arc);
            for (0..art_player.sword.looks) |l| for (std.enums.values(EngineSheetStrip.Dir)) |d| {
                for (0..art_player.sword.frames) |f| {
                    const phase: u32 = @intCast(f);
                    const blade_look: art_player.sword.BladeLook = @intCast(l);
                    const shown = art_player.sword.frame(block, own, blade_look, d, phase) orelse
                        return error.NoBlade;
                    const plain = art_player.sword.frame(block, null, blade_look, d, phase) orelse
                        return error.NoBlade;
                    const smeared = phase >= 1 and phase <= 2;
                    try testing.expectEqual(smeared, shown.cell != plain.cell);
                    const cell: engine_shader_layout.Cell = @bitCast(shown.cell);
                    var drawn: u8 = 0;
                    for (0..shown.w) |x| for (0..shown.h) |y| {
                        if (!art_base_sheet.tile_empty(cell.tx + x, cell.ty + y)) drawn += 1;
                    };
                    try testing.expect(drawn > 0);
                }
            };
        }
    }
}

test "every move of every form and class shows frames its body strip has" {
    for (std.enums.values(fight_combat.Weapon)) |w| for (std.enums.values(fight_combat.Move)) |m| {
        const move_spec = fight_class.spec(w, m);
        const move_pose = Pose.poses.get(move_spec.motion);
        for (std.enums.values(EngineSheetStrip.Dir)) |d| for (move_pose.frames) |frame_index| {
            try std.testing.expect(frame_index < move_pose.body.get(d).frames);
        };
    };
    for (std.enums.values(fight_form.Id)) |id| {
        const form = Form.forms.get(id);
        if (form.weapon) |w| try std.testing.expect(@backingInt(w) >= fight_class.in_hand);
    }
}

// a blade or smear inked on its blade cell's outer px row or column was cut there when drawn:
// its packed box at its place in the cell, the tiles on the cell's border checked
fn cut_sides(shown: art_player.sword.Shown) [4]bool {
    const cell: engine_shader_layout.Cell = @bitCast(shown.cell);
    const cell_tile = [2]usize{
        shown.at[0] / engine_shader_layout.tile_px,
        shown.at[1] / engine_shader_layout.tile_px,
    };
    const cell_tiles = [2]usize{
        blade_room.cell_px[0] / engine_shader_layout.tile_px,
        blade_room.cell_px[1] / engine_shader_layout.tile_px,
    };
    var sides = [4]bool{ false, false, false, false };
    for (0..shown.w) |x| for (0..shown.h) |y| {
        const tile = art_base_ink.tile(cell.tx + x, cell.ty + y);
        if (tile.x1 == 0) continue;
        if (cell_tile[0] + x == 0 and tile.x0 == 0) sides[0] = true;
        const right_edge = cell_tile[0] + x == cell_tiles[0] - 1;
        if (right_edge and tile.x1 == engine_shader_layout.tile_px) sides[1] = true;
        if (cell_tile[1] + y == 0 and tile.y0 == 0) sides[2] = true;
        const bottom_edge = cell_tile[1] + y == cell_tiles[1] - 1;
        if (bottom_edge and tile.y1 == engine_shader_layout.tile_px) sides[3] = true;
    };
    return sides;
}

test "no blade or smear any form or class shows is cut at its overlay cell's edge" {
    var hits: usize = 0;
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    for (std.enums.values(fight_form.Id)) |id| for (std.enums.values(fight_combat.Weapon)) |w| {
        player.form = id;
        player.weapon = w;
        const armed = Form.forms.get(id).weapon != null and w != .hedgecutter;
        if (player.fighter() == .strikes or armed) continue;
        var moves = reached(player.fighter()).iterator();
        while (moves.next()) |m| {
            player.move = m;
            for (0..art_player.sword.looks) |l| for (std.enums.values(EngineSheetStrip.Dir)) |d| {
                for (0..art_player.sword.frames) |f| {
                    const phase: u32 = @intCast(f);
                    const blade_look: art_player.sword.BladeLook = @intCast(l);
                    const blade = look.blade_block(&player);
                    const shown = art_player.sword.frame(
                        blade,
                        look.smeared(&player),
                        blade_look,
                        d,
                        phase,
                    ) orelse
                        continue;
                    const cell: engine_shader_layout.Cell = @bitCast(shown.cell);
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
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    player.weapon = .hedgecutter;
    player.move = .parry;
    player.mode_ticks = player.spec().windup;
    try testing.expectEqual(@as(u32, 0), player.swing_phase());
    try testing.expectEqual(@as(u32, 0), look.frame(&player));
    for ([_]fight_combat.Weapon{ .thunder, .fire }) |w| {
        player.weapon = w;
        player.move = .light1;
        player.mode_ticks = 0;
        try testing.expectEqual(@as(u32, 1), look.frame(&player));
        player.mode_ticks = player.spec().windup + 1;
        try testing.expectEqual(@as(u32, 2), look.frame(&player));
        player.move = .charge;
        player.mode_ticks = 40;
        try testing.expectEqual(@as(u32, 1), look.frame(&player));
    }
    player.form = .wolf;
    player.move = .howl;
    player.mode_ticks = player.spec().windup;
    try testing.expectEqual(@as(u32, 0), player.swing_phase());
    try testing.expectEqual(@as(u32, 1), look.frame(&player));
    try testing.expectEqual(art_form_wolf.levels[0].howl.get(.down), look.strip(&player));
}

test "the wolf's overlays: claws for its claws and howl, a two paw rake for the pounce" {
    const testing = std.testing;
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    player.form = .wolf;
    for ([_]fight_combat.Move{ .light1, .light2, .light3, .howl }) |m| {
        player.move = m;
        const claws = art_player.sword.block(art_player.sword.claws, .swing);
        try testing.expectEqual(claws, look.blade_block(&player));
    }
    for ([_]fight_combat.Move{ .heavy, .charge, .charged }) |m| {
        player.move = m;
        try testing.expectEqual(art_player.sword.pounce, look.blade_block(&player));
    }
    player.form = .human;
    player.move = .heavy;
    try testing.expectEqual(
        art_player.sword.block(@backingInt(player.weapon), .chop),
        look.blade_block(&player),
    );
}

test "the wolf draws the cells of the skill tree's scariness level in every action" {
    inline for (0..8) |scariness| {
        const cells = art_form_wolf.at(scariness);
        var player = Player.init(overworld.spawn);
        player.form = .wolf;
        player.scariness = scariness;
        player.mode = .idle;
        try std.testing.expectEqual(cells.look.idle.get(.down), look.strip(&player));
        player.mode = .roll;
        try std.testing.expectEqual(cells.look.roll.get(.down), look.strip(&player));
        player.mode = .morph;
        try std.testing.expectEqual(cells.morph, look.strip(&player));
        player.mode = .attack;
        player.move = .howl;
        try std.testing.expectEqual(cells.howl.get(.down), look.strip(&player));
        player.move = .heavy;
        try std.testing.expectEqual(cells.pounce.get(.down), look.strip(&player));
        player.move = .light1;
        try std.testing.expectEqual(cells.look.swing.get(.down), look.strip(&player));
    }
}

test "every mode of every form shows a frame its strip has, the whole dash through" {
    for (std.enums.values(fight_form.Id)) |id| {
        var player = Player.init(overworld.spawn);
        player.form = id;
        player.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        var seen: [16]bool = @splat(false);
        const frames = look.strip(&player).frames;
        while (player.mode == .roll) : (player.update(.{ .x = 1 }, &overworld.solid)) {
            try std.testing.expect(look.frame(&player) < look.strip(&player).frames);
            seen[look.frame(&player)] = true;
        }
        var shown: usize = 0;
        for (seen) |s| shown += @intFromBool(s);
        try std.testing.expectEqual(@as(usize, frames), shown);
    }
}

test "Fallow's charged spin draws its whirl's ring on every turn, the spin's frames round it" {
    const testing = std.testing;
    var player = Player.init(engine_fixed.from_floats(.{ 100, 100 }));
    player.mode = .attack;
    player.weapon = .fallow;
    player.move = .charged;
    const move_spec = player.spec();
    const class = look.blade_class(&player);
    const whirl = art_player.sword.whirl(class).?;
    const spin = art_player.sword.block(class, .spin);
    for (0..move_spec.windup + move_spec.active + move_spec.recover) |k| {
        player.mode_ticks = @intCast(k);
        const want = if (move_spec.out(player.mode_ticks)) whirl else spin;
        try testing.expectEqual(want, look.blade_block(&player));
    }
    player.move = .charge;
    player.mode_ticks = move_spec.windup;
    try testing.expectEqual(spin, look.blade_block(&player));
    player.weapon = .hedgecutter;
    try testing.expectEqual(null, art_player.sword.whirl(look.blade_class(&player)));
}
