//! what hangs off the beam's far end: a stub of chain, a loose cable, the span's warning lamp

const Color = @import("palette").Color;
const Scratch = @import("../../form/cyborg/Scratch.zig");

const link = 2.2;

pub const Seen = struct {
    level: u2,
    /// px its end swings aside
    aside: f64,
    /// the ground under it, px down from where it hangs
    ground: f64,
    /// the lamp is lit
    lit: bool,
};

pub fn draw(scratch: *Scratch, at: [2]f64, seen: Seen) void {
    const links: usize = if (seen.level == 2) 3 else 4;
    const steps = links * 3;
    var end = at;
    for (0..steps + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const long = @as(f64, @floatFromInt(links)) * link * share;
        const x = @round(at[0] + seen.aside * share * share);
        const y = @round(at[1] + @min(long, @max(0, seen.ground)));
        end = .{ x, y };
        const heavy = share > 0.8;
        const color: Color = switch (seen.level) {
            0 => if (i % 4 < 2) .rust else .orange,
            1 => if (heavy) .sand else .rust,
            else => .navy,
        };
        scratch.put(x, y, color);
        if (seen.level == 0 or (seen.level == 1 and heavy)) scratch.put(x + 1, y, color);
    }
    if (seen.level != 2) return;
    for (0..3) |i| for (0..4) |j| {
        const middle = i < 2 and j < 2;
        const glows: Color = if (middle) .snow else .orange;
        const color = if (seen.lit) glows else .red;
        const off = [2]f64{ @floatFromInt(i), @floatFromInt(j) };
        scratch.put(end[0] + off[0] - 1, end[1] + off[1] - 1, color);
    };
}
