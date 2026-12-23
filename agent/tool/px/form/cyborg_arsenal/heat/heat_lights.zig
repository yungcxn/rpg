//! the hot arm's light strips: shoot, be kicked, get the core back, shoot it hotter

const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kicked = @import("kicked.zig");
const crucible = @import("crucible.zig");
const coil_rail = @import("coil_rail.zig");
const quench_block = @import("quench_block.zig");

const Cast = cyborg_ideas.Cast;
const Scene = kicked.Scene;

/// the ingot drops where it struck: after every kick he has to go in again
pub fn pot(cast: Cast, out: []Canvas, level: usize) !void {
    var s: Scene = .init(cast, crucible.machine, level, 40, if (level == 3) 1 else 0);
    const a = s.foe(74, false);
    s.wait(4);
    if (level == 1) {
        s.fires(.{ .foe = a, .lies = 70, .far = 24, .up = 6 });
        s.walks(56, 14, "walk");
        s.draws(s.now - 5, s.now + 1);
        s.stand();
        s.wait(4);
        s.fires(.{ .foe = a, .lies = 94, .far = 56, .up = 24, .long = 20 });
        s.walks(s.x + 3, 9, "ht_stride");
        s.stand();
        s.foes[a].goes(72, 96, 118);
        s.cools(76);
        s.wait(8);
        s.walks(76, 20, "ht_stride");
        s.draws(s.now - 7, s.now + 1);
        s.stand();
        s.wait(4);
        s.fires(.{ .foe = a, .lies = 110, .far = 24, .up = 6 });
        s.walks(s.x + 8, 10, "ht_stride");
        s.stand();
        return s.play(out);
    }
    const three = level == 3;
    const b = s.foe(138, false);
    if (three) _ = s.foe(166, false);
    s.fires(.{ .foe = a, .lies = 70, .far = if (three) 32 else 24, .up = if (three) 14 else 6 });
    s.walks(56, 13, "walk");
    s.draws(s.now - 5, s.now + 1);
    s.stand();
    s.wait(3);
    if (!three) s.foes[b].goes(36, 54, 166);
    s.fires(.{
        .foe = a,
        .lies = if (three) 95 else 92,
        .far = if (three) 60 else 36,
        .up = if (three) 34 else 20,
        .long = 20,
    });
    // they walk in under it while it flies
    if (three) {
        s.foes[b].goes(48, 66, 108);
        s.foes[2].goes(48, 70, 137);
    }
    s.walks(if (three) 62 else 74, 14, "ht_stride");
    s.draws(s.now - 9, s.now);
    s.stand();
    s.wait(3);
    s.fires(.{
        .foe = if (three) b else a,
        .lies = if (three) 104 else 114,
        .far = 60,
        .up = 42,
        .long = 28,
    });
    // the ones behind it are swept out lower and faster, under it
    const hit = s.last().struck;
    const heat = level - 1;
    if (three) {
        s.blow(2, hit + 3, .{ .heat = heat, .far = 80, .up = 20, .long = 22 });
        s.blow(a, hit + 5, .{ .heat = heat, .far = 60, .up = 8, .long = 16 });
    } else s.blow(b, hit + 3, .{ .heat = heat, .far = 60, .up = 12, .long = 16 });
    s.walks(s.last().path.at(999)[0] - 34, if (three) 11 else 15, "ht_stride");
    s.draws(s.now - 7, s.now + 1);
    s.stand();
    return s.play(out);
}

/// the bar goes through and stands behind the foe; the way back is a second blow
pub fn rail(cast: Cast, out: []Canvas, level: usize) !void {
    const three = level == 3;
    const x: f64 = if (three) 42 else 46;
    var s: Scene = .init(cast, coil_rail.machine, level, x, if (three) 1 else 0);
    const a = s.foe(if (three) 86 else 90, false);
    const b = s.foe(([3]f64{ 220, 122, 114 })[level - 1], false);
    const c = s.foe(if (three) 142 else 220, false);
    s.wait(4);
    for (0..3) |round| {
        const heated = s.heat(s.now);
        const last = round == 2 and level > 1;
        const lone = ([3]f64{ 8, 22, 6 })[round];
        const hops: f64 = if (level == 1 and heated > 0) 14 else ([3]f64{ 4, 6, 8 })[heated % 3];
        const push = 5 + 3 * @as(f64, @floatFromInt(round));
        const row: f64 = if (three) 168 else 156;
        const thrown: f64 = if (last) 104 else push;
        s.fires(.{
            .foe = a,
            .lies = if (level == 1) ([3]f64{ 124, 150, 146 })[round] else row,
            .far = if (level == 1) lone else thrown,
            .up = if (last) 40 else hops,
            .long = if (last) 28 else 12,
            .rest = 62,
            .hop = 4,
            .stands = 5,
            .straight = true,
        });
        const hit = s.last().struck;
        // the last time they go off apart: the first high, those behind it low and fast
        const blow: kicked.Blow = .{
            .heat = heated,
            .far = if (last) 80 else push,
            .up = if (last) 20 else 6,
            .long = if (last) 22 else 12,
        };
        if (level > 1) s.blow(b, hit + 2, blow);
        if (three) s.blow(c, hit + 4, if (last) .{
            .heat = heated,
            .far = 90,
            .up = 7,
            .long = 12,
        } else blow);
        s.stand();
        if (round < 2) s.wait(if (heated > 1) 1 else 3);
        const cold = level == 1 and round == 1;
        if (cold) s.cools(s.now + 10);
        const to: f64 = if (three) 44 else 46;
        const brisk: usize = if (last) 6 else 12;
        const steps = if (cold) 24 else brisk;
        s.walks(to + 4 * @as(f64, @floatFromInt(round)), steps, "ht_stride");
        const home = s.now + 2;
        s.draws(home - 7, home);
        const back: kicked.Blow = .{
            .heat = if (cold) 0 else heated,
            .far = -3,
            .up = 5,
            .long = 9,
            .aim = 180,
        };
        if (last) break;
        if (three) s.blow(c, home - 6, back);
        if (level > 1) s.blow(b, home - 4, back);
        s.blow(a, home - 3, back);
        s.stand();
        s.wait(4);
    }
    s.wait(2);
    s.stand();
    return s.play(out);
}

/// the plug stays in the foe and burns there: he tears it out, or waits until it falls out of a
/// foe that is burnt or flung away, and goes to fetch it
pub fn block(cast: Cast, out: []Canvas, level: usize) !void {
    const three = level == 3;
    var s: Scene = .init(cast, quench_block.machine, level, 46, if (three) 1 else 0);
    const a = s.foe(82, false);
    const b = s.foe(if (level == 1) 200 else 136, false);
    s.wait(4);
    s.fires(.{ .foe = a, .lies = 100, .far = if (three) 28 else 16, .up = 6, .sticks = true });
    s.stand();
    const lit = s.last().struck + 11;
    if (level == 1) return burnt_out(&s, a, b, lit, out);
    // it runs into the next one, that one catches fire and draws aside
    s.foes[a].goes(lit, lit + 7, if (three) 120 else 116);
    s.blow(b, lit + 7, .{ .heat = 0, .far = 10, .up = 8, .aim = -60, .size = 7 });
    s.foes[b].alight = .{ lit + 7, lit + 40 };
    s.foes[b].goes(lit + 22, lit + 36, 164);
    s.foes[a].goes(lit + 8, lit + 18, 92);
    s.wait(if (three) 1 else 3);
    s.walks(52, if (three) 14 else 15, "ht_stride");
    s.draws(s.now - 4, s.now + 1);
    if (three) s.blow(a, s.now - 2, .{
        .heat = 2,
        .far = -2,
        .up = 20,
        .long = 11,
        .aim = -90,
        .size = 11,
    });
    s.stand();
    s.wait(3);
    s.fires(.{ .foe = a, .lies = 150, .far = 100, .up = 34, .long = 26, .sticks = true });
    const flung = s.last().struck;
    s.loses(flung + @as(usize, if (three) 6 else 8), 104);
    const c = s.foe(204, false);
    s.foes[b].goes(flung + 18, flung + 42, 122);
    s.foes[c].goes(flung + 22, flung + 46, 156);
    s.stand();
    s.walks(if (three) 58 else 56, if (three) 14 else 16, "ht_stride");
    s.draws(s.now - 6, s.now + 1);
    s.stand();
    s.wait(4);
    s.fires(.{ .foe = b, .lies = 150, .far = 74, .up = 34, .long = 24, .sticks = true });
    const hit = s.last().struck;
    s.blow(c, hit + 4, .{ .heat = level - 1, .far = 60, .up = 14, .long = 16 });
    s.loses(hit + 5, 98);
    s.stand();
    s.walks(s.x + 20, 13, "ht_stride");
    s.draws(hit + 23, hit + 29);
    s.stand();
    return s.play(out);
}

/// one crab: it runs to and fro with the plug in it until its shell springs open
fn burnt_out(s: *Scene, a: usize, b: usize, lit: usize, out: []Canvas) !void {
    const foe = &s.foes[a];
    foe.goes(lit, lit + 8, 130);
    foe.goes(lit + 9, lit + 17, 100);
    foe.goes(lit + 18, lit + 26, 128);
    for ([_]usize{ lit + 9, lit + 18 }) |bite| foe.hits.add(bite);
    foe.dies = lit + 28;
    s.loses(lit + 32, 106);
    s.wait(6);
    s.walks(s.x - 3, 9, "ht_drag");
    s.stand();
    s.wait(5);
    s.walks(62, 18, "ht_stride");
    s.wait(1);
    s.draws(lit + 50, lit + 57);
    s.foes[b].goes(lit + 48, lit + 69, 130);
    s.now = lit + 53;
    s.stand();
    s.wait(9);
    s.fires(.{ .foe = b, .lies = 130, .far = 50, .up = 24, .long = 20, .sticks = true });
    const hit = s.last().struck;
    s.loses(hit + 7, 106);
    s.stand();
    s.walks(s.x + 16, 12, "ht_stride");
    s.now = @max(s.now, hit + 21);
    s.draws(s.now, s.now + 6);
    s.stand();
    return s.play(out);
}
