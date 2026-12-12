//! px page: builds the review strips of the forms kits

const std = @import("std");
const Ctx = @import("Ctx.zig");
const Env = @import("forms/Env.zig");
const Canvas = @import("forms/Canvas.zig");
const cyborg = @import("forms/cyborg.zig");
const vampire = @import("forms/vampire.zig");
const cannon = @import("forms/cannon.zig");
const punch = @import("forms/punch.zig");
const saber = @import("forms/saber.zig");
const werewolf = @import("forms/werewolf.zig");
const vampire_night = @import("forms/vampire_night.zig");

const Strip = struct {
    name: []const u8,
    frames: usize,
    make: *const fn (Env) anyerror![]Canvas,
    cycle: bool = false,
    w: usize = Canvas.width,
    h: usize = Canvas.height,
};

// FIXME: six near copies (cannon_at, punch_at, saber_at, werewolf_at, vampire_look,
// vampire_blend) each wrap one call in a closure struct with its name, frames and size: each
// form file exports its own []const Strip, this file only concatenates and writes them
fn cannon_at(comptime lv: usize) Strip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return cannon.standing(env, lv);
        }
    }.make;
    const name = std.fmt.comptimePrint("cannon_{d}", .{lv});
    return .{ .name = name, .frames = cannon.frames, .make = make, .w = cannon.width };
}

fn punch_at(comptime lv: usize) Strip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return punch.level(env, lv);
        }
    }.make;
    const name = std.fmt.comptimePrint("punch_{d}", .{lv});
    return .{ .name = name, .frames = cannon.frames, .make = make, .w = punch.width };
}

fn saber_at(comptime lv: usize, comptime move: saber.Move) Strip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return saber.level(env, lv, move);
        }
    }.make;
    const name = std.fmt.comptimePrint("saber_{d}_{t}", .{ lv, move });
    return .{ .name = name, .frames = saber.frames, .make = make, .w = saber.width };
}

fn werewolf_at(comptime lv: usize) Strip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return werewolf.level(env, lv);
        }
    }.make;
    const name = std.fmt.comptimePrint("werewolf_{d}", .{lv});
    return .{
        .name = name,
        .frames = werewolf.frames,
        .make = make,
        .w = werewolf.width,
        .h = werewolf.height,
    };
}

fn vampire_look(comptime look: vampire_night.Look) Strip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return vampire_night.look_strip(env, look);
        }
    }.make;
    return .{
        .name = "vampire_" ++ @tagName(look),
        .frames = vampire_night.frames,
        .make = make,
        .w = vampire_night.width,
        .h = vampire_night.height,
    };
}

fn vampire_blend(comptime percent: usize, comptime from: usize) Strip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return vampire_night.blend(env, @as(f64, percent) / 100.0, from);
        }
    }.make;
    return .{
        .name = std.fmt.comptimePrint("vampire_blend_{d}", .{percent}),
        .frames = vampire_night.blend_frames,
        .make = make,
        .w = vampire_night.blend_width,
        .h = vampire_night.height,
    };
}

const levels = blk: {
    var out: []const Strip = &.{};
    for (1..6) |lv| out = out ++ .{cannon_at(lv)};
    for (1..6) |lv| out = out ++ .{punch_at(lv)};
    for ([_]saber.Move{ .chop, .thrust }) |move| for (1..4) |lv| {
        out = out ++ .{saber_at(lv, move)};
    };
    for (1..4) |lv| out = out ++ .{werewolf_at(lv)};
    out = out ++ .{ vampire_look(.cold), vampire_look(.dusk) };
    out = out ++ .{ vampire_blend(0, 0), vampire_blend(50, 14), vampire_blend(100, 24) };
    break :blk out;
};

const strips = [_]Strip{
    .{ .name = "ram", .frames = 10, .make = cyborg.ram },
    .{ .name = "hover", .frames = 10, .make = cyborg.hover, .cycle = true },
    .{ .name = "rail", .frames = 10, .make = cyborg.rail },
    .{ .name = "saber", .frames = 10, .make = cyborg.saber },
    .{ .name = "cannon", .frames = 10, .make = cyborg.cannon },
    .{ .name = "punch", .frames = 10, .make = cyborg.punch },
    .{ .name = "shadow", .frames = 8, .make = vampire.shadow_step },
    .{ .name = "latch", .frames = 10, .make = vampire.latch },
    .{ .name = "heal", .frames = 10, .make = vampire.heal },
} ++ levels[0..levels.len].*;

fn padded(env: Env, strip: Strip) ![]const Canvas {
    const made = try strip.make(env);
    if (made.len >= strip.frames) return made;
    const out = try env.arena.alloc(Canvas, strip.frames);
    for (out, 0..) |*slot, i| {
        const source = if (i < made.len) i else if (strip.cycle) i % made.len else made.len - 1;
        slot.* = made[source];
    }
    return out;
}

fn strip_text(env: Env, canvases: []const Canvas) ![]u8 {
    var text: std.ArrayList(u8) = .empty;
    for (0..canvases[0].h) |y| {
        for (canvases) |canvas| try text.appendSlice(env.arena, canvas.row_text(y));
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
