//! px blade and bladespec: a spec's frames printed, a spec from a shot's hand marks

const std = @import("std");
const art = @import("art");
const blade_room = @import("blade_room");
const vecmath = @import("vecmath");
const raster = @import("raster.zig");
const Ctx = @import("Ctx.zig");
const Shot = @import("raster/Shot.zig");
// FIXME: thirteen local aliases of render.* and overlay.*: call them qualified, the body says
// where each comes from (the same point as audio/ambience.zig's aliases)

// FIXME: the swing phases to body frames are src/game/player Pose.zig's again by hand (the
// comment below names it): import the game's table so a changed swing reaches the specs
const phase_body = [5]usize{ 0, 1, 1, 2, 3 };
// Shears' snips: the off hand's cut on its own body frame (player/Pose.zig snips)
const snips_body = [5]usize{ 0, 1, 2, 3, 3 };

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
        @as(f32, @floatFromInt(art.overlay.px + room.right)) - 1.5,
        @as(f32, @floatFromInt(art.overlay.px + room.down)) - 1.5,
    };
    var over: f32 = 0;
    for (0..2) |i| {
        const end = hand[i] + dir[i] * reach;
        if (end > last[i]) over = @max(over, (end - last[i]) / dir[i]);
        if (end < first[i]) over = @max(over, (end - first[i]) / dir[i]);
    }
    return @ceil(over);
}

fn blade_spec(
    out: *std.Io.Writer,
    hands: [4]Shot.Mark,
    weapon: art.looks.Weapon,
    body: [5]usize,
) !void {
    const arcs = art.looks.arcs.get(weapon);
    const full = arcs.len;
    const aim = vecmath.heading(hands[1].ang);
    const drive = (hands[1].x - hands[0].x) * aim[0] + (hands[1].y - hands[0].y) * aim[1];
    const stab = @abs(vecmath.turn(hands[0].ang, hands[1].ang)) < min_smear_deg and
        drive >= min_stab_px;
    const reach = art.blade.reach_at(weapon, full);
    const grip = art.blade.hilt(weapon);
    for (body, 0..) |body_frame, phase| {
        const hand_mark = hands[body_frame];
        var ang = @round(hand_mark.ang);
        const held = body[phase_follow] == body[phase_contact];
        if (phase == phase_follow and held) ang = if (stab)
            @round(hands[1].ang)
        else
            @round(hand_mark.ang + vecmath.turn(hand_mark.ang, hands[2].ang) / 2);
        const dir = vecmath.heading(ang);
        const hand = [2]f32{
            @round(hand_mark.x + art.overlay.x),
            @round(hand_mark.y + art.overlay.y),
        };
        const over = if (stab) overflow(hand, dir, reach) else 0;
        const slide = @min(over, grip - 1);
        const x = @round(hand[0] - dir[0] * slide);
        const y = @round(hand[1] - dir[1] * slide);
        var len = full;
        while (len > 1 and overflow(.{ x, y }, dir, art.blade.reach_at(weapon, len)) > 0) len -= 1;
        try out.print("frame hand {d} {d} ang {d}", .{ x, y, ang });
        if (len != arcs.len) try out.print(" len {d}", .{len});
        if (weapon != .hedgecutter) try out.print(" style {t}", .{weapon});
        if (phase == phase_contact and stab) try out.writeAll(" streak");
        const swept = vecmath.turn(hands[0].ang, hand_mark.ang);
        if (phase == phase_contact and @abs(swept) >= min_smear_deg) {
            const from = @round(hands[0].ang);
            try out.print(" smear {d} {d} {d} {d} {d} {d}", .{
                x, y, arcs.smear_radius, from, from + @round(swept), arcs.thick,
            });
        }
        try out.writeByte('\n');
    }
}

test "bladespec: a stab streaks its extension, holds its angle, stays off the cell's border" {
    const mark = struct {
        fn at(x: f32, y: f32, ang: f32) Shot.Mark {
            return .{ .key = "hand", .x = x, .y = y, .ang = ang };
        }
    }.at;
    var buf: [512]u8 = undefined;
    var w: std.Io.Writer = .fixed(&buf);
    const hands = [4]Shot.Mark{
        mark(4, 21, 85), mark(7, 25, 90), mark(5, 23, 80), mark(4, 25, -90),
    };
    try blade_spec(&w, hands, .bridgebreaker, phase_body);
    try std.testing.expectEqualStrings(
        \\frame hand 20 29 ang 85 style bridgebreaker
        \\frame hand 23 33 ang 90 style bridgebreaker streak
        \\frame hand 23 33 ang 90 style bridgebreaker
        \\frame hand 21 31 ang 80 style bridgebreaker
        \\frame hand 20 33 ang -90 style bridgebreaker
        \\
    , w.buffered());

    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    const deep = [4]Shot.Mark{
        mark(4, 40, 90), mark(7, 48, 90), mark(24, 25, 0), mark(4, 25, -90),
    };
    for ([_]art.looks.Weapon{ .hedgecutter, .bridgebreaker, .wren }) |weapon| {
        var spec_buf: [512]u8 = undefined;
        var spec: std.Io.Writer = .fixed(&spec_buf);
        try spec.writeAll("size 48 48\n");
        try blade_spec(&spec, deep, weapon, phase_body);
        for (0..blade_room.looks) |level| {
            const g = try art.blade.blades(
                arena,
                spec.buffered(),
                blade_room.room,
                @intCast(level),
            );
            const cell_w = g.w / phase_body.len;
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
    const shot = try Shot.parse(arena, text, words[1]);
    const weapon = std.meta.stringToEnum(
        art.looks.Weapon,
        words[2],
    ) orelse return error.Usage;
    var key: []const u8 = "hand";
    var body = phase_body;
    for (words[3..]) |word| {
        if (std.mem.eql(u8, word, "snips")) body = snips_body else key = word;
    }
    var hands: [4]Shot.Mark = undefined;
    if (shot.marks.len != hands.len) return error.NeedFourFrames;
    for (shot.marks, &hands) |frame_marks, *slot| {
        for (frame_marks) |mark| if (std.mem.eql(u8, mark.key, key)) {
            slot.* = mark;
        };
    }
    try out.print("# {s} from {s} {s} marks (`px bladespec`)\nsize {d} {d}\n", .{
        @tagName(weapon), words[1], key, art.overlay.px, art.overlay.px,
    });
    try blade_spec(out, hands, weapon, body);
}
