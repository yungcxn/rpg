//! tests: the player's speeds, roll, swing poses, collision, hits and forms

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

fn run_ticks(p: *Player, input: Player.Input, n: usize) void {
    for (0..n) |_| p.update(input, &overworld.solid);
}

test "walk, run and diagonal speed" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, 10);
    try testing.expectApproxEqAbs(overworld.spawn[0] + 10 * Player.walk_speed, p.pos[0], 0.001);
    try testing.expectEqual(Player.Mode.walk, p.mode);
    try testing.expectEqual(engine.Strip.Dir.right, p.dir);

    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = -1, .run = true }, 10);
    try testing.expectApproxEqAbs(overworld.spawn[0] - 10 * Player.run_speed, p.pos[0], 0.001);
    try testing.expectEqual(engine.Strip.Dir.left, p.dir);

    p = Player.init(overworld.spawn);
    p.dir = .up;
    run_ticks(&p, .{ .x = 1, .y = -1 }, 4);
    try testing.expectEqual(engine.Strip.Dir.up, p.dir);
    try testing.expectApproxEqAbs(overworld.spawn[1] - 4 * std.math.sqrt1_2, p.pos[1], 0.001);
}

test "roll runs its full animation, then idles" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    run_ticks(&p, .{ .x = -1 }, Player.roll_ticks - 2);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames - 1), look.frame(&p));
    p.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.idle, p.mode);
    const rolled: f32 = @as(f32, @floatFromInt(Player.roll_ticks)) * Player.roll_speed;
    try testing.expectApproxEqAbs(overworld.spawn[1] + rolled, p.pos[1], 0.001);
}

test "the roll shows each pose of its strip in order and signals its start once" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    try testing.expect(p.events.rolled);
    var last: u32 = 0;
    var seen: u32 = 1;
    while (p.mode == .roll) : (p.update(.{}, &overworld.solid)) {
        const f = look.frame(&p);
        try testing.expect(f == last or f == last + 1);
        if (f != last) seen += 1;
        last = f;
        if (p.mode_ticks > 1) try testing.expect(!p.events.rolled);
    }
    try testing.expectEqual(@as(u32, art_player.roll.get(.down).frames), seen);
}

test "collision stops at the forest edge" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .y = -1, .run = true }, 2000);
    const feet_top = p.pos[1] + Player.box_y;
    try testing.expect(feet_top >= 4 * engine.layout.tile_px - 0.001);
    try testing.expect(p.pos[1] < overworld.spawn[1]);
}

// FIXME: from here to the wolf's overlays (about 14 tests) the file tests the drawn body
// (frames, strips, poses, crescents, overlay cells), the rest its rules: the drawn ones go
// with player/look.zig, so each half's tests sit by their code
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

test "own frames: the second heavy sweeps wide, Wren's stab lunges" {
    const testing = std.testing;
    var p = Player.init(.{ 100, 100 });
    p.mode = .attack;
    p.dir = .up;
    const cases = [_]struct { w: combat.Weapon, m: combat.Move, a: engine.Strip.Arc }{
        .{ .w = .hedgecutter, .m = .heavy2, .a = .sweep },
        .{ .w = .bridgebreaker, .m = .heavy2, .a = .sweep },
        .{ .w = .wren, .m = .light4, .a = .stab },
        .{ .w = .wren, .m = .heavy2, .a = .stab },
        .{ .w = .wren, .m = .sprint_attack, .a = .thrust },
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
        const stab = art_player.sword.block(@backingInt(combat.Weapon.wren), .stab);
        try testing.expect(
            !std.meta.eql(stab, art_player.sword.block(@backingInt(combat.Weapon.wren), a)),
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
        .{ .w = .wren, .m = .back_cut, .body = art_player.arcs.get(.back_cut), .a = .back_cut },
        .{ .w = .hedgecutter, .m = .side_cut, .body = art_player.arcs.get(.turn), .a = .turn },
        .{ .w = .wren, .m = .side_cut, .body = art_player.arcs.get(.turn), .a = .turn },
        .{
            .w = .bridgebreaker,
            .m = .lunge,
            .body = art_player.arcs.get(.long_lunge),
            .a = .long_lunge,
        },
        .{ .w = .hedgecutter, .m = .late_light, .body = art_player.held, .a = .chop },
        .{ .w = .wren, .m = .late_light, .body = art_player.held, .a = .chop },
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
    for ([_]combat.Weapon{ .hedgecutter, .bridgebreaker, .wren }) |w| {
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

fn until_free(p: *Player, input: Player.Input, limit: usize) usize {
    var n: usize = 0;
    while (n < limit and p.mode == .attack) : (n += 1) p.update(input, &overworld.solid);
    return n;
}

test "light chain: a press late in a swing starts the next hit, the third starts over" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
    try testing.expectEqual(@as(?combat.Move, .light1), p.events.started);
    const l1 = combat.spec(.hedgecutter, .light1);
    run_ticks(&p, .{}, l1.windup + 1);
    p.update(.{ .press = .light }, &overworld.solid);
    var n: usize = 0;
    while (p.events.started == null) : (n += 1) p.update(.{}, &overworld.solid);
    try testing.expectEqual(combat.Move.light2, p.move);
    try testing.expect(p.mode_ticks == 0 and n < combat.buffer_ticks);
    for ([_]combat.Move{ .light3, .light1 }) |want| {
        const s = p.spec();
        while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .light }, &overworld.solid);
        try testing.expectEqual(want, p.move);
    }
}

fn chain_press(p: *Player, press: combat.Press) combat.Move {
    while (p.mode_ticks < p.spec().chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = press }, &overworld.solid);
    return p.move;
}

test "each class chains its own number of lights, then starts over; heavy into heavy" {
    const testing = std.testing;
    for (std.enums.values(combat.Weapon)[0..combat.blades]) |w| {
        var p = Player.init(overworld.spawn);
        p.weapon = w;
        p.update(.{ .press = .light }, &overworld.solid);
        var n: u8 = 1;
        while (p.move != combat.last_light(w)) : (n += 1) {
            try testing.expectEqual(combat.lights[n], chain_press(&p, .light));
        }
        try testing.expectEqual(combat.classes.get(w).lights, n);
        try testing.expectEqual(combat.Move.light1, chain_press(&p, .light));
        try testing.expectEqual(combat.Move.heavy, chain_press(&p, .heavy));
        try testing.expectEqual(combat.Move.heavy2, chain_press(&p, .heavy));
        try testing.expectEqual(combat.Move.heavy, chain_press(&p, .heavy));
        try testing.expectEqual(combat.Move.light1, chain_press(&p, .light));
    }
}

test "a press too early is gone by the time the move could take it" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    const used = until_free(&p, .{}, 200);
    try std.testing.expectEqual(combat.Move.light1, p.move);
    try std.testing.expectEqual(@as(usize, combat.spec(.hedgecutter, .light1).total() - 1), used);
}

test "a roll cuts a swing only late in its recovery, a parry recovers in full" {
    const testing = std.testing;
    const l1 = combat.spec(.hedgecutter, .light1);
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    run_ticks(&p, .{}, l1.windup + l1.active);
    p.update(.{ .press = .roll }, &overworld.solid);
    while (p.mode == .attack) p.update(.{}, &overworld.solid);
    try testing.expectEqual(Player.Mode.roll, p.mode);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .press = .roll }, &overworld.solid);
    _ = until_free(&p, .{}, 200);
    try testing.expect(p.mode != .roll);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.parrying() or p.mode_ticks == 0);
    p.update(.{ .press = .roll }, &overworld.solid);
    const used = until_free(&p, .{}, 200);
    try testing.expectEqual(@as(usize, combat.spec(.hedgecutter, .parry).total() - 1), used);
}

test "holding light: a short hold slashes, longer a heavy, long a charged swing" {
    const testing = std.testing;
    const cases = [_]struct { hold: u32, want: combat.Move }{
        .{ .hold = combat.charge_min - 2, .want = .light1 },
        .{ .hold = combat.charge_min + 4, .want = .heavy },
        .{ .hold = combat.charge_full + 4, .want = .charged },
    };
    for (cases) |c| {
        var p = Player.init(overworld.spawn);
        p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
        var k: u32 = 1;
        while (k < c.hold) : (k += 1) p.update(.{ .attack_held = true }, &overworld.solid);
        const windup = combat.spec(.hedgecutter, .light1).windup;
        try testing.expect(p.move == .charge or p.mode_ticks < windup);
        p.update(.{}, &overworld.solid);
        try testing.expectEqual(c.want, p.move);
        try testing.expectEqual(@as(u32, combat.spec(.hedgecutter, c.want).windup), p.mode_ticks);
        const paid = combat.spec(.hedgecutter, .light1).stamina;
        const extra = combat.spec(.hedgecutter, c.want).stamina - paid;
        try testing.expectEqual(if (c.want == .light1) @as(f32, 0) else extra, p.events.spend);
    }
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    _ = until_free(&p, .{}, 200);
    try testing.expectEqual(combat.Move.light1, p.move);
}

test "a charge let go on an empty bar comes out as the light it started from, for free" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    run_ticks(&p, .{ .attack_held = true }, combat.charge_full + 4);
    try std.testing.expectEqual(combat.Move.charge, p.move);
    p.update(.{ .tired = true }, &overworld.solid);
    try std.testing.expectEqual(combat.Move.light1, p.move);
    try std.testing.expectEqual(@as(f32, 0), p.events.spend);
    try std.testing.expectEqual(@as(?combat.Move, null), p.events.started);
}

test "the heavy key swings at once, the charged swing goes off by itself" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy }, &overworld.solid);
    try std.testing.expectEqual(combat.Move.heavy, p.move);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    run_ticks(&p, .{ .attack_held = true }, combat.charge_max + 2);
    try std.testing.expectEqual(combat.Move.charged, p.move);
}

test "a light attack right after a roll is a roll attack, after a sprint a sprint attack" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .roll }, &overworld.solid);
    run_ticks(&p, .{}, Player.roll_ticks - 4);
    p.update(.{ .press = .light }, &overworld.solid);
    while (p.mode == .roll) p.update(.{}, &overworld.solid);
    try testing.expectEqual(combat.Move.roll_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1, .run = true }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .run = true, .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.sprint_attack, p.move);
    p = Player.init(overworld.spawn);
    run_ticks(&p, .{ .x = 1 }, combat.sprint_min + 1);
    p.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
}

test "Dreck's rip held on goes into the flurry with an opened mob in reach; a press ripostes" {
    const testing = std.testing;
    for ([_]bool{ true, false }) |held| {
        var p = Player.init(overworld.spawn);
        p.weapon = .dreck;
        p.update(.{ .press = .light }, &overworld.solid);
        while (p.move != .light3) _ = chain_press(&p, .light);
        while (p.mode_ticks < p.spec().chain_from) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .light, .attack_held = held }, &overworld.solid);
        try testing.expectEqual(combat.Move.light4, p.move);
        const open: Player.Input = .{ .attack_held = held, .riposte_ok = true };
        while (p.mode_ticks < p.spec().chain_from) p.update(open, &overworld.solid);
        if (!held) p.update(.{ .press = .light, .riposte_ok = true }, &overworld.solid);
        p.update(open, &overworld.solid);
        try testing.expectEqual(if (held) combat.Move.flurry else combat.Move.riposte, p.move);
    }
}

test "a riposte goes on an empty bar and cannot be hurt; other moves need stamina" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .light, .tired = true }, &overworld.solid);
    try testing.expect(p.mode != .attack and p.buffered == .none);
    p.update(.{ .press = .light, .tired = true, .riposte_ok = true }, &overworld.solid);
    try testing.expectEqual(combat.Move.riposte, p.move);
    try testing.expect(p.invulnerable() and p.events.spend == 0);
}

test "the right hand swaps only while free, round the blades and the owned scrolls" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(p.events.swapped and p.weapon == .bridgebreaker);
    p.update(.{ .press = .light }, &overworld.solid);
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(!p.events.swapped and p.weapon == .bridgebreaker);
    _ = until_free(&p, .{}, 200);
    for (0..combat.blades - 1) |_| p.update(.{ .swap = true }, &overworld.solid);
    try testing.expectEqual(combat.Weapon.hedgecutter, p.weapon);
    const order = [_]combat.Weapon{
        .hedgecutter, .bridgebreaker, .wren, .thunder, .fire, .moon, .fallow, .dreck,
    };
    const cycle: combat.Cycle = .{ .order = order, .len = 4 };
    for ([_]combat.Weapon{ .bridgebreaker, .wren, .thunder, .hedgecutter }) |want| {
        p.update(.{ .swap = true, .cycle = cycle }, &overworld.solid);
        try testing.expectEqual(want, p.weapon);
    }
}

test "a scroll in hand: attack casts bolt, bolt, nova; heavy a nova; no parry or charge" {
    const testing = std.testing;
    const full: Player.Input = .{ .mana = combat.max_mana, .attack_held = true };
    var p = Player.init(overworld.spawn);
    p.weapon = .thunder;
    var light = full;
    light.press = .light;
    for ([_]combat.Cast{ .fork, .fork, .fork_big }, 0..) |want, k| {
        if (k > 0) while (p.mode_ticks < p.spec().chain_from) p.update(full, &overworld.solid);
        p.update(light, &overworld.solid);
        try testing.expectEqual(want, p.spec().cast);
    }
    _ = until_free(&p, .{}, 200);
    p.update(.{ .press = .heavy, .mana = combat.max_mana }, &overworld.solid);
    try testing.expectEqual(combat.Cast.strike, p.spec().cast);
    _ = until_free(&p, .{}, 200);
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.mode != .attack);
    p.update(.{ .press = .light, .riposte_ok = true, .mana = combat.max_mana }, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
    try testing.expect(p.move != .charge);
}

test "a spell without the mana for it is turned down; the cast comes as the wind up ends" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.weapon = .thunder;
    p.update(.{ .press = .light, .mana = 5 }, &overworld.solid);
    try testing.expect(p.events.denied and p.mode != .attack);
    p.update(.{ .press = .light, .mana = 50 }, &overworld.solid);
    var casts: u32 = 0;
    var at: u32 = 0;
    while (p.mode == .attack) {
        p.update(.{}, &overworld.solid);
        if (p.cast_now() != .none) {
            casts += 1;
            at = p.mode_ticks;
        }
    }
    try testing.expectEqual(@as(u32, 1), casts);
    try testing.expectEqual(@as(u32, combat.spec(.thunder, .light1).windup), at);
}

test "a blade has no spell: the spell press alone does nothing" {
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .spell, .mana = combat.max_mana }, &overworld.solid);
    try std.testing.expect(p.mode != .attack and p.mode != .roll);
}

test "Bridgebreaker is armored while its blade comes, not in its recovery" {
    var p = Player.init(overworld.spawn);
    p.weapon = .bridgebreaker;
    p.update(.{ .press = .light }, &overworld.solid);
    try std.testing.expect(p.armored());
    const s = p.spec();
    while (p.mode_ticks < s.windup + s.active) p.update(.{}, &overworld.solid);
    try std.testing.expect(!p.armored());
    p.weapon = .hedgecutter;
    p.mode_ticks = 0;
    try std.testing.expect(!p.armored());
}

test "morph: the change plays out untouchable, then the wolf fights with its own moves" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .morph = true, .ring = .wolf }, &overworld.solid);
    try testing.expect(p.events.morphing and p.mode == .morph and p.invulnerable());
    var n: u32 = 1;
    while (p.mode == .morph) : (n += 1) p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(@as(u32, Player.morph_in_ticks), n);
    try testing.expect(p.form == .wolf and p.events.morphed and p.fighter() == .claws);
    p.update(.{ .press = .light }, &overworld.solid);
    try testing.expectEqual(combat.Move.light1, p.move);
    try testing.expectEqual(combat.spec(.claws, .light1).windup, p.spec().windup);
    try testing.expectEqual(@as(u8, 2), @as(engine.layout.Size, @bitCast(look.sprite(&p).size)).w);
}

test "the wolf: no parry, heavy howls standing and pounces in a run, no swap, quicker" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    p.form = .wolf;
    p.update(.{ .swap = true }, &overworld.solid);
    try testing.expect(!p.events.swapped and p.weapon == .hedgecutter);
    p.update(.{ .press = .parry }, &overworld.solid);
    try testing.expect(p.mode != .attack);
    p.update(.{ .press = .heavy }, &overworld.solid);
    try testing.expectEqual(combat.Move.howl, p.move);
    var r = Player.init(overworld.spawn);
    r.form = .wolf;
    run_ticks(&r, .{ .x = 1, .run = true }, 30);
    r.update(.{ .x = 1, .run = true, .press = .heavy }, &overworld.solid);
    try testing.expect(r.move != .howl);
    try testing.expectEqual(combat.Motion.pounce, r.spec().motion);
    var w = Player.init(overworld.spawn);
    w.form = .wolf;
    var h = Player.init(overworld.spawn);
    run_ticks(&w, .{ .x = 1 }, 10);
    run_ticks(&h, .{ .x = 1 }, 10);
    try testing.expect(w.pos[0] - overworld.spawn[0] > h.pos[0] - overworld.spawn[0]);
}

test "a light held into the charge never shows its blade" {
    const testing = std.testing;
    var p = Player.init(overworld.spawn);
    const held: Player.Input = .{ .attack_held = true };
    p.update(.{ .press = .light, .attack_held = true }, &overworld.solid);
    for (0..combat.spec(.hedgecutter, .light1).windup + 3) |_| {
        p.update(held, &overworld.solid);
        try testing.expect(p.sword_box() == null);
    }
    try testing.expectEqual(combat.Move.charge, p.move);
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

fn into_recover(p: *Player, input: Player.Input, move: combat.Move) void {
    p.update(.{ .press = .light }, &overworld.solid);
    while (p.move != move or p.mode_ticks < p.spec().chain_from) p.update(input, &overworld.solid);
}

test "back, side and forward sticks with a press at the chain window start a branch" {
    const t = std.testing;
    const cases = [_]struct { x: i2, y: i2, press: combat.Press, to: combat.Move }{
        .{ .x = 0, .y = -1, .press = .light, .to = .back_cut },
        .{ .x = 1, .y = 0, .press = .light, .to = .side_cut },
        .{ .x = 0, .y = 1, .press = .heavy, .to = .lunge },
        .{ .x = 0, .y = 0, .press = .light, .to = .light2 },
    };
    for (cases) |c| {
        var p = Player.init(overworld.spawn);
        into_recover(&p, .{}, .light1);
        p.update(.{ .x = c.x, .y = c.y, .press = c.press }, &overworld.solid);
        try t.expectEqual(c.to, p.move);
        try t.expectEqual(@as(?combat.Move, c.to), p.events.started);
    }
}

test "a side cut turns the body to the stick, a back cut steps away from the facing" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    into_recover(&p, .{}, .light1);
    p.update(.{ .x = 1, .press = .light }, &overworld.solid);
    try t.expectEqual(engine.Strip.Dir.right, p.dir);
    p = Player.init(overworld.spawn);
    into_recover(&p, .{}, .light1);
    p.update(.{ .y = -1, .press = .light }, &overworld.solid);
    try t.expectEqual(engine.Strip.Dir.down, p.dir);
    const y = p.pos[1];
    while (p.mode == .attack and !p.spec().out(p.mode_ticks)) p.update(.{}, &overworld.solid);
    p.update(.{}, &overworld.solid);
    try t.expect(p.pos[1] < y);
}

test "a finisher branch waits for a landed blow, a landed blow opens the roll cancel early" {
    const t = std.testing;
    var p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy }, &overworld.solid);
    const s = p.spec();
    while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(combat.Move.light1, p.move);
    p = Player.init(overworld.spawn);
    p.update(.{ .press = .heavy }, &overworld.solid);
    p.update(.{ .landed = true }, &overworld.solid);
    while (p.mode_ticks < s.chain_from) p.update(.{}, &overworld.solid);
    p.update(.{ .press = .light }, &overworld.solid);
    try t.expectEqual(combat.Move.finisher, p.move);

    const l = combat.spec(.hedgecutter, .light1);
    try t.expect(l.cancel_hit < l.cancel_from);
    for ([_]bool{ false, true }) |landed| {
        p = Player.init(overworld.spawn);
        p.update(.{ .press = .light }, &overworld.solid);
        if (landed) p.update(.{ .landed = true }, &overworld.solid);
        while (p.mode_ticks < l.cancel_hit) p.update(.{}, &overworld.solid);
        p.update(.{ .press = .roll }, &overworld.solid);
        try t.expectEqual(landed, p.mode == .roll);
    }
}
