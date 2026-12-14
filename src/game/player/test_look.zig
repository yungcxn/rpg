//! tests: the player as drawn: strips, frames, poses, crescents and overlay cells per form

const std = @import("std");
const combat = @import("../fight/combat.zig");
const Player = @import("../Player.zig");
const art_ink = @import("../art/base/ink.zig");
const art_player = @import("../art/player.zig");
const blade_room = @import("blade_room");
const art_sheet = @import("../art/base/sheet.zig");
const art_wolf = @import("../art/forms/wolf.zig");
const engine = @import("engine");
const Pose = @import("Pose.zig");
const Form = @import("Form.zig");
const branches = @import("../fight/branches.zig");
const look = @import("look.zig");
const overworld = &@import("../world/overworld.zig").baked;

test "walk animation cycles six frames" {
    var p = Player.init(overworld.spawn);
    var seen: [6]bool = @splat(false);
    for (0..6 * Player.walk_frame_ticks) |_| {
        p.update(.{ .x = 1 }, &overworld.solid);
        seen[look.frame(&p)] = true;
    }
    for (seen) |s| try std.testing.expect(s);
}

test "the run shows its own strip, six frames at five ticks, the walk its own" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .x = 1, .run = true }, &overworld.solid);
    try testing.expectEqual(Player.Mode.run, p.mode);
    try testing.expectEqual(art_player.run.get(.right), look.strip(&p));
    var seen: [6]bool = @splat(false);
    for (0..6 * Player.run_frame_ticks) |_| {
        p.update(.{ .x = 1, .run = true }, &overworld.solid);
        seen[look.frame(&p)] = true;
    }
    for (seen) |s| try testing.expect(s);
    p.update(.{ .x = 1 }, &overworld.solid);
    try testing.expectEqual(art_player.move.get(.right), look.strip(&p));
    p.form = .wolf;
    p.update(.{ .x = 1, .run = true }, &overworld.solid);
    try testing.expectEqual(art_wolf.level_1.look.run.get(.right), look.strip(&p));
}

test "the wolf idles slower than the traveler" {
    var p = Player.init(overworld.spawn);
    p.form = .wolf;
    p.mode = .idle;
    p.mode_ticks = Player.idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 0), look.frame(&p));
    p.mode_ticks = Form.forms.get(.wolf).idle_ticks;
    try std.testing.expectEqual(@as(u32, 1), look.frame(&p));
    p.form = .human;
    p.mode_ticks = Player.idle_frame_ticks;
    try std.testing.expectEqual(@as(u32, 1), look.frame(&p));
}

test "drawn between ticks: even steps on a 180 hz display, no blend across a jump" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    var last: ?f32 = null;
    for (0..10) |_| {
        p.update(.{ .x = 1 }, &overworld.solid);
        for (0..3) |k| {
            const x = look.sprite_at(&p, @as(f32, @floatFromInt(k)) / 3).x;
            if (last) |l| try testing.expectApproxEqAbs(
                @as(f32, Player.walk_speed) / 3,
                x - l,
                1e-4,
            );
            last = x;
        }
    }
    p.place(.{ 10, 20 });
    try testing.expectEqual(@as(f32, 10), look.sprite_at(&p, 0).x);
}

test "a hit flashes white for its first ticks, then the flinch pose shows" {
    var p = Player.init(.{ 100, 100 });
    p.knock = .{ 3, 0 };
    try std.testing.expectEqual(art_player.hurt_flash.get(.down).tx, look.strip(&p).tx);
    p.knock = .{ 1, 0 };
    try std.testing.expectEqual(art_player.hurt.get(.down).tx, look.strip(&p).tx);
    p.knock = .{ 0.1, 0 };
    try std.testing.expect(!p.flinching());
}

test "a swing shows wind up, then the lunge through slash and contact, then recovers" {
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    const s = combat.spec(.hedgecutter, .light1);
    const out_end = s.windup + s.active;
    const want = [_][2]u32{
        .{ 0, 0 },       .{ s.windup, 1 },    .{ s.windup + s.active / 2, 1 },
        .{ out_end, 2 }, .{ out_end + 5, 3 }, .{ s.total() - 1, 3 },
    };
    for (want) |w| {
        p.mode_ticks = w[0];
        try std.testing.expectEqual(w[1], look.frame(&p));
    }
}

test "a wide or tall strip's body grows around the same feet and center" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .right;
    const s = look.sprite(&p);
    const b = look.drawn(&p, s);
    const w = @as(engine.layout.Size, @bitCast(b.size)).w;
    try testing.expectEqual(art_player.swing.get(.right).w, w);
    try testing.expect(w > 1);
    const wf: f32 = @floatFromInt(w);
    try testing.expectEqual(s.x + engine.layout.tile_px / 2, b.x + wf * engine.layout.tile_px / 2);
    try testing.expectEqual(s.y, b.y);
    p.mode = .idle;
    try testing.expectEqual(look.sprite(&p), look.drawn(&p, look.sprite(&p)));
    p.form = .wolf;
    const ws = look.sprite(&p);
    const wb = look.drawn(&p, ws);
    const size: engine.layout.Size = @bitCast(wb.size);
    try testing.expectEqual(look.strip(&p).h, size.h);
    try testing.expectEqual(
        ws.y + 2 * engine.layout.tile_px,
        wb.y + @as(f32, @floatFromInt(size.h)) * engine.layout.tile_px,
    );
    try testing.expectEqual(
        ws.x + engine.layout.tile_px,
        wb.x + @as(f32, @floatFromInt(size.w)) * engine.layout.tile_px / 2,
    );
}

test "the chain shows its own arcs: swing, backhand, chop; the wolf keeps its claws" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .right;
    const shown = [_]engine.Strip.Arc{ .swing, .back, .chop, .thrust };
    for ([_]combat.Move{ .light1, .light2, .light3, .sprint_attack }, shown) |m, a| {
        p.move = m;
        try testing.expectEqual(art_player.arcs.get(a).get(.right), look.strip(&p));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(p.weapon), a),
            look.blade_block(&p),
        );
    }
    p.form = .wolf;
    try testing.expectEqual(art_wolf.level_1.look.swing.get(.right), look.strip(&p));
}

test "own frames: the second heavy sweeps wide, Glowy's stab lunges" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .up;
    const cases = [_]struct { w: combat.Weapon, m: combat.Move, a: engine.Strip.Arc }{
        .{ .w = .hedgecutter, .m = .heavy2, .a = .sweep },
        .{ .w = .bridgebreaker, .m = .heavy2, .a = .sweep },
        .{ .w = .glowy, .m = .light4, .a = .stab },
        .{ .w = .glowy, .m = .heavy2, .a = .stab },
        .{ .w = .glowy, .m = .sprint_attack, .a = .thrust },
        .{ .w = .hedgecutter, .m = .light1, .a = .swing },
    };
    for (cases) |c| {
        p.weapon = c.w;
        p.move = c.m;
        try testing.expectEqual(art_player.arcs.get(c.a).get(.up), look.strip(&p));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(c.w), c.a),
            look.blade_block(&p),
        );
    }
    const sweep = art_player.sword.block(@backingInt(combat.Weapon.hedgecutter), .sweep);
    const wide = art_player.sword.block(@backingInt(combat.Weapon.bridgebreaker), .sweep);
    try testing.expect(!std.meta.eql(sweep, wide));
    for ([_]engine.Strip.Arc{ .swing, .back, .chop, .thrust }) |a| {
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
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    const cases = [_]struct {
        w: combat.Weapon,
        m: combat.Move,
        body: engine.Strip.Strips,
        a: engine.Strip.Arc,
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
    for (cases) |c| for (std.enums.values(engine.Strip.Dir)) |d| {
        p.weapon = c.w;
        p.move = c.m;
        p.dir = d;
        try testing.expectEqual(c.body.get(d), look.strip(&p));
        try testing.expectEqual(
            art_player.sword.block(@backingInt(c.w), c.a),
            look.blade_block(&p),
        );
    };
    for ([_]engine.Strip.Arc{ .back_cut, .turn }) |a| {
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
    for (branches.targets) |t| out.remove(t);
    for (std.enums.values(combat.Move)) |m| for (branches.of(w, m)) |b| out.insert(b.to);
    return out;
}

test "every own crescent a reachable blade move shows is drawn, on the slash and contact only" {
    const testing = std.testing;
    for ([_]combat.Weapon{ .hedgecutter, .bridgebreaker, .glowy }) |w| {
        var it = reached(w).iterator();
        while (it.next()) |m| {
            const s = combat.spec(w, m);
            if (s.smear == .baked or !s.blade()) continue;
            const own = art_player.sword.smeared(
                @backingInt(w),
                s.smear,
            ) orelse return error.NoSmear;
            const b = art_player.sword.block(@backingInt(w), Pose.poses.get(s.motion).arc);
            for (0..art_player.sword.looks) |l| for (std.enums.values(engine.Strip.Dir)) |d| {
                for (0..art_player.sword.frames) |f| {
                    const phase: u32 = @intCast(f);
                    const blade_look: art_player.sword.BladeLook = @intCast(l);
                    const shown = art_player.sword.frame(b, own, blade_look, d, phase) orelse
                        return error.NoBlade;
                    const plain = art_player.sword.frame(b, null, blade_look, d, phase) orelse
                        return error.NoBlade;
                    const smeared = phase >= 1 and phase <= 2;
                    try testing.expectEqual(smeared, shown.cell != plain.cell);
                    const cell: engine.layout.Cell = @bitCast(shown.cell);
                    var drawn: u8 = 0;
                    for (0..shown.w) |x| for (0..shown.h) |y| {
                        if (!art_sheet.tile_empty(cell.tx + x, cell.ty + y)) drawn += 1;
                    };
                    try testing.expect(drawn > 0);
                }
            };
        }
    }
}

test "every move of every form and class shows frames its body strip has" {
    for (std.enums.values(combat.Weapon)) |w| for (std.enums.values(combat.Move)) |m| {
        const s = combat.spec(w, m);
        const p = Pose.poses.get(s.motion);
        for (std.enums.values(engine.Strip.Dir)) |d| for (p.frames) |f| {
            try std.testing.expect(f < p.body.get(d).frames);
        };
    };
    for (std.enums.values(Form.FormId)) |id| {
        const f = Form.forms.get(id);
        if (f.weapon) |w| try std.testing.expect(@backingInt(w) >= combat.in_hand);
    }
}

// a blade or smear inked on its blade cell's outer px row or column was cut there when drawn:
// its packed box at its place in the cell, the tiles on the cell's border checked
fn cut_sides(shown: art_player.sword.Shown) [4]bool {
    const cell: engine.layout.Cell = @bitCast(shown.cell);
    const at = [2]usize{ shown.at[0] / engine.layout.tile_px, shown.at[1] / engine.layout.tile_px };
    const cell_tiles = [2]usize{
        blade_room.cell_px[0] / engine.layout.tile_px,
        blade_room.cell_px[1] / engine.layout.tile_px,
    };
    var sides = [4]bool{ false, false, false, false };
    for (0..shown.w) |x| for (0..shown.h) |y| {
        const t = art_ink.tile(cell.tx + x, cell.ty + y);
        if (t.x1 == 0) continue;
        if (at[0] + x == 0 and t.x0 == 0) sides[0] = true;
        if (at[0] + x == cell_tiles[0] - 1 and t.x1 == engine.layout.tile_px) sides[1] = true;
        if (at[1] + y == 0 and t.y0 == 0) sides[2] = true;
        if (at[1] + y == cell_tiles[1] - 1 and t.y1 == engine.layout.tile_px) sides[3] = true;
    };
    return sides;
}

test "no blade or smear any form or class shows is cut at its overlay cell's edge" {
    var hits: usize = 0;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    for (std.enums.values(Form.FormId)) |id| for (std.enums.values(combat.Weapon)) |w| {
        p.form = id;
        p.weapon = w;
        const armed = Form.forms.get(id).weapon != null and w != .hedgecutter;
        if (p.fighter() == .strikes or armed) continue;
        var it = reached(p.fighter()).iterator();
        while (it.next()) |m| {
            p.move = m;
            for (0..art_player.sword.looks) |l| for (std.enums.values(engine.Strip.Dir)) |d| {
                for (0..art_player.sword.frames) |f| {
                    const phase: u32 = @intCast(f);
                    const blade_look: art_player.sword.BladeLook = @intCast(l);
                    const blade = look.blade_block(&p);
                    const shown = art_player.sword.frame(
                        blade,
                        look.smeared(&p),
                        blade_look,
                        d,
                        phase,
                    ) orelse
                        continue;
                    const cell: engine.layout.Cell = @bitCast(shown.cell);
                    const sides = cut_sides(shown);
                    if (std.mem.allEqual(bool, &sides, false)) continue;
                    hits += 1;
                    std.debug.print("cut: {t} {t} {t} {t} phase {d} cell {d},{d}", .{
                        id, p.fighter(), m, d, phase, cell.tx, cell.ty,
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
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.weapon = .hedgecutter;
    p.move = .parry;
    p.mode_ticks = p.spec().windup;
    try testing.expectEqual(@as(u32, 0), p.swing_phase());
    try testing.expectEqual(@as(u32, 0), look.frame(&p));
    for ([_]combat.Weapon{ .thunder, .fire }) |w| {
        p.weapon = w;
        p.move = .light1;
        p.mode_ticks = 0;
        try testing.expectEqual(@as(u32, 1), look.frame(&p));
        p.mode_ticks = p.spec().windup + 1;
        try testing.expectEqual(@as(u32, 2), look.frame(&p));
        p.move = .charge;
        p.mode_ticks = 40;
        try testing.expectEqual(@as(u32, 1), look.frame(&p));
    }
    p.form = .wolf;
    p.move = .howl;
    p.mode_ticks = p.spec().windup;
    try testing.expectEqual(@as(u32, 0), p.swing_phase());
    try testing.expectEqual(@as(u32, 1), look.frame(&p));
    try testing.expectEqual(art_wolf.level_1.howl.get(.down), look.strip(&p));
}

test "the wolf's overlays: claws for its claws and howl, a two paw rake for the pounce" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.form = .wolf;
    for ([_]combat.Move{ .light1, .light2, .light3, .howl }) |m| {
        p.move = m;
        const claws = art_player.sword.block(art_player.sword.claws, .swing);
        try testing.expectEqual(claws, look.blade_block(&p));
    }
    for ([_]combat.Move{ .heavy, .charge, .charged }) |m| {
        p.move = m;
        try testing.expectEqual(art_player.sword.pounce, look.blade_block(&p));
    }
    p.form = .human;
    p.move = .heavy;
    try testing.expectEqual(
        art_player.sword.block(@backingInt(p.weapon), .chop),
        look.blade_block(&p),
    );
}

test "the wolf draws the cells of the skill tree's scariness level in every action" {
    inline for (0..8) |scariness| {
        const cells = art_wolf.at(scariness);
        var p = Player.init(overworld.spawn);
        p.form = .wolf;
        p.scariness = scariness;
        p.mode = .idle;
        try std.testing.expectEqual(cells.look.idle.get(.down), look.strip(&p));
        p.mode = .roll;
        try std.testing.expectEqual(cells.look.roll.get(.down), look.strip(&p));
        p.mode = .morph;
        try std.testing.expectEqual(cells.morph, look.strip(&p));
        p.mode = .attack;
        p.move = .howl;
        try std.testing.expectEqual(cells.howl.get(.down), look.strip(&p));
        p.move = .heavy;
        try std.testing.expectEqual(cells.pounce.get(.down), look.strip(&p));
        p.move = .light1;
        try std.testing.expectEqual(cells.look.swing.get(.down), look.strip(&p));
    }
}

test "every mode of every form shows a frame its strip has, the whole dash through" {
    for (std.enums.values(Form.FormId)) |id| {
        var p = Player.init(overworld.spawn);
        p.form = id;
        p.update(.{ .press = .roll, .x = 1 }, &overworld.solid);
        var seen: [16]bool = @splat(false);
        const frames = look.strip(&p).frames;
        while (p.mode == .roll) : (p.update(.{ .x = 1 }, &overworld.solid)) {
            try std.testing.expect(look.frame(&p) < look.strip(&p).frames);
            seen[look.frame(&p)] = true;
        }
        var shown: usize = 0;
        for (seen) |s| shown += @intFromBool(s);
        try std.testing.expectEqual(@as(usize, frames), shown);
    }
}

test "Fallow's charged spin draws its whirl's ring on every turn, the spin's frames round it" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.weapon = .fallow;
    p.move = .charged;
    const s = p.spec();
    const class = look.blade_class(&p);
    const whirl = art_player.sword.whirl(class).?;
    const spin = art_player.sword.block(class, .spin);
    for (0..s.windup + s.active + s.recover) |k| {
        p.mode_ticks = @intCast(k);
        const want = if (s.out(p.mode_ticks)) whirl else spin;
        try testing.expectEqual(want, look.blade_block(&p));
    }
    p.move = .charge;
    p.mode_ticks = s.windup;
    try testing.expectEqual(spin, look.blade_block(&p));
    p.weapon = .hedgecutter;
    try testing.expectEqual(null, art_player.sword.whirl(look.blade_class(&p)));
}
