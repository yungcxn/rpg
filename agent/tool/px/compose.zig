//! px compose: frames composed from layers, side by side

const std = @import("std");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_sheet = @import("sheet.zig");
const px_args = @import("args.zig");
const art = @import("art");

fn compose(ctx: *Ctx, text: []const u8) !art.Grid {
    var w: usize = 0;
    var h: usize = 0;
    var frames: std.ArrayList(art.Grid) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \r\t");
        if (line.len == 0 or line[0] == '#') continue;
        var words: [10][]const u8 = undefined;
        var n: usize = 0;
        var tokens = std.mem.tokenizeScalar(u8, line, ' ');
        while (tokens.next()) |word| : (n += 1) {
            if (n == words.len) return error.Usage;
            words[n] = word;
        }
        const word = words[0];
        if (std.mem.eql(u8, word, "size")) {
            w = try art.cli.number(usize, words[1]);
            h = try art.cli.number(usize, words[2]);
        } else if (std.mem.eql(u8, word, "frame")) {
            try frames.append(ctx.arena, try art.Grid.init(ctx.arena, w, h));
        } else {
            if (frames.items.len == 0) return error.Usage;
            const sheet_layer = std.mem.eql(u8, word, "sheet");
            const offset_at: usize = if (sheet_layer) 5 else 2;
            const layer = if (sheet_layer)
                try px_sheet.read(ctx.arena, try ctx.read_sheet(), try px_args.rect(words[1..5]))
            else
                try ctx.grid_file(words[1]);
            const dx = try std.fmt.parseInt(i32, words[offset_at], 10);
            const dy = try std.fmt.parseInt(i32, words[offset_at + 1], 10);
            const flip = n > offset_at + 2 and std.mem.eql(u8, words[offset_at + 2], "flip");
            const shown = if (flip) try art.Grid.turned(ctx.arena, layer, .flip) else layer;
            frames.items[frames.items.len - 1].blit(shown, dx, dy);
        }
    }
    if (frames.items.len == 0) return error.Usage;
    const strip = try art.Grid.init(ctx.arena, w * frames.items.len, h);
    for (frames.items, 0..) |frame, i| strip.blit(frame, @intCast(i * w), 0);
    return strip;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    if (words.len != 1) return error.Usage;
    const text = try cwd.readFileAlloc(io, words[0], arena, .unlimited);
    try art.Grid.print(out, try compose(ctx, text));
}

pub const commands = [_]PxCommand{
    .{
        .name = "compose",
        .args = "<spec>",
        .help =
        \\print frames composed from layers, side by side, to preview sprites as the game stacks
        \\them (body, blade, effects); spec lines: `size W H`, `frame`, then layers in draw
        \\order: `sheet <tx> <ty> <w> <h> <dx> <dy> [flip]` or `grid <file> <dx> <dy> [flip]`
        ,
        .run = command,
    },
};
