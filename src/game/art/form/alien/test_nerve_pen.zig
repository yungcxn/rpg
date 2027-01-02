//! the nerve px for px against its mockup's: test_nerve_<level>.txt, written by nervepen_moves.py

const std = @import("std");
const nerve_pen = @import("nerve_pen.zig");
const NerveCanvas = @import("NerveCanvas.zig");
const Filament = @import("Filament.zig");
const Flame = @import("Flame.zig");

const t = std.testing;
const files = [_][]const u8{
    @embedFile("test_nerve_1.txt"), @embedFile("test_nerve_2.txt"), @embedFile("test_nerve_3.txt"),
};
const letters = ".kwnrugolspbiyeW";

fn number(word: []const u8) !f64 {
    return std.fmt.parseFloat(f64, word);
}

fn after(line: []const u8, name: []const u8) ![]const u8 {
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    while (words.next()) |word| if (std.mem.eql(u8, word, name)) return words.next().?;
    return error.NoSuchWord;
}

fn vec(word: []const u8) !@Vector(3, f64) {
    var parts = std.mem.splitScalar(u8, word, ',');
    const x = try number(parts.next().?);
    const y = try number(parts.next().?);
    return .{ x, y, try number(parts.next().?) };
}

fn points(line: []const u8, out: *[Filament.points]@Vector(3, f64)) !u8 {
    var words = std.mem.tokenizeScalar(u8, line[std.mem.findScalar(u8, line, ':').? + 1 ..], ' ');
    var n: u8 = 0;
    while (words.next()) |word| : (n += 1) out[n] = try vec(word);
    return n;
}

const Cord = struct { rope: Filament, kind: nerve_pen.Kind, order: usize };

/// what one state of the text says: the numbers in
const State = struct {
    name: []const u8,
    now: nerve_pen.Now,
    him: [2]f64,
    cords: [12]Cord = undefined,
    n: usize = 0,
    pulses: [8]nerve_pen.Pulse = undefined,
    lumps: [5]nerve_pen.Lump = undefined,
    ghosts: [8]struct { rope: Filament, age: u32 } = undefined,
    ghost_count: usize = 0,

    fn draws(state: *const State, canvas: *NerveCanvas) void {
        canvas.begin(.{ 0, 0 });
        var d: f64 = 0;
        for (state.cords[0..state.n], 0..) |*own, turn| {
            const from = if (own.kind == .dead) 0 else d;
            const turn_of: u8 = @intCast(turn);
            const ends = nerve_pen.cord(
                canvas,
                &state.now,
                &own.rope,
                own.kind,
                own.order,
                from,
                turn_of,
            );
            if (own.kind != .dead) d = ends;
        }
        canvas.outline();
        canvas.beside_him(state.stands());
        for (state.ghosts[0..state.ghost_count]) |*own| {
            nerve_pen.ghost(canvas, &own.rope, own.age, state.him);
        }
    }

    fn stands(state: *const State) NerveCanvas.Him {
        const first = &state.cords[0];
        const root = first.rope.p[0];
        const has = first.kind == .link;
        const foe = first.rope.p[first.rope.n - 1][1] - 0.4;
        const up = std.mem.endsWith(u8, state.name, "_up");
        const down = std.mem.endsWith(u8, state.name, "_down");
        const over = up and !(has and foe < state.him[1]);
        const falls = down and has and foe > state.him[1];
        return .{
            .at = state.him,
            .above = if (over) .before else .behind,
            .below = if (over or falls) .before else .behind,
            .turns_at = root[1] - root[2] + 3,
        };
    }
};

fn compares(file: []const u8, level: u2, canvas: *NerveCanvas) !void {
    const drawn = file[0..std.mem.find(u8, file, "\n== tongue").?];
    var blocks = std.mem.splitSequence(u8, drawn, "\nstate ");
    _ = blocks.next();
    var states: usize = 0;
    while (blocks.next()) |block| : (states += 1) {
        var lines = std.mem.tokenizeScalar(u8, block, '\n');
        const head = lines.next().?;
        var state: State = .{
            .name = head[0..std.mem.findScalar(u8, head, ' ').?],
            .now = .{
                .level = level,
                .clock = try std.fmt.parseInt(u32, try after(head, "t"), 10),
                .next = std.mem.eql(u8, try after(head, "next"), "1"),
                .leaps = std.mem.eql(u8, try after(head, "strike"), "1"),
                .fray = try number(try after(head, "fray")),
                .dim = try number(try after(head, "dim")),
            },
            .him = .{ 60, 80 },
        };
        var wanted: [180][320]u8 = @splat(@splat(0));
        var over: [180][320]bool = @splat(@splat(false));
        var shade: [180][320]bool = @splat(@splat(false));
        var pulses: usize = 0;
        var lumps: usize = 0;
        while (lines.next()) |line| {
            var words = std.mem.tokenizeScalar(u8, line, ' ');
            const word = words.next().?;
            const Word = enum { link, tail, dead, ghost, pulse, lump, px, over, shade, dots, step };
            switch (std.meta.stringToEnum(Word, word) orelse break) {
                .link, .tail, .dead => |kind| {
                    const own = &state.cords[state.n];
                    state.n += 1;
                    own.* = .{ .rope = .{}, .kind = .link, .order = 0 };
                    own.order = try std.fmt.parseInt(usize, words.next().?, 10);
                    own.rope.n = try points(line, &own.rope.p);
                    own.rope.tight = try number(try after(line, "tight"));
                    own.rope.gap = try std.fmt.parseInt(u8, try after(line, "gap"), 10);
                    own.rope.glow = try std.fmt.parseInt(u8, try after(line, "glow"), 10);
                    const age = try number(try after(line, "age"));
                    own.kind = switch (kind) {
                        .link => .link,
                        .tail => .tail,
                        .dead => .{ .dead = @max(0.01, age / 30) },
                        .ghost, .pulse, .lump, .px, .over, .shade, .dots, .step => unreachable,
                    };
                },
                .ghost => {
                    const own = &state.ghosts[state.ghost_count];
                    state.ghost_count += 1;
                    own.* = .{ .rope = .{}, .age = try std.fmt.parseInt(u32, words.next().?, 10) };
                    own.rope.n = try points(line, &own.rope.p);
                },
                .pulse => {
                    state.pulses[pulses] = .{
                        .at = try number(words.next().?),
                        .home = (try after(line, "way"))[0] == '-',
                        .size = try number(try after(line, "size")),
                    };
                    pulses += 1;
                },
                .lump => {
                    state.lumps[lumps] = .{
                        .at = try number(words.next().?),
                        .passed = try std.fmt.parseInt(u8, words.next().?, 10),
                    };
                    lumps += 1;
                },
                .px, .over, .shade => |kind| {
                    const y = try std.fmt.parseInt(usize, words.next().?, 10);
                    while (words.next()) |run| {
                        const colon = std.mem.findScalar(u8, run, ':').?;
                        const x = try std.fmt.parseInt(usize, run[0..colon], 10);
                        for (x.., run[colon + 1 ..]) |at, letter| if (kind == .shade) {
                            shade[y][at] = true;
                        } else {
                            wanted[y][at] = letter;
                            over[y][at] = kind == .over;
                        };
                    }
                },
                .dots => break,
                .step => unreachable,
            }
        }
        state.now.pulses = state.pulses[0..pulses];
        state.now.lumps = state.lumps[0..lumps];
        state.draws(canvas);
        var wrong: usize = 0;
        for (&wanted, &over, &shade, 0..) |*row, *row_over, *row_shade, y| {
            const clean = canvas.spans[y].from > canvas.spans[y].to;
            for (row, row_over, row_shade, 0..) |letter, is_over, is_shade, x| {
                const own = if (clean) 0 else canvas.letters[y][x];
                const same = (own == 0 and letter == 0) or (own != 0 and letters[own] == letter);
                const before = own != 0 and canvas.depths[y][x] & 3 == 2;
                const shaded = canvas.shaded.isSet(y) and canvas.shade[y] >> @intCast(x) & 1 == 1;
                if (same and before == is_over and shaded == is_shade) continue;
                wrong += 1;
                if (wrong < 9) std.debug.print("{d} {s} {d},{d}: {c} for {c}, over {} {}, " ++
                    "shade {} {}\n", .{
                    level,  state.name, x,      y,        letters[own], letter,
                    before, is_over,    shaded, is_shade,
                });
            }
        }
        try t.expectEqual(0, wrong);
    }
    try t.expect(states >= 18);
}

test "nerve pen: every state of the mockup at every level, px for px, its shade and its depth" {
    const canvas = try t.allocator.create(NerveCanvas);
    defer t.allocator.destroy(canvas);
    for (files, 1..) |file, level| try compares(file, @intCast(level), canvas);
}

test "nerve pen: a frame of a rope that hangs and of one that is free, as the mockup steps them" {
    for (files) |file| {
        var lines = std.mem.tokenizeScalar(u8, file, '\n');
        var steps: usize = 0;
        while (lines.next()) |line| {
            if (!std.mem.startsWith(u8, line, "step ")) continue;
            steps += 1;
            var rope: Filament = .{ .length = try number(try after(line, "L")) };
            rope.n = try points(line, &rope.p);
            _ = try points(lines.next().?, &rope.old);
            const to = try after(line, "to");
            const aim = try after(line, "aim");
            rope.step(
                try vec(try after(line, "from")),
                if (to[0] == '-') null else try vec(to),
                if (aim[0] == '-' and aim.len == 1) null else try vec(aim),
                40,
            );
            var wanted: [Filament.points]@Vector(3, f64) = undefined;
            const n = try points(lines.next().?, &wanted);
            for (wanted[0..n], rope.p[0..n]) |a, b| inline for (0..3) |axis| {
                try t.expectApproxEqAbs(a[axis], b[axis], 0.006);
            };
        }
        try t.expectEqual(2, steps);
    }
}

test "nerve flame: its rows as the mockup lays them, and none of the sizes lit has too many" {
    const letter_of = struct {
        fn at(rows: *const [256][256]u8, x: i32, y: i32) u8 {
            return rows[@intCast(y + 128)][@intCast(x + 128)];
        }
    }.at;
    for (files, 1..) |file, level| {
        var lines = std.mem.tokenizeScalar(u8, file, '\n');
        // the text has it where it burns: over the ground
        const up = 6;
        var flame: Flame = .{};
        var wanted: [256][256]u8 = undefined;
        var open = false;
        var count: usize = 0;
        while (true) {
            const line = lines.next() orelse "end";
            if (std.mem.startsWith(u8, line, "px ") and open) {
                var words = std.mem.tokenizeScalar(u8, line[3..], ' ');
                const y = try std.fmt.parseInt(i32, words.next().?, 10);
                while (words.next()) |run| {
                    const colon = std.mem.findScalar(u8, run, ':').?;
                    const x = try std.fmt.parseInt(i32, run[0..colon], 10);
                    const from: usize = @intCast(x + 128);
                    const colors = run[colon + 1 ..];
                    @memcpy(wanted[@intCast(y + 128 + up)][from..][0..colors.len], colors);
                }
                continue;
            }
            if (open) {
                var drawn: [256][256]u8 = @splat(@splat(0));
                for (flame.runs[0..flame.n]) |run| {
                    const from: usize = @intCast(@as(i32, run.x) + 128);
                    const row = &drawn[@intCast(@as(i32, run.y) + 128)];
                    @memset(row[from..][0..run.len], letters[@backingInt(run.color)]);
                }
                var wrong: usize = 0;
                for (0..256) |y| for (0..256) |x| {
                    const column = @as(i32, @intCast(x)) - 128;
                    const row = @as(i32, @intCast(y)) - 128;
                    wrong += @intFromBool(letter_of(&drawn, column, row) !=
                        letter_of(&wanted, column, row));
                };
                // its numbers stand rounded in the text
                try t.expect(wrong <= 3);
                count += 1;
                open = false;
            }
            if (!std.mem.startsWith(u8, line, "tongue ")) {
                if (std.mem.eql(u8, line, "end")) break;
                continue;
            }
            const angle = std.math.degreesToRadians(try number(try after(line, "way")));
            const high = [_]f64{ 5, 6.5, 8 };
            flame = .{
                .level = @intCast(level),
                .long = @floatCast(try number(try after(line, "L"))),
                .size = @floatCast(try number(try after(line, "H")) / high[level - 1]),
                .way = .{ @floatCast(@cos(angle)), @floatCast(@sin(angle)) },
                .life = try std.fmt.parseInt(u8, try after(line, "life"), 10),
            };
            flame.draws(try std.fmt.parseInt(u8, try after(line, "k"), 10));
            wanted = @splat(@splat(0));
            open = true;
        }
        try t.expectEqual(12, count);
    }
}
