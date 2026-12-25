//! the hanging strands: a curtain along the view's top, before the bark and between the trunks

const std = @import("std");
const quick = @import("engine:quick.zig");
const layout = @import("engine:shader/layout.zig");
const Rng = @import("engine:Rng.zig");
const cell = @import("engine:sheet/cell.zig");
const ease = @import("engine:ease.zig");
const wind = @import("engine:shader/wind.zig");
const ambience_place = @import("../../../../world/ambience/place.zig");
const place_sakura = @import("../../../../world/ambience/place/sakura.zig");
const game_overworld = @import("../../../../overworld.zig");
const world_grid = @import("../../../../world/grid.zig");
const land_pack = @import("../../../../art/land/pack.zig");
const Piece = @import("../../../../art/land/Piece.zig");
const land_drawn = @import("../../../../art/land/drawn.zig");
const piece = @import("../../../../overworld/woods/piece.zig");
const AirMark = @import("../AirMark.zig");

// strands and their halves a view, whatever its size
const most = 110;

const near = [3]Piece{
    land_pack.of(land_drawn.land.strand0), land_pack.of(land_drawn.land.strand1),
    land_pack.of(land_drawn.land.strand2),
};
const far = [3]Piece{
    land_pack.of(land_drawn.land.strand0_far), land_pack.of(land_drawn.land.strand1_far),
    land_pack.of(land_drawn.land.strand2_far),
};

// strands every `gap` px: at least so long, longer in a tuft, some longer by their own dice
const Row = struct {
    gap: f32,
    salt: u32,
    shortest: f32,
    longer: f32,
    own: f32,
    of: *const [3]Piece,
};
const behind: Row = .{ .gap = 20, .salt = 531, .shortest = 26, .longer = 22, .own = 6, .of = &far };
const front: Row = .{ .gap = 7, .salt = 532, .shortest = 34, .longer = 42, .own = 22, .of = &near };

pub const usual_width = 320.0;

// strands hang in tufts: so many px from one long tuft to the next
const tuft = 52.0;
// px a strand comes down or goes up as he walks along the view's height
const lifts = 7.0;
const lift_px = 90.0;
// px from the wood's border until it hangs whole
const border = 96.0;
// a longer one is two pieces, the lower leans further; the lower one's rows
const split_over = 56;
const lower_rows = 2;

// px a strand's upper half and its end lean in a wind of 1
const upper_lean = 3.2;
const lower_lean = 6.4;

// px a strand leans: its upper part, and its end past that
const Lean = struct { upper: f32, end: f32 };

fn lean(mark: *const AirMark, tick: u32, strength: f32, x: f32, phase: f32) Lean {
    const blow = wind.sheltered_blow(tick, x, mark.cam[1] + mark.view[1] / 2, strength);
    const own = quick.sin(@as(f32, @floatFromInt(tick)) * 0.024 + phase);
    const upper = @round(blow * upper_lean);
    return .{
        .upper = upper,
        .end = std.math.clamp(@round(blow * lower_lean + own * 1.3) - upper, -2, 1),
    };
}

const Giants = struct {
    const Giant = struct { middle: f32, foot: f32, is_far: bool };
    list: [32]Giant = undefined,
    n: usize = 0,

    // those whose bark is in view; a giant is there once its root is (woods.zig trees)
    fn find(giants: *Giants, cam: [2]f32, view: [2]f32) void {
        const tile = layout.tile_px;
        const left: usize = @intFromFloat(@max(0, cam[0] / tile - 3));
        const right: usize = @intFromFloat((cam[0] + view[0]) / tile + 3);
        const top: usize = @intFromFloat(@max(0, cam[1] / tile));
        const root: f32 = @floatFromInt(piece.shapes.getPtrConst(.root_cherry).h);
        const bottom: usize = @intFromFloat((cam[1] + view[1] + root) / tile);
        for (top..@min(bottom + 1, world_grid.h)) |y| for (left..@min(right, world_grid.w)) |x| {
            const use = game_overworld.grids.woods[y][x].use;
            const stands = use == .giant or use == .giant_far or use == .trunk;
            if (!stands or giants.n == giants.list.len) continue;
            giants.list[giants.n] = .{
                .middle = @floatFromInt(x * tile + tile / 2),
                .foot = @floatFromInt((y + 1) * tile),
                .is_far = use == .giant_far,
            };
            giants.n += 1;
        };
    }

    // the row a strand hangs before: the lowest foot of the bark behind it, else all is before it
    fn key(giants: *const Giants, x: f32, only_far: bool, none: f32) f32 {
        var lowest = none;
        for (giants.list[0..giants.n]) |giant| {
            if (only_far and !giant.is_far or @abs(giant.middle - x) > 50) continue;
            lowest = @max(lowest, giant.foot + 0.5);
        }
        return lowest;
    }
};

const Strand = struct {
    of: Piece,
    x: f32,
    // its lowest row
    end: f32,
    // the row it is sorted by
    key: f32,
    phase: f32,
    splits: bool,
    // the foot of the giant whose trunk it goes with
    giant: ?f32 = null,
};

const Curtain = struct {
    mark: *const AirMark,
    tick: u32,
    strength: f32,
    n: usize = 0,

    fn put(self: *Curtain, strand: *const Strand, of: Piece, at: [2]f32) void {
        if (self.n == most) return;
        // it hangs high over every shadow on the ground: in its own colours by day, dark by night
        const lit = cell.feet_x(
            cell.flat(land_pack.sprite(of, @round(at[0]), @round(at[1]))),
            layout.shade_drawn,
        );
        const whole = cell.feet_up(lit, 1);
        const sprite = if (strand.giant) |foot| self.mark.at_trunk(whole, foot) else whole;
        self.mark.sorted.add_keyed(sprite, strand.key);
        self.n += 1;
    }

    // what leans further than its upper half is its end
    fn hang(self: *Curtain, strand: Strand) void {
        const leans = lean(self.mark, self.tick, self.strength, strand.x, strand.phase);
        const of = strand.of;
        const x = strand.x + leans.upper;
        const top_y = strand.end - @as(f32, @floatFromInt(@as(u32, of.h) * layout.tile_px));
        if (!strand.splits) {
            return self.put(&strand, of, .{ x + @round(leans.end / 2), top_y });
        }
        var top = of;
        top.h -= lower_rows;
        var low = of;
        low.ty += top.h;
        low.h = lower_rows;
        self.put(&strand, top, .{ x, top_y });
        const low_y = strand.end - lower_rows * layout.tile_px;
        self.put(&strand, low, .{ x + leans.end, low_y });
    }
};

/// gives how many sprites it took
pub fn add(mark: *const AirMark, tick: u32, strength: f32) usize {
    var giants: Giants = .{};
    giants.find(mark.cam, mark.view);
    var curtain: Curtain = .{ .mark = mark, .tick = tick, .strength = strength };
    for ([_]Row{ behind, front }) |row| {
        // as many in a wide view as in the usual one
        const gap = @round(row.gap * @max(1, mark.view[0] / usual_width));
        const first: i32 = @intFromFloat(@floor((mark.cam[0] - layout.tile_px) / gap) - 1);
        const past: i32 = @intFromFloat(@floor((mark.cam[0] + mark.view[0]) / gap) + 1);
        var column = first;
        while (column <= past) : (column += 1) {
            const bits = Rng.hash(@bitCast(column), row.salt);
            const x = @as(f32, @floatFromInt(column)) * gap +
                @as(f32, @floatFromInt(bits & 3));
            if (!is_across(mark, x)) continue;
            const long = @min(78, length(row, x, bits, mark.cam[1])) * in_wood(mark, x);
            if (long < 8) continue;
            const is_far = row.salt == behind.salt;
            curtain.hang(.{
                .of = row.of[if (long > 60) bits >> 8 & 1 else (bits >> 8) % 3],
                .x = x,
                .end = mark.cam[1] + @round(long),
                .key = giants.key(x + layout.tile_px / 2, is_far, mark.cam[1] + 2),
                .phase = @as(f32, @floatFromInt(bits >> 24)) / 40,
                .splits = !is_far and long > split_over,
            });
        }
    }
    for (place_sakura.trunks, 0..) |trunk, i| {
        for (0..2) |side| from_giant(&curtain, ambience_place.foot_of(trunk), i, side);
    }
    return curtain.n;
}

fn is_across(mark: *const AirMark, x: f32) bool {
    return x + layout.tile_px > mark.cam[0] and x < mark.cam[0] + mark.view[0];
}

fn length(row: Row, x: f32, bits: u32, cam_y: f32) f32 {
    const at = x / tuft;
    const from = @floor(at);
    const knot: i32 = @intFromFloat(from);
    const share = ease.smoothstep(at - from);
    const long = ease.lerp(roll(knot, row.salt), roll(knot + 1, row.salt), share);
    const own = @as(f32, @floatFromInt(bits >> 12 & 0xff)) / 255;
    const phase = @as(f32, @floatFromInt(bits >> 20)) / 4096 * std.math.tau;
    return row.shortest + row.longer * long * (0.45 + 0.55 * own) + row.own * own * own * own +
        lifts * (quick.sin(@floor(cam_y) / lift_px * std.math.tau + phase) - 0.5);
}

fn roll(knot: i32, salt: u32) f32 {
    return @as(f32, @floatFromInt(Rng.hash(@bitCast(knot), salt + 10) & 0xff)) / 255;
}

// shorter toward the wood's border, none past it
fn in_wood(mark: *const AirMark, x: f32) f32 {
    const tile = layout.tile_px;
    const box = place_sakura.box;
    const y = mark.cam[1] + mark.view[1] / 2;
    const inside = @min(
        @min(x - @as(f32, box.left) * tile, @as(f32, box.right) * tile - x),
        @min(y - @as(f32, box.top) * tile, @as(f32, box.bottom) * tile - y),
    );
    return ease.smoothstep(inside / border);
}

// px a giant's long strand comes down into the view at most: it never hangs before him
const let_down = 84;

// a long one hangs on each side of a giant, west and east, from out of the view down to its side
fn from_giant(curtain: *Curtain, foot: [2]f32, trunk: usize, side: usize) void {
    const mark = curtain.mark;
    // its trunk is gone
    if (foot[1] - piece.giant_step >= mark.cam[1] + mark.view[1]) return;
    const bits = Rng.hash(@intCast(trunk * 2 + side), 511);
    const beside: f32 = @floatFromInt(bits >> 4 & 7);
    const x = foot[0] + if (side == 0) -63 - beside else 46 + beside;
    // px over the giant's foot to its end
    const up: f32 = @floatFromInt(20 + (bits >> 8) % 9);
    const end = foot[1] - @max(up, foot[1] - mark.cam[1] - let_down);
    if (end <= mark.cam[1] or !is_across(mark, x)) return;
    var strand: Strand = .{
        .of = near[bits % 2],
        .x = x,
        .end = end,
        .key = foot[1] + 0.5,
        .phase = @floatFromInt(trunk),
        .splits = true,
        .giant = foot[1],
    };
    curtain.hang(strand);
    const high: f32 = @floatFromInt(@as(u32, strand.of.h) * layout.tile_px);
    const upper = lean(mark, curtain.tick, curtain.strength, x, 0).upper;
    var above = end - high;
    while (above > mark.cam[1]) : (above -= high) {
        curtain.put(&strand, strand.of, .{ x + upper, above - high });
    }
}

test "every trunk of the list is a giant in the land" {
    for (place_sakura.trunks) |trunk| {
        const use = game_overworld.grids.woods[trunk[1] + 1][trunk[0] + 2].use;
        try std.testing.expect(use == .giant or use == .giant_far or use == .trunk);
    }
}
