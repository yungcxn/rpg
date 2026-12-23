//! px kitframes: renders the r_<name>.txt kit frames px page reads from the blender kits

// names: vampire (plain kits), vampire_cold, vampire_dusk, wolf_1..3, cyborg, cyborg_ideas
// (default: all); one blender at a time. out: agent/reference/kitframes/ (gitignored with
// agent/reference/*), then px page agent/reference/kitframes <out dir> [strip ...]
const std = @import("std");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_shot = @import("shot.zig");
const cyborg_arsenal = @import("form/cyborg_arsenal.zig");

pub const out_dir = "agent/reference/kitframes";
const vampire_face = "agent/workfiles/art/vampire/face_right.txt 5.9 0.4";
const wolf_jaw = "0.5 9";

pub const Shot = struct {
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
const jobs = own_jobs ++ arsenal_jobs;
const own_jobs = [_]Job{
    .{ .name = "vampire", .script = "vampire/kits.py", .shots = &.{
        .{ .shot = "kit_shadow_r", .file = "shadow_r", .options = face },
        .{ .shot = "kit_shadow_l", .file = "shadow_l", .options = face ++ " turn flip" },
        .{ .shot = "kit_latch", .file = "latch", .options = face },
        .{ .shot = "kit_heal", .file = "heal", .options = face },
    } },
    .{
        .name = "vampire_sets",
        .script = "vampire/sets.py",
        .env_key = "KITS_VLOOK",
        .env_value = "cold",
        .shots = &set_shots,
    },
    look_job("cold"),
    look_job("dusk"),
    wolf_job(1),
    wolf_job(2),
    wolf_job(3),
    .{ .name = "cyborg", .script = "cyborg/kits.py", .shots = &cyborg_shots },
    .{ .name = "cyborg_ideas", .script = "cyborg/ideas.py", .shots = &cyborg_idea_shots },
};

// the strips' cells (Env.cyborg_spec) and the head as the sheet has it (cyborg/sheet.txt)
pub const cyborg_wide = "wide 3";
const cyborg_head = cyborg_wide ++ " paste neck agent/workfiles/art/cyborg/head_right.txt 8 11";

// arsenal_<group>: the poses of cyborg/arsenal/<group>.py
const arsenal_jobs = blk: {
    var out: [cyborg_arsenal.groups.len]Job = undefined;
    for (&out, cyborg_arsenal.groups) |*job, group| {
        var shots: [group.poses.len]Shot = undefined;
        for (&shots, group.poses) |*s, pose| s.* = .{
            .shot = pose,
            .file = "cy_" ++ pose,
            .options = if (std.mem.startsWith(u8, pose, "arm_")) cyborg_wide else cyborg_head,
        };
        const final = shots;
        job.* = .{
            .name = "arsenal_" ++ group.name,
            .script = "cyborg/arsenal/" ++ group.name ++ ".py",
            .shots = &final,
        };
    }
    break :blk out;
};

const cyborg_shots = blk: {
    const moves = [_][]const u8{
        "ram",   "hover", "rail",     "saber",      "cannon",
        "punch", "brace", "sab_chop", "sab_thrust", "sab_idle",
    };
    var shots: [moves.len]Shot = undefined;
    for (&shots, moves) |*s, move| s.* = .{
        .shot = "kit_" ++ move,
        .file = move,
        .options = cyborg_head,
    };
    break :blk shots;
};

const cyborg_idea_shots = blk: {
    const moves = [_][]const u8{
        "idle",        "walk",      "dash",      "chop",      "thrust",
        "fist",        "cannon",    "brace",     "drag",      "rise",
        "back",        "bare_idle", "bare_walk", "bare_dash", "bare_chop",
        "bare_thrust", "bare_fist", "arm_fist",  "arm_idle",
    };
    var shots: [moves.len]Shot = undefined;
    for (&shots, moves) |*s, move| s.* = .{
        .shot = move,
        .file = "cy_" ++ move,
        .options = if (std.mem.startsWith(u8, move, "arm_")) cyborg_wide else cyborg_head,
    };
    break :blk shots;
};

const set_shots = blk: {
    const side = [_][]const u8{
        "rake",  "bite",   "drain",    "drain2",   "flick",      "cloud",
        "point", "canopy", "lash",     "sever",    "bind",       "swipe",
        "sink",  "walk",   "ward",     "bomb",     "vortex",     "rush",
        "heave", "slam",   "reel",     "lance",    "web",        "kneel",
        "shade", "magic",  "wingshot", "greatbat", "leap_cling", "leap_air",
        "tear",  "haul",   "conduct",  "drain3",
    };
    const front = [_][]const u8{"burst"};
    const down = "paste face agent/workfiles/art/vampire/face_down.txt 5 1.4";
    var shots: [side.len + front.len]Shot = undefined;
    for (shots[0..side.len], side) |*s, move| {
        s.* = .{ .shot = "set_" ++ move, .file = "set_" ++ move, .options = face };
    }
    for (shots[side.len..][0..front.len], front) |*s, move| {
        s.* = .{ .shot = "set_" ++ move, .file = "set_" ++ move, .options = down };
    }
    break :blk shots;
};

fn look_job(comptime look: []const u8) Job {
    return .{
        .name = "vampire_" ++ look,
        .script = "vampire/kits.py",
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
    const wolf_face = "agent/workfiles/art/wolf/face_" ++ n ++ ".txt ";
    const paste = "cell 32 48 paste face " ++ wolf_face ++ wolf_jaw;
    return .{
        .name = "wolf_" ++ n,
        .script = "wolf/kits.py",
        .env_key = "KITS_LV",
        .env_value = n,
        .shots = &.{
            .{ .shot = "wolf_idle_right", .file = "wolf_" ++ n ++ "_idle", .options = paste },
            .{ .shot = "wolf_claws_right", .file = "wolf_" ++ n ++ "_claws", .options = paste },
        },
    };
}

fn blender(ctx: *Ctx, env: *const std.process.Environ.Map, argv: []const []const u8) !void {
    const r = try std.process.run(ctx.arena, ctx.io, .{ .argv = argv, .environ_map = env });
    if (r.term == .exited and r.term.exited == 0) return;
    std.debug.print("failed: {s}\n{s}\n", .{ argv[0], r.stderr[r.stderr.len -| 1500..] });
    return error.StepFailed;
}

fn wanted(names: []const []const u8, name: []const u8) bool {
    if (names.len == 0) return true;
    for (names) |n| if (std.mem.eql(u8, n, name)) return true;
    return false;
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, names: []const []const u8) !void {
    const arena = ctx.arena;
    const io = ctx.io;
    const cwd = std.Io.Dir.cwd();
    try cwd.createDirPath(io, out_dir);
    for (jobs) |job| {
        if (!wanted(names, job.name) or job.shots.len == 0) continue;
        var env = try ctx.environ.clone(arena);
        if (job.env_key.len > 0) try env.put(job.env_key, job.env_value);
        const tri = try std.fmt.allocPrint(arena, "{s}/{s}.tri", .{ out_dir, job.name });
        defer cwd.deleteFile(io, tri) catch {};
        try export_shots(ctx, &env, job.script, tri);
        for (job.shots) |s| try raster(ctx, out, tri, s);
    }
}

/// a blender script's shots, exported to `tri`
pub fn export_shots(
    ctx: *Ctx,
    env: *const std.process.Environ.Map,
    script: []const u8,
    tri: []const u8,
) !void {
    const path = try std.fmt.allocPrint(ctx.arena, "agent/workfiles/blender/{s}", .{script});
    const export_py = "agent/workfiles/blender/export.py";
    try blender(ctx, env, &.{
        "blender", "-b", "--factory-startup", "-P", export_py, "--", path, tri,
    });
}

/// a shot of an export as its kit frame file
pub fn raster(ctx: *Ctx, out: *std.Io.Writer, tri: []const u8, s: Shot) !void {
    const arena = ctx.arena;
    var words: std.ArrayList([]const u8) = .empty;
    try words.appendSlice(arena, &.{ tri, s.shot });
    var tokens = std.mem.tokenizeScalar(u8, s.options, ' ');
    while (tokens.next()) |w| try words.append(arena, w);
    var grid: std.Io.Writer.Allocating = .init(arena);
    // the raster prints the whole grid, then fails on seam lint: the grid is kept, loudly
    px_shot.raster_command(ctx, &grid.writer, words.items) catch |err| {
        if (err != error.Structure) return err;
        try out.print("WARNING px raster structure lint: {s} {s}\n", .{ tri, s.shot });
    };
    const file = try std.fmt.allocPrint(arena, "{s}/r_{s}.txt", .{ out_dir, s.file });
    try std.Io.Dir.cwd().writeFile(ctx.io, .{ .sub_path = file, .data = grid.written() });
    try out.print("wrote {s}\n", .{file});
    try out.flush();
}

pub const commands = [_]PxCommand{
    .{
        .name = "kitframes",
        .args = "[name ...]",
        .help =
        \\the forms' blender kits rendered to agent/reference/kitframes/r_<name>.txt for px page:
        \\vampire, vampire_sets, vampire_cold, vampire_dusk, wolf_1..3, cyborg,
        \\cyborg_ideas, arsenal_<group> (default: all)
        ,
        .run = command,
    },
};
