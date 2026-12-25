//! the light of all three machines: shoot, be kicked, step back onto the core, a step hotter

const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kicked = @import("kicked.zig");
const heat_breech = @import("breech.zig");
const tongs = @import("tongs.zig");
const drop_hammer = @import("drop_hammer.zig");

pub fn long(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    return chain(cast, out, level, heat_breech.machine);
}

pub fn claw(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    return chain(cast, out, level, tongs.machine);
}

pub fn head(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    return chain(cast, out, level, drop_hammer.machine);
}

const Round = struct { far: f64, up: f64, long: usize };

/// three shots, each throwing him and it farther; between them they come on again
fn chain(cast: cyborg_ideas.Cast, out: []Canvas, level: usize, machine: kicked.Machine) !void {
    const first: usize = if (level == 3) 1 else 0;
    const start = ([3]f64{ 100, 116, 126 })[level - 1];
    var s: kicked.Scene = .init(cast, machine, level, start, first);
    const a = s.foe(start + 26, false);
    const b = s.foe(196, false);
    const rounds = [4]Round{
        .{ .far = 16, .up = 6, .long = 11 },
        .{ .far = 30, .up = 14, .long = 16 },
        .{ .far = 46, .up = 26, .long = 21 },
        .{ .far = 74, .up = 42, .long = 28 },
    };
    s.wait(4);
    for (0..3) |n| {
        const heat = s.heat(s.now);
        const way = rounds[heat];
        const shot = s.now + 5;
        s.fires(.{ .foe = a, .far = way.far, .up = way.up, .long = way.long });
        const struck = s.flights.items[n].struck;
        if (n == 2 and level > 1) {
            s.blow(b, struck + 3, .{ .heat = heat, .far = 60, .up = 14, .long = 18 });
        }
        s.picks_up();
        s.walks(s.x + ([3]f64{ 10, 10, 14 })[n], 7, "ht_stride", 0);
        s.stand();
        if (n == 2) break;
        const next = s.now + 5;
        s.foes[a].goes(struck + way.long + 2, next, s.x + 30);
        if (n == 1 and level > 1) s.foes[b].goes(shot + 8, next, s.x + 64);
    }
    return s.play(out);
}
