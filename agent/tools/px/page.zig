//! px page: builds the review strips of the forms kits

const std = @import("std");
const Ctx = @import("Ctx.zig");
const Command = @import("Command.zig");
const art = @import("art");
const Env = @import("forms/Env.zig");
const Canvas = @import("forms/Canvas.zig");
const Strip = @import("forms/Strip.zig");
const cyborg = @import("forms/cyborg.zig");
const vampire = @import("forms/vampire.zig");
const cannon = @import("forms/cannon.zig");
const punch = @import("forms/punch.zig");
const saber = @import("forms/saber.zig");
const wolf = @import("forms/wolf.zig");
const vampire_night = @import("forms/vampire_night.zig");

const strips = cyborg.strips ++ vampire.strips ++ cannon.strips ++ punch.strips ++
    saber.strips ++ wolf.strips ++ vampire_night.strips;

fn padded(env: Env, strip: Strip) ![]const Canvas {
    const made = try strip.make(env);
    if (made.len >= strip.frames) return made;
    const out = try env.arena.alloc(Canvas, strip.frames);
    for (out, 0..) |*slot, i| {
        const source = source: {
            if (i < made.len) break :source i;
            if (strip.cycle) break :source i % made.len;
            break :source made.len - 1;
        };
        slot.* = made[source];
    }
    return out;
}

fn strip_text(env: Env, canvases: []const Canvas) ![]u8 {
    var text: std.ArrayList(u8) = .empty;
    for (0..canvases[0].h) |y| {
        for (canvases) |canvas| for (canvas.px[y * canvas.w ..][0..canvas.w]) |index| {
            try text.append(env.arena, art.Grid.glyphs[index]);
        };
        try text.append(env.arena, '\n');
    }
    return text.items;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 2) return error.Usage;
    var env: Env = .{ .io = ctx.io, .arena = ctx.arena, .dir = words[0] };
    const out_dir = words[1];
    for (strips) |strip| {
        if (words.len > 2 and !listed(words[2..], strip.name)) continue;
        env.width = strip.w;
        env.height = strip.h;
        const canvases = try padded(env, strip);
        const file = try std.fmt.allocPrint(ctx.arena, "{s}/s_{s}.txt", .{ out_dir, strip.name });
        const data = try strip_text(env, canvases);
        try std.Io.Dir.cwd().writeFile(ctx.io, .{ .sub_path = file, .data = data });
        try out.print("wrote {s} {d} frames\n", .{ file, canvases.len });
    }
}

fn listed(names: []const []const u8, name: []const u8) bool {
    for (names) |candidate| if (std.mem.eql(u8, candidate, name)) return true;
    return false;
}

pub const commands = [_]Command{
    .{
        .name = "page",
        .args = "<grid dir> <out dir> [name ...]",
        .help =
        \\build the review strips s_<name>.txt of the forms kits (ram hover rail saber cannon punch
        \\mist shadow latch heal) and the cyborg levels (cannon_1..5, punch_1..5,
        \\saber_<level>_<chop|thrust>) from the rendered frames r_<name>.txt of the blender kits
        \\(frames placed on grass with a target dummy and 2d overlays); `px view` makes the png
        ,
        .run = command,
    },
};
