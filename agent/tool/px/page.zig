//! px page: builds the review strips of the forms kits

const std = @import("std");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const art = @import("art");
const Env = @import("form/Env.zig");
const Canvas = @import("form/Canvas.zig");
const FormStrip = @import("form/Strip.zig");
const px_form_cyborg = @import("form/cyborg.zig");
const px_form_vampire = @import("form/vampire.zig");
const cannon = @import("form/cannon.zig");
const form_punch = @import("form/punch.zig");
const form_saber = @import("form/saber.zig");
const px_form_wolf = @import("form/wolf.zig");
const vampire_night = @import("form/vampire_night.zig");
const vampire_sets = @import("form/vampire_sets.zig");
const cyborg_ideas = @import("form/cyborg_ideas.zig");
const cyborg_arsenal = @import("form/cyborg_arsenal.zig");

const strips =
    px_form_cyborg.strips ++ px_form_vampire.strips ++ cannon.strips ++ form_punch.strips ++
    form_saber.strips ++ px_form_wolf.strips ++ vampire_night.strips ++ vampire_sets.strips ++
    cyborg_ideas.strips ++ cyborg_arsenal.strips;

fn padded(env: Env, strip: FormStrip) ![]const Canvas {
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

pub const commands = [_]PxCommand{
    .{
        .name = "page",
        .args = "<grid dir> <out dir> [name ...]",
        .help =
        \\build the review strips s_<name>.txt of the forms kits (ram hover rail saber cannon punch
        \\mist shadow latch heal) and the cyborg levels (cannon_1..5, punch_1..5,
        \\saber_<level>_<chop|thrust>), the cyborg's ideas (cy_*) from the rendered frames
        \\r_<name>.txt of the blender kits
        \\(frames placed on grass with a target dummy and 2d overlays); `px view` makes the png
        ,
        .run = command,
    },
};
