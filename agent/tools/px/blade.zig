//! px blade and bladespec: a spec's frames printed, a spec from a shot's hand marks

const std = @import("std");
const art = @import("art");
const blade_room = @import("blade_room");
const engine_vecmath = @import("engine:vecmath.zig");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const swing_frames = @import("swing_frames");
const RasterShot = @import("raster/Shot.zig");

const min_smear_deg = 40;

const min_stab_px = 3;

const phase_contact = 1;

const phase_follow = 2;

// how far a stab's reach passes the cell, whose border px stay clear (ink there reads as cut)
fn overflow(hand: [2]f32, dir: [2]f32, reach: f32) f32 {
    const room = blade_room.room;
    const first = [2]f32{
        0.5 - @as(f32, @floatFromInt(room.left)),
        0.5 - @as(f32, @floatFromInt(room.up)),
    };
    const last = [2]f32{
        @as(f32, @floatFromInt(art.blade_overlay.px + room.right)) - 1.5,
        @as(f32, @floatFromInt(art.blade_overlay.px + room.down)) - 1.5,
    };
    var over: f32 = 0;
    for (0..2) |i| {
        const end = hand[i] + dir[i] * reach;
        if (end > last[i]) over = @max(over, (end - last[i]) / dir[i]);
        if (end < first[i]) over = @max(over, (end - first[i]) / dir[i]);
    }
    return @ceil(over);
}

// a frame per body phase: the hand, the blade's angle and length, a streak or a smear
fn blade_spec(
    gpa: std.mem.Allocator,
    hands: [4]RasterShot.Mark,
    weapon: art.blade_looks.Weapon,
    body: [5]u8,
) !art.blade.Spec {
    const frames = try gpa.alloc(art.blade.Frame, body.len);
    const arcs = art.blade_looks.arcs.get(weapon);
    const full = arcs.len;
    const aim = engine_vecmath.heading(hands[1].ang);
    const drive = (hands[1].x - hands[0].x) * aim[0] + (hands[1].y - hands[0].y) * aim[1];
    const stab = @abs(engine_vecmath.turn(hands[0].ang, hands[1].ang)) < min_smear_deg and
        drive >= min_stab_px;
    const reach = art.blade.reach_at(weapon, full);
    const grip = art.blade.hilt(weapon);
    for (body, frames, 0..) |body_frame, *frame, phase| {
        const hand_mark = hands[body_frame];
        var ang = @round(hand_mark.ang);
        const held = body[phase_follow] == body[phase_contact];
        if (phase == phase_follow and held) ang = if (stab)
            @round(hands[1].ang)
        else
            @round(hand_mark.ang + engine_vecmath.turn(hand_mark.ang, hands[2].ang) / 2);
        const dir = engine_vecmath.heading(ang);
        const hand = [2]f32{
            @round(hand_mark.x + art.blade_overlay.x),
            @round(hand_mark.y + art.blade_overlay.y),
        };
        const over = if (stab) overflow(hand, dir, reach) else 0;
        const slide = @min(over, grip - 1);
        const x = @round(hand[0] - dir[0] * slide);
        const y = @round(hand[1] - dir[1] * slide);
        var len = full;
        while (len > 1 and overflow(.{ x, y }, dir, art.blade.reach_at(weapon, len)) > 0) len -= 1;
        var parts: art.blade.Parts = .{
            .hand = .{ x, y },
            .deg = ang,
            .len = if (len != arcs.len) len else null,
            .style = .{ .weapon = weapon },
            .streak = phase == phase_contact and stab,
        };
        const swept = engine_vecmath.turn(hands[0].ang, hand_mark.ang);
        if (phase == phase_contact and @abs(swept) >= min_smear_deg) {
            const from = @round(hands[0].ang);
            parts.smear = .{ x, y, arcs.smear_radius, from, from + @round(swept), arcs.thick };
        }
        frame.* = .{ .marks = &.{}, .parts = parts };
    }
    return .{ .w = art.blade_overlay.px, .h = art.blade_overlay.px, .frames = frames, .edge = 1 };
}

test "bladespec: a stab streaks its extension, holds its angle, stays off the cell's border" {
    const mark = struct {
        fn at(x: f32, y: f32, ang: f32) RasterShot.Mark {
            return .{ .key = "hand", .x = x, .y = y, .ang = ang };
        }
    }.at;
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const hands = [4]RasterShot.Mark{
        mark(4, 21, 85), mark(7, 25, 90), mark(5, 23, 80), mark(4, 25, -90),
    };
    try art.blade.print(&w, try blade_spec(arena, hands, .bridgebreaker, swing_frames.four));
    try std.testing.expectEqualStrings(
        \\size 48 48
        \\frame hand 20 29 ang 85 style bridgebreaker
        \\frame hand 23 33 ang 90 style bridgebreaker streak
        \\frame hand 23 33 ang 90 style bridgebreaker
        \\frame hand 21 31 ang 80 style bridgebreaker
        \\frame hand 20 33 ang -90 style bridgebreaker
        \\
    , w.buffered());

    const deep = [4]RasterShot.Mark{
        mark(4, 40, 90), mark(7, 48, 90), mark(24, 25, 0), mark(4, 25, -90),
    };
    for ([_]art.blade_looks.Weapon{ .hedgecutter, .bridgebreaker, .glowy }) |weapon| {
        var spec_buf: [512]u8 = undefined;
        var spec: std.Io.Writer = .fixed(&spec_buf);
        try art.blade.print(&spec, try blade_spec(arena, deep, weapon, swing_frames.four));
        for (0..blade_room.looks) |level| {
            const g = try art.blade.blades(
                arena,
                spec.buffered(),
                blade_room.room,
                @intCast(level),
            );
            const cell_w = g.w / swing_frames.four.len;
            for (0..g.h) |y| for (0..g.w) |x| {
                const side = x % cell_w == 0 or x % cell_w == cell_w - 1;
                if (side or y == 0 or y == g.h - 1) try std.testing.expectEqual(0, g.at(x, y));
            };
        }
    }
}

pub fn blade_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len == 0) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    var rest = words[1..];
    var level: u2 = 0;
    if (rest.len % 4 == 1) {
        const n = try art.cli.number(u2, rest[0]);
        if (n == 0) return error.Usage;
        level = n - 1;
        rest = rest[1..];
    }
    var room = blade_room.room;
    if (rest.len != 0 and rest.len != 4) return error.Usage;
    if (rest.len == 4) inline for (.{ "left", "right", "up", "down" }, 0..) |side, i| {
        @field(room, side) = try art.cli.number(usize, rest[i]);
    };
    try art.Grid.print(out, try art.blade.blades(arena, text, room, level));
}

pub fn spec_command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len < 3) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    const shot = try RasterShot.parse(arena, text, words[1]);
    const weapon = std.meta.stringToEnum(
        art.blade_looks.Weapon,
        words[2],
    ) orelse return error.Usage;
    var key: []const u8 = "hand";
    var body = swing_frames.four;
    for (words[3..]) |word| {
        if (std.mem.eql(u8, word, "snips")) body = swing_frames.snips else key = word;
    }
    var hands: [4]RasterShot.Mark = undefined;
    if (shot.marks.len != hands.len) return error.NeedFourFrames;
    for (shot.marks, &hands) |frame_marks, *slot| {
        for (frame_marks) |mark| if (std.mem.eql(u8, mark.key, key)) {
            slot.* = mark;
        };
    }
    try out.print("# {t} from {s} {s} marks (`px bladespec`)\n", .{ weapon, words[1], key });
    try art.blade.print(out, try blade_spec(arena, hands, weapon, body));
}

pub const commands = [_]Command{
    .{
        .name = "blade",
        .args = "<spec> [level 1-3] [left right up down]",
        .help =
        \\print sword overlay frames side by side (for `put`); spec lines: `size W H`, then per
        \\frame `frame hand <x> <y> ang <deg> [len <px>] [style <weapon>|beam1-3] [smear
        \\<cx> <cy> <r> <from> <to> <thick>] [streak]
        \\[from <u>] [edge <1|-1>] [fist <x> <y>] x2`: a weapon draws in its level's look
        \\(art/blade/looks.zig: blade, its smear along the tip's arc, a stab's band), a beam row by
        \\row (`saber.blade`); a frame without a hand has no blade; `rake <cx> <cy> <r> <from> <to>
        \\<thick> <gap> <stagger> <glyphs> [erode]`: three claw marks (`paint.rake`, the wolf's
        \\claws; erode: the share gone from each mark's tail, for the fading frame); `glint <x>
        \\<y>`: a hit glint (`paint.glint`), after the rakes
        ,
        .run = blade_command,
    },
    .{
        .name = "bladespec",
        .args = "<file.tri> <shot> <weapon> [snips] [mark key]",
        .help =
        \\print a blade spec (see `blade`) from a shot's hand marks (or the mark key given, hand_l
        \\for Shears' off hand): five phases on body frames 0 1 1 2 3 (snips: 0 1 2 3 3, the off
        \\hand's cut on its own frame), the contact halfway to the follow through, a smear on the
        \\slash when the blade turns 40 degrees or more; a stab (less turn, the hand driving 3 px
        \\or more along the blade): a streak on the extension, the hold at its angle, kept in the
        \\overlay (the hand slides along the grip, then the blade shortens)
        ,
        .run = spec_command,
    },
};
