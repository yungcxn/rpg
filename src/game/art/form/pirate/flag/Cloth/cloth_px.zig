//! the flag's cloth in px: its folds, hem, holes, skull and bandana, the fire on it, its chain

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Cloth = @import("../Cloth.zig");
const Weave = @import("Weave.zig");
const number = @import("../../../../base/number.zig");
const Color = palette.Color;

/// the strips' letters of the colors
pub fn color_of(letter: u8) Color {
    const letters = ".kwnrugolspbiyeW";
    return @fromBackingInt(@intCast(std.mem.findScalar(u8, letters, letter).?));
}

// k a hole of it, e what glows in one, u r the hilts of the two blades behind it
const skulls = [3][]const []const u8{
    &.{ ".WWWWW.", "WWWWWWW", "WkkWkkW", "WkkWkkW", "WWWkWWW", ".WWWWW.", ".WkWkW." },
    &.{
        "WW.................WW", "yWW...............WWy", ".yWW..WWWWWWWWW..WWy.",
        "..yWW.WWWWWWWWW.WWy..", "...yW.WkkWWWkkW.Wy...", "......WkkkWkkkW......",
        "......WkkkWkkkW......", "......WWkkWkkWW......", ".......WWWkWWW.......",
        ".......WWWWWWW.......", "...yW..WkWkWkW..Wy...", "..yWW..WkWkWkW..WWy..",
        ".uWW....WWWWW....WWu.", "ruu...............uur", "rr.................rr",
    },
    &.{
        "....WWWWWWW....", "..WWWWWWWWWWW..", ".WWWWWWWWWWWWW.", "WWWWWWWWWWWWWWW",
        "WWkkkkWWWkkkkWW", "WkkeekkWkkeekkW", "WkkeekkWkkeekkW", "WWkkkkWkWkkkkWW",
        ".WWWWWkkkWWWWW.", "..WWWWWWWWWWW..", "...WkWkWkWkW...", "...kkkkkkkkk...",
        "...WkWkWkWkW...", "..WWWkWkWkWWW..", "...WWWWWWWWW...", "....WWWWWWW....",
    },
};
const jaw_row = 12;

/// the bandana on the skull: its place from the skull's left and top
const Bandana = struct { left: i32, top: i32, rows: []const []const u8 };
pub const bandanas = [3]Bandana{
    .{ .left = 0, .top = -1, .rows = &.{ ".rrrrr.", "rrsrrrr", "rrrrrsr", "wwwwwww" } },
    .{ .left = 5, .top = 1, .rows = &.{ ".rrrrrrrrr.", "rrsrrrrrsrr", "wwwwwwwwwww" } },
    .{ .left = 0, .top = 0, .rows = &.{
        "....rrrrrrr....",
        "..rrsrrrrsrrr..",
        ".rrrrrrsrrrrrr.",
        "rrsrrrrrrrrsrrr",
        "wwwwwwwwwwwwwww",
    } },
};

/// px beyond the rope's knots its drawing reaches: waves, fire, threads
const beyond = 21;
/// a stretch from which its drawing is gone in streaks
const streaked = 0.5;
/// the blades end where the skull begins
const blades = [2]i32{ 6, 14 };

const Dot = struct { color: Color, glows: bool = false };

fn lit(color: Color) Dot {
    return .{ .color = color };
}

fn letter_at(rows: []const []const u8, x: i32, y: i32) u8 {
    if (y < 0 or y >= rows.len or x < 0 or x >= rows[0].len) return '.';
    return rows[@intCast(y)][@intCast(x)];
}

/// the picture on it, `i` px from the pole, `j` px from its middle: `high` its height there, `k`
/// its share of the way out, `dip` how deep the fold lies
fn picture(cloth: *const Cloth, k: f64, i: f64, j: f64, high: f64, dip: f64) Dot {
    const l = cloth.level;
    const rows = skulls[l];
    const x: i32 = @intFromFloat(@floor(i - ([3]f64{ 3.5, 4, 6 })[l]));
    const middle = cyborg_ink.float(rows.len) / 2 - @as(f64, if (l == 2) 0.5 else 0);
    var y: i32 = @intFromFloat(@floor(j + middle));
    const full = cloth.full > 0.97;
    if (!cloth.bare) {
        const bandana = &bandanas[l];
        const own = letter_at(bandana.rows, x - bandana.left, y - bandana.top);
        if (own != '.') return lit(if (full or @mod(x + y, 2) == 0) color_of(own) else .wine);
    }
    if (l == 2 and y >= jaw_row) y = @max(jaw_row - 1, y - @as(i32, cloth.jaw));
    const own = letter_at(rows, x, y);
    if (own != '.' and (!cloth.bare or (l == 1 and (x < blades[0] or x > blades[1])))) {
        if (own == 'k') return lit(.ink);
        if (own == 'e') {
            if (!full) return lit(.ink);
            const winks = cloth.time / 5 % 4 == 0;
            return .{ .color = if (winks) .sand else .snow, .glows = true };
        }
        // the blades are steel, never part of the count
        if (l == 1 and (x < blades[0] or x > blades[1])) {
            if (own == 'u' or own == 'r') return lit(color_of(own));
            return lit(if (dip > 0.8) .sky else color_of(own));
        }
        const from_jaw = @as(f64, @floatFromInt(@as(i32, @intCast(rows.len)) - y)) /
            cyborg_ink.float(rows.len);
        if (!full and from_jaw > cloth.full + 0.02) return lit(.wine);
        return .{ .color = if (dip < 0.9) .snow else .sky, .glows = true };
    }
    if (l == 0 and k > 0.52 and k < 0.68 and j > -2.5 and j < 1.5) {
        const seam = k < 0.55 or k > 0.65 or j > 0.6 or j < -1.6;
        const stitch = @as(i32, @intFromFloat(i * 1.01)) & 1 == 1;
        return lit(if (stitch and seam) .sand else .rust);
    }
    const to_hem = high / 2 - @abs(j);
    if (l == 1 and to_hem < 1.6) return lit(.sand);
    if (l == 2 and to_hem < 2.4) return lit(if (to_hem < 1.2) .sand else .red);
    return lit(if (dip > @as(f64, if (l == 2) 0.5 else 0.62)) .wine else .ink);
}

// rolled as the strips roll
fn whole(x: f64) i32 {
    return @intFromFloat(x);
}

/// the cloth, its fire and threads, onto the hour's light but for what burns
pub fn draw_cloth(pen: anytype, cloth: *const Cloth) void {
    var weave: Weave = undefined;
    var low = cloth.rope[0];
    var high = low;
    for (cloth.rope[1..]) |knot| for (&low, &high, knot) |*least, *most, own| {
        least.* = @min(least.*, own);
        most.* = @max(most.*, own);
    };
    const room = beyond + Cloth.height[cloth.level] * cloth.swell * 0.55;
    weave.begin(.{ low[0] - room, low[1] - room }, .{ high[0] + room, high[1] + room });
    lines(&weave, cloth);
    weave.mend(cloth.front());
    if (cloth.level == 0) threads(&weave, cloth);
    const floor = number.half_even(cloth.ground) + cloth.deep + 5;
    weave.lay(cyborg_ink.in_light(pen, &.{}), pen, .wine, floor);
}

// line by line from the pole out, so close that no px is missed; the last on a px stays
fn lines(weave: *Weave, cloth: *const Cloth) void {
    const l = cloth.level;
    const wide = Cloth.width[l] * cloth.swell;
    const swinging = cloth.swing.frame > 0;
    const time: f64 = @floatFromInt(cloth.time);
    const close: f64 = if (swinging) 4.5 else 2.4;
    const count = number.half_even(wide * (1 + cloth.stretch) * close);
    const ground = cloth.ground + @max(1, cloth.deep - 2);
    var a: f64 = 0;
    while (a <= count) : (a += 1) {
        const k = a / count;
        const i = k * wide;
        const column = cloth.column_at(k);
        const tears = tears_of(cloth, k, column.high);
        const steps = @max(2, number.half_even(column.high * 2.2));
        const wave = ([3]f64{ 1.5, 2.1, 2.8 })[l] * @min(1, k * 1.5) * (1 + 0.4 * k);
        const phase = i * ([3]f64{ 0.42, 0.34, 0.27 })[l] - time * 0.5;
        // the wave runs on by the same angle a step: turned, never asked anew
        const turn: [2]f64 = .{ trig.cos(1.1 / steps), trig.sin(1.1 / steps) };
        var sine = trig.sin(phase);
        var cosine = trig.cos(phase);
        const shade = @min(1, 0.35 + k * 2);
        const streaks = cloth.stretch >= streaked and k >= 0.5;
        const swell = 0.9 * trig.sin(k * 17);
        const hems = l == 2 and !swinging and whole(a) & 1 == 0;
        const upper = hems and k > 0.25;
        var b: f64 = 0;
        while (b <= steps) : (b += 1) {
            defer {
                const next = sine * turn[0] - cosine * turn[1];
                cosine = cosine * turn[0] + sine * turn[1];
                sine = next;
            }
            const v = b / steps;
            if (tears.torn(v)) continue;
            const j = (v - 0.5) * column.high;
            const off = j + sine * wave;
            const x = column.at[0] + column.across[0] * off;
            const y = column.at[1] + column.across[1] * off;
            const lies = if (y < ground) y else ground + (y - ground) * 0.22 + swell;
            const dip = if (streaks) trig.sin(v * 17) else cosine * shade;
            var dot = picture(cloth, k, i, if (cloth.turned) -j else j, column.high, dip);
            if (tears.glows(v, x * cloth.front(), lies, cloth.time)) dot = .{
                .color = if (l == 1 and cloth.time / 3 % 2 == 0) .orange else .sand,
                .glows = true,
            };
            weave.put(x, lies, dot.color, dot.glows);
            if (if (b == 0) upper else hems and b == steps)
                lick(weave, cloth, x, y, k, b == 0);
        }
    }
}

/// what is torn out of one line across it
const Tears = struct {
    level: u2,
    k: f64,
    high: f64,
    // how far its end is split into streaks
    streaks: f64,
    slit: f64,
    near_end: bool,

    fn rag(tears: Tears, v: f64) f64 {
        const thick: f64 = if (tears.level == 0) 2 else 3;
        return number.noise(whole(@floor(v * tears.high / thick)), 7, tears.level + 1);
    }

    fn torn(tears: Tears, v: f64) bool {
        const k = tears.k;
        if (!tears.near_end) return false;
        const down = v * tears.high;
        const gone = switch (tears.level) {
            0 => k > 0.8 and @mod(whole(down), 3) == 1 and tears.rag(v) * 0.2 + 0.8 < k,
            1 => (k > 0.74 and k > 0.74 + 0.26 * tears.rag(v)) or
                (@abs(k - 0.8) < 0.035 and @abs(v - 0.3) < 0.07) or
                (@abs(k - 0.66) < 0.03 and @abs(v - 0.84) < 0.05),
            else => @abs(v - 0.5 + tears.slit) < @max(0, k - 0.6) * 0.62 or
                (k > 0.86 and k > 0.86 + 0.14 * tears.rag(v)) or
                (@abs(k - 0.73) < 0.02 and @abs(v - 0.12) < 0.05),
        };
        if (gone) return true;
        return tears.streaks > 0 and number.noise(whole(down * 0.5), 3, 9) < tears.streaks;
    }

    // the torn end glows here and there
    fn glows(tears: Tears, v: f64, x: f64, y: f64, time: u32) bool {
        if (tears.level == 0 or tears.k <= 0.74) return false;
        const share: f64 = if (tears.level == 1) 0.18 else 0.08;
        const risen: i32 = @intCast(time / 4);
        return number.noise(Weave.px_of(x), Weave.px_of(y) + risen, 3) < share and
            tears.k > 0.7 + 0.26 * tears.rag(v);
    }
};

fn tears_of(cloth: *const Cloth, k: f64, high: f64) Tears {
    const streaked_end = cloth.stretch > 0.2 and k > 0.62;
    return .{
        .level = cloth.level,
        .k = k,
        .high = high,
        .streaks = if (streaked_end) (k - 0.62) * 1.8 * @min(1, cloth.stretch * 1.6) else 0,
        .slit = 0.04 * trig.sin(k * 9),
        .near_end = k > 0.6,
    };
}

// cold fire lies along the hem and licks up and back
fn lick(weave: *Weave, cloth: *const Cloth, x: f64, y: f64, k: f64, top: bool) void {
    const time: f64 = @floatFromInt(cloth.time);
    const rolled = number.noise(
        whole(k * Cloth.width[2] * cloth.swell * 0.45),
        @intCast(cloth.time / 3),
        6 + @as(u32, @intFromBool(top)),
    );
    const heat: f64 = if (cloth.hot > 0) 1.5 else 1;
    const long = (1 + 7.5 * @max(0, rolled - 0.42) * 1.7 * heat * (0.35 + 0.8 * k)) *
        @as(f64, if (top) 1 else 0.6);
    const drift = cloth.drift[Cloth.knots][0] * -0.3;
    const lee = Cloth.wind(cloth.look)[0];
    const far = trig.hypot(lee * 2 + drift, if (top) -3 else 1.2);
    const along: [2]f64 = .{
        (lee * 1.6 + drift + cloth.front() * trig.sin(time * 0.4 + k * 9)) / far,
        @as(f64, if (top) -2.8 else 1.1) / far,
    };
    var r: f64 = 0;
    while (r <= number.half_even(long)) : (r += 1) {
        const cooler: Color = if (r < long * 0.8) .sand else .red;
        const color: Color = if (r < long * 0.35) .snow else cooler;
        const rise = if (top) 0 else r * r * -0.1;
        weave.burn(x + along[0] * r, y + along[1] * r + rise, color);
    }
}

// level 1: three threads hang on at its end, each on its own way
fn threads(weave: *Weave, cloth: *const Cloth) void {
    const time: f64 = @floatFromInt(cloth.time);
    const end = std.math.degreesToRadians(cloth.lie[Cloth.knots - 1]);
    const along: [2]f64 = .{ trig.cos(end), trig.sin(end) };
    for ([_]f64{ -0.4, 0.1, 0.45 }, [_]usize{ 7, 10, 6 }, 0..) |j, long, n| {
        const from = cloth.at(0.97, j);
        for (0..long) |piece| {
            const i = cyborg_ink.float(piece);
            const curl = trig.sin(i * 0.7 - time * 0.55 + cyborg_ink.float(n) * 2) *
                @min(1.6, i * 0.3) * cloth.front();
            weave.put_under(
                from[0] + along[0] * i - along[1] * curl,
                from[1] + along[1] * i + along[0] * curl + i * i * 0.02,
                if (piece % 5 > 2) .wine else .ink,
            );
        }
    }
}

/// thirteen px of chain under the cloth, swinging
pub fn draw_chain(pen: anytype, cloth: *const Cloth) void {
    const pole = cloth.pole;
    const under = Cloth.reach[2] - Cloth.height[2] * cloth.swell - 2;
    const to_front = cloth.front();
    var top = cyborg_ink.polar(pole.fist, pole.degrees, under * pole.long);
    top[0] += to_front * 3;
    var weave: Weave = undefined;
    weave.begin(.{ top[0] - 16, top[1] - 16 }, .{ top[0] + 16, top[1] + 16 });
    const lean = 90 + cloth.chain.lean * 9;
    for (0..13) |i| {
        const link = i % 4;
        const bend = std.math.degreesToRadians(lean) + cloth.chain.lean * 0.02 *
            cyborg_ink.float(i);
        const x = number.half_even(top[0] + trig.cos(bend) * cyborg_ink.float(i));
        const y = number.half_even(top[1] + trig.sin(bend) * cyborg_ink.float(i));
        weave.put(x, y, ([4]Color{ .sky, .sky, .snow, .blue })[link], false);
        if (link > 1) weave.put_under(x + to_front, y, .blue);
    }
    const light = cyborg_ink.in_light(pen, &.{});
    weave.lay(light, light, .ink, number.half_even(cloth.ground));
}

test "cloth px: a blow's white climbs from the jaw, only it and the fire burn" {
    const Hour = struct {
        burning: *usize,
        dark: bool = false,

        pub fn put(hour: @This(), _: f64, _: f64, color: Color) void {
            if (!hour.dark and color == .snow) hour.burning.* += 1;
        }
        pub fn in_light(hour: @This(), _: []const Color) @This() {
            return .{ .burning = hour.burning, .dark = true };
        }
    };
    var cloth: Cloth = .{ .level = 1 };
    for (0..20) |_| cloth.step(.{
        .fist = .{ 0, 90 },
        .degrees = -88,
        .look = .{ 1, 0 },
        .ground = 100,
    });
    var last: usize = 0;
    for ([_]f64{ 0, 0.34, 0.68, 1 }, 0..) |full, i| {
        var burning: usize = 0;
        cloth.full = full;
        draw_cloth(Hour{ .burning = &burning }, &cloth);
        try std.testing.expect(if (i == 0) burning == 0 else burning > last);
        last = burning;
    }
}
