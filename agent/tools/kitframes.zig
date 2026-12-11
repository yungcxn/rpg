//! kitframes: renders the r_<name>.txt kit frames px page reads from the blender kits
// usage: zig run agent/tools/kitframes.zig [-- <name>...]
//   names: vampire (plain kits), vampire_cold, vampire_dusk, werewolf_1..3 (default: all);
//   one blender at a time.
// out: agent/reference/kitframes/ (gitignored with agent/reference/*), then
//   zig build px -- page agent/reference/kitframes <out dir> [strip ...]
// the cyborg kit frames (r_ram, r_hover ...) are not made here.
// FIXME: a forms recipe (vampire and werewolf shots, faces, jaw numbers) kept as tool code at the
// top while the cyborg's kit frames are made elsewhere and px/page/ holds the forms' strips:
// one forms place for both kit frame paths, its shots as data
// FIXME: every shot runs zig build px (the build graph checked again each time): build px once
// and run its binary per shot
const std = @import("std");

pub const out_dir = "agent/reference/kitframes";
const vampire_face = "agent/workfiles/art/vampire/face_right.txt 2.9 0.4";
const wolf_jaw = "0.5 9";

const Shot = struct {
    shot: []const u8,
    file: []const u8,
    options: []const u8,
};

const Job = struct {
    name: []const u8,
    script: []const u8,
    env_key: []const u8 = "",
    env_value: []const u8 = "",
    shots: []const Shot,
};

const face = "paste face " ++ vampire_face;
const jobs = [_]Job{
    .{ .name = "vampire", .script = "kits_vampire.py", .shots = &.{
        .{ .shot = "kit_shadow_r", .file = "shadow_r", .options = face },
        .{ .shot = "kit_shadow_l", .file = "shadow_l", .options = face ++ " turn flip" },
        .{ .shot = "kit_latch", .file = "latch", .options = face },
        .{ .shot = "kit_heal", .file = "heal", .options = face },
    } },
    look_job("cold"),
    look_job("dusk"),
    wolf_job(1),
    wolf_job(2),
    wolf_job(3),
};

fn look_job(comptime look: []const u8) Job {
    return .{
        .name = "vampire_" ++ look,
        .script = "kits_vampire.py",
        .env_key = "KITS_VLOOK",
        .env_value = look,
        .shots = &.{
            .{ .shot = "kit_mist", .file = "vampire_" ++ look ++ "_mist", .options = face },
            .{ .shot = "vamp_idle_right", .file = "vampire_" ++ look ++ "_idle", .options = face },
        },
    };
}

fn wolf_job(comptime lv: usize) Job {
    const n = std.fmt.comptimePrint("{d}", .{lv});
    const wolf_face = "agent/workfiles/art/werewolf/face_" ++ n ++ ".txt ";
    const paste = "cell 32 48 paste face " ++ wolf_face ++ wolf_jaw;
    return .{
        .name = "werewolf_" ++ n,
        .script = "kits_wolf.py",
        .env_key = "KITS_LV",
        .env_value = n,
        .shots = &.{
            .{ .shot = "wolf_idle_right", .file = "werewolf_" ++ n ++ "_idle", .options = paste },
            .{ .shot = "wolf_claws_right", .file = "werewolf_" ++ n ++ "_claws", .options = paste },
        },
    };
}

fn run(
    io: std.Io,
    arena: std.mem.Allocator,
    env: *const std.process.Environ.Map,
    argv: []const []const u8,
    structure_ok: bool,
) !std.process.RunResult {
    const r = try std.process.run(arena, io, .{ .argv = argv, .environ_map = env });
    if (r.term == .exited and r.term.exited == 0) return r;
    // px raster prints the whole grid, then fails on seam lint: the grid is kept, loudly
    const lint = std.mem.indexOf(u8, r.stderr, "structure:") != null;
    if (structure_ok and lint and r.stdout.len > 0) {
        std.debug.print("WARNING px raster structure lint:\n{s}\n", .{lint_lines(r.stderr)});
        return r;
    }
    std.debug.print("failed: {s}\n{s}\n", .{ argv[0], r.stderr[r.stderr.len -| 1500..] });
    return error.StepFailed;
}

fn lint_lines(text: []const u8) []const u8 {
    const end = std.mem.indexOf(u8, text, "error:") orelse text.len;
    return text[0..end];
}

fn wanted(names: []const []const u8, name: []const u8) bool {
    if (names.len == 0) return true;
    for (names) |n| if (std.mem.eql(u8, n, name)) return true;
    return false;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena.allocator();
    const argv = try init.minimal.args.toSlice(arena);
    const cwd = std.Io.Dir.cwd();
    try cwd.createDirPath(io, out_dir);
    for (jobs) |job| {
        if (!wanted(argv[1..], job.name)) continue;
        var env = try init.environ_map.clone(arena);
        if (job.env_key.len > 0) try env.put(job.env_key, job.env_value);
        const tri = try std.fmt.allocPrint(arena, "{s}/{s}.tri", .{ out_dir, job.name });
        const script = try std.fmt.allocPrint(arena, "agent/workfiles/blender/{s}", .{job.script});
        defer cwd.deleteFile(io, tri) catch {};
        const export_py = "agent/workfiles/blender/export.py";
        _ = try run(io, arena, &env, &.{
            "blender", "-b", "--factory-startup", "-P", export_py, "--", script, tri,
        }, false);
        for (job.shots) |s| {
            var words: std.ArrayList([]const u8) = .empty;
            try words.appendSlice(arena, &.{ "zig", "build", "px", "--", "raster", tri, s.shot });
            var it = std.mem.tokenizeScalar(u8, s.options, ' ');
            while (it.next()) |w| try words.append(arena, w);
            const r = try run(io, arena, &env, words.items, true);
            const file = try std.fmt.allocPrint(arena, "{s}/r_{s}.txt", .{ out_dir, s.file });
            try cwd.writeFile(io, .{ .sub_path = file, .data = r.stdout });
            std.debug.print("wrote {s}\n", .{file});
        }
    }
}
