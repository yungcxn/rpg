// raster: sprite frames from posed triangles (agent/blender/export.py writes them). each
// frame renders at `ss` x `ss` samples per art pixel with a depth buffer, then every pixel
// takes the material most of its samples show (detail materials like pupils win with
// fewer), its averaged normal shades it from the material's ramp (the user's colors, light
// from the upper left front), the shade band holds from the previous frame unless the
// light really moved (against flickering pixels), parts in front of others get a dark
// line on the part behind, a 4-neighbour ink outline wraps the figure outside, orphan
// pixels join their neighbours. `flash` paints the figure snow inside its outline (hit flash).
const std = @import("std");

pub const ss = 4;
const ink = 1;
const snow = 15;
const none = 255;
// share of a pixel's samples a material needs to show (detail materials: `detail_share`)
const cover_share = 6;
const detail_share = 3;
// neighbours of 8 a px needs recolored to recolor with them
const enclosed = 6;
// a band only changes from the previous frame past this much of a step beyond the middle
const hold = 0.2;
// depth gaps (art px) that draw a line on the farther of two neighbours: ink between the
// big masses (`inked` pairs: head against body, cape against tunic, as in the user's art),
// else the farther material's darkest step
const line_depth = 2.0;
const ink_depth = 0.6;
const seam_depth = 0.15;
const inked = [_][2][]const u8{
    .{ "skin", "cape" },  .{ "skin", "tunic" }, .{ "hair", "cape" },     .{ "hair", "tunic" },
    .{ "cape", "tunic" }, .{ "cape", "strap" }, .{ "cape", "trousers" }, .{ "tunic", "boots" },
    .{ "plate", "cape" }, .{ "plate", "skin" }, .{ "plate", "tunic" },   .{ "plate", "trousers" },
};
// the vampire's: the head against the collar and coat (black hair on navy merges unlined)
const inked_vampire = [_][2][]const u8{
    .{ "vampire_hair", "vampire_coat" },           .{ "vampire_skin", "vampire_coat" },
    .{ "vampire_hair", "vampire_lining" },         .{ "vampire_skin", "vampire_lining" },
    .{ "vampire_hair_dim", "vampire_coat" },       .{ "vampire_hair_dim", "vampire_lining" },
    .{ "vampire_hair_dim", "vampire_collar_red" }, .{ "vampire_skin", "vampire_collar_red" },
};

fn is_inked(a: u8, b: u8) bool {
    const x = materials[a].name;
    const y = materials[b].name;
    for (inked ++ inked_vampire) |pr| {
        const fwd = std.mem.eql(u8, pr[0], x) and std.mem.eql(u8, pr[1], y);
        const back = std.mem.eql(u8, pr[0], y) and std.mem.eql(u8, pr[1], x);
        if (fwd or back) return true;
    }
    return false;
}
// light from the upper left, toward the viewer (x right, y away, z up)
const light = [3]f32{ -0.5, -0.6, 0.75 };

pub const Material = struct {
    name: []const u8,
    // palette indices dark to light
    ramp: []const u8,
    // where flat light sits on the ramp, 0..1
    base: f32 = 0.55,
    // shows with few samples, never lined or merged
    detail: bool = false,
    // renders as the named material (its steps, lines and lone px, so the figure stays
    // pixel equal), then its px take this ramp step for step
    recolors: ?[]const u8 = null,
    // pieces of it (stones, slates, boards) line where they step in depth, as two materials
    seam: bool = false,
    // grows no outline: a 1 px ink string stays 1 px (the tripod's plumb line)
    bare: bool = false,
};

pub const materials = [_]Material{
    .{ .name = "skin", .ramp = &.{ 2, 5, 7, 7 }, .base = 0.5 },
    .{ .name = "hair", .ramp = &.{ 1, 2, 5, 7 }, .base = 0.4 },
    .{ .name = "cape", .ramp = &.{ 2, 4, 4, 4, 12 }, .base = 0.38 },
    .{ .name = "tunic", .ramp = &.{ 2, 5, 5 }, .base = 0.55 },
    .{ .name = "trousers", .ramp = &.{ 1, 2, 5 }, .base = 0.5 },
    .{ .name = "boots", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "strap", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "eye_white", .ramp = &.{15}, .detail = true },
    .{ .name = "pupil", .ramp = &.{1}, .detail = true },
    .{ .name = "metal", .ramp = &.{ 1, 3, 11, 13, 15 }, .base = 0.55 },
    // the werewolf: the shared parts (claws, sand eyes that glow, fangs) and its colors
    // before umber (fur, mane, snout: WOLF_PALETTE=current)
    .{ .name = "fur", .ramp = &.{ 2, 10, 4, 4, 4, 12 }, .base = 0.42 },
    .{ .name = "mane", .ramp = &.{ 2, 10, 10, 10, 12 }, .base = 0.4 },
    .{ .name = "snout", .ramp = &.{ 2, 5, 7 }, .base = 0.45 },
    .{ .name = "claw", .ramp = &.{ 12, 14, 15 }, .base = 0.55 },
    .{ .name = "wolf_eye", .ramp = &.{ 7, 9 }, .base = 0.8, .detail = true },
    .{ .name = "fang", .ramp = &.{15}, .detail = true },
    // umber, the wolf's palette (wolf.py PALETTES; the user 2026-12-02: the colors stay
    // accents): wine fur, a navy ruff, purple and pink tips
    .{ .name = "wolf_fur_umber", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.4 },
    .{ .name = "wolf_ruff_umber", .ramp = &.{ 1, 3, 3 }, .base = 0.45 },
    .{ .name = "wolf_tip_umber", .ramp = &.{ 10, 12 }, .base = 0.5 },
    .{ .name = "wolf_paw_umber", .ramp = &.{ 1, 3 }, .base = 0.4 },
    .{ .name = "wolf_brown_umber", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    // machines (direction c: machines gone wild, moss and rust on old shells)
    .{ .name = "shell", .ramp = &.{ 3, 11, 11, 13 }, .base = 0.5 },
    .{ .name = "moss", .ramp = &.{ 3, 6, 8 }, .base = 0.5 },
    .{ .name = "rust", .ramp = &.{ 2, 5, 7 }, .base = 0.3 },
    .{ .name = "joint", .ramp = &.{ 1, 3, 11 }, .base = 0.4 },
    // the cyborg's machine arm: orange metal, sand on the lit planes (never the robots' blue)
    .{ .name = "plate", .ramp = &.{ 2, 5, 7, 9 }, .base = 0.45 },
    // lamp eyes: warm, hot (about to strike), off; sand, orange and snow glow at night
    .{ .name = "lamp", .ramp = &.{ 7, 9, 15 }, .base = 0.7, .detail = true },
    .{ .name = "lamp_hot", .ramp = &.{ 4, 7, 9 }, .base = 0.6, .detail = true },
    .{ .name = "lamp_off", .ramp = &.{ 1, 3 }, .base = 0.5, .detail = true },
    // the cyborg's armor schemes (lane cyborg2, cyborg.py CYBORG_SCHEME): a dark base, the
    // top planes one light step up, the far sides ink; snow only in the drawn stamps
    .{ .name = "armor_night", .ramp = &.{ 1, 3, 10 }, .base = 0.45 },
    .{ .name = "armor_plum", .ramp = &.{ 1, 2, 10 }, .base = 0.45 },
    .{ .name = "armor_orchid", .ramp = &.{ 1, 10, 12 }, .base = 0.45 },
    // the cyborg arm's recolors (review 2026-12-03-cyborg3, cyborg.py CYBORG_ARM): round 1's
    // plate (wine rust orange sand) in other hues on the same px, white or sand top planes;
    // the joints (boots: ink wine rust) purple for all of them
    .{ .name = "plate_violet", .ramp = &.{ 2, 10, 12, 15 }, .recolors = "plate" },
    .{ .name = "plate_venom", .ramp = &.{ 2, 10, 8, 15 }, .recolors = "plate" },
    .{ .name = "plate_dawn", .ramp = &.{ 2, 10, 12, 9 }, .recolors = "plate" },
    .{ .name = "joint_violet", .ramp = &.{ 1, 2, 10 }, .recolors = "boots" },
    // lane creatures-a (collie.py, banger.py): a black coat with sand patches, a thin
    // aerial, a rust gas bottle with orange bands, a brass horn, dark iron legs, the bang's
    // flash and its core, steam puffs, the snow lamp (roll only)
    .{ .name = "collie_coat", .ramp = &.{ 1, 3, 3 }, .base = 0.5 },
    .{ .name = "collie_patch", .ramp = &.{ 5, 9, 9 }, .base = 0.5 },
    .{ .name = "aerial", .ramp = &.{ 5, 9 }, .base = 0.6, .detail = true },
    .{ .name = "bottle", .ramp = &.{ 2, 5, 5, 7 }, .base = 0.45 },
    .{ .name = "bottle_band", .ramp = &.{ 5, 7, 9 }, .base = 0.5 },
    .{ .name = "brass", .ramp = &.{ 5, 7, 9, 9 }, .base = 0.55 },
    .{ .name = "iron", .ramp = &.{ 1, 3, 3 }, .base = 0.45 },
    .{ .name = "flash", .ramp = &.{ 4, 7, 7, 9 }, .base = 0.6 },
    .{ .name = "flash_core", .ramp = &.{ 9, 15, 15 }, .base = 0.7 },
    .{ .name = "puff", .ramp = &.{ 13, 15 }, .base = 0.6 },
    .{ .name = "lamp_snow", .ramp = &.{ 13, 15, 15 }, .base = 0.8, .detail = true },
    // lane creatures-b (kite.py, pigeonhole.py): the kite's sand canvas on wine struts and
    // its red ribbon, the reel's coil of wire in sky, the sorter's wine wood, its navy roll
    // shutter, the ink inside its slots, a full slot's sand lamp
    .{ .name = "kite_canvas", .ramp = &.{ 5, 7, 9 }, .base = 0.55 },
    .{ .name = "kite_strut", .ramp = &.{ 1, 2, 5 }, .base = 0.45 },
    .{ .name = "kite_ribbon", .ramp = &.{ 2, 4, 4 }, .base = 0.5 },
    .{ .name = "reel_coil", .ramp = &.{ 3, 13, 13, 15 }, .base = 0.5 },
    .{ .name = "sorter_wood", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.5 },
    .{ .name = "sorter_shutter", .ramp = &.{ 1, 3, 3, 11 }, .base = 0.45 },
    .{ .name = "sorter_hole", .ramp = &.{ 1, 1, 3 }, .base = 0.45 },
    .{ .name = "sorter_lamp", .ramp = &.{ 7, 9 }, .base = 0.8, .detail = true },
    // houses (lane house, agent/blender/house.py): walls, roofs and their parts
    .{ .name = "thatch", .ramp = &.{ 2, 5, 7, 9 }, .base = 0.36, .seam = true },
    .{ .name = "plaster", .ramp = &.{ 11, 13, 15 }, .base = 0.5 },
    .{ .name = "timber", .ramp = &.{ 1, 2, 5 }, .base = 0.5, .seam = true },
    .{ .name = "stone", .ramp = &.{ 1, 2, 5, 7 }, .base = 0.4, .seam = true },
    .{ .name = "stone_dark", .ramp = &.{ 1, 2, 2, 5 }, .base = 0.4, .seam = true },
    .{ .name = "slate", .ramp = &.{ 1, 3, 3, 11, 13 }, .base = 0.2, .seam = true },
    .{ .name = "glass", .ramp = &.{ 1, 3, 13 }, .base = 0.2 },
    .{ .name = "paint_blue", .ramp = &.{ 3, 11, 13 }, .base = 0.45, .seam = true },
    .{ .name = "paint_red", .ramp = &.{ 2, 4, 12 }, .base = 0.45, .seam = true },
    .{ .name = "paint_snow", .ramp = &.{ 13, 15 }, .base = 0.5, .seam = true },
    .{ .name = "sheet", .ramp = &.{ 3, 11, 13, 15 }, .base = 0.35, .seam = true },
    .{ .name = "sheet_rust", .ramp = &.{ 2, 5, 7 }, .base = 0.3, .seam = true },
    .{ .name = "solar", .ramp = &.{ 1, 3, 11 }, .base = 0.25 },
    .{ .name = "glint", .ramp = &.{13}, .detail = true },
    .{ .name = "flower", .ramp = &.{ 4, 12 }, .detail = true },
    .{ .name = "wood_end", .ramp = &.{ 2, 5, 7 }, .base = 0.55, .seam = true },
    // the vampire (lane vampire, agent/blender/vampire.py): an ink and navy coat, blue only
    // where the light hits square, a wine lining lit red at most, snow skin shaded sky,
    // black hair with a blue sheen (apart from the collar from behind), ink trousers
    .{ .name = "vampire_coat", .ramp = &.{ 1, 3, 3, 3, 11 }, .base = 0.4 },
    .{ .name = "vampire_lining", .ramp = &.{ 1, 2, 2, 2, 4 }, .base = 0.4 },
    .{ .name = "vampire_skin", .ramp = &.{ 13, 15, 15 }, .base = 0.55 },
    .{ .name = "vampire_hair", .ramp = &.{ 1, 3, 11 }, .base = 0.45 },
    .{ .name = "vampire_ink", .ramp = &.{ 1, 1, 3 }, .base = 0.45 },
    // the player's hair on the vampire (round 2): a bigger mass, so navy holds it and blue
    // shows only as the sheen (the user: colors stay accents)
    .{ .name = "vampire_hair_dim", .ramp = &.{ 1, 3, 3, 11 }, .base = 0.5 },
    // the fan collar's inside around the head (the user: the inside of the upper collar in
    // another color; picked red over pink and purple): red over wine
    .{ .name = "vampire_collar_red", .ramp = &.{ 1, 2, 4, 4 }, .base = 0.5 },
    // a's thatch reworked (the user: plain a read as an orange mass with rays): calmer and
    // darker straws, no sand (house.py THATCH)
    .{ .name = "thatch_rust", .ramp = &.{ 2, 5, 7 }, .base = 0.2, .seam = true },
    .{ .name = "thatch_old", .ramp = &.{ 2, 5, 5, 7 }, .base = 0.15, .seam = true },
    .{ .name = "thatch_dark", .ramp = &.{ 1, 2, 5 }, .base = 0.35, .seam = true },
    // a window's glass lit from inside at night (house.py LIT, a glowing overlay): orange
    // and sand only, both glow; every other part of the house a hole: it hides what is
    // behind it and stays clear
    .{ .name = "glass_lit", .ramp = &.{ 7, 9 }, .base = 0.25 },
    .{ .name = "hole", .ramp = &.{0}, .base = 0 },
    // the barn's slates: its slopes face sideways, away from the light, so a higher base
    // gives them b's blue
    .{ .name = "slate_side", .ramp = &.{ 1, 3, 3, 11, 13 }, .base = 0.45, .seam = true },
    // lane tripod (tripod.py): wine and rust wooden legs, sand clamp bands, ink spiked
    // shoes, a navy lens (the game draws its core), the orange bob on a bare ink string,
    // the sky level vial with a snow bubble, the death's snow crack (details listed before
    // the ones they sit on: the first detail with enough samples wins)
    .{ .name = "tripod_leg", .ramp = &.{ 2, 5, 5 }, .base = 0.2 },
    // brass whose front faces show orange, top faces sand, the far side rust, undersides wine
    .{ .name = "tripod_brass", .ramp = &.{ 2, 5, 7, 9 }, .base = 0.52 },
    .{ .name = "tripod_band", .ramp = &.{9}, .detail = true },
    .{ .name = "tripod_shoe", .ramp = &.{1}, .base = 0.5 },
    .{ .name = "tripod_crack", .ramp = &.{15}, .detail = true },
    .{ .name = "tripod_lens", .ramp = &.{3}, .detail = true },
    .{ .name = "tripod_bob", .ramp = &.{ 7, 9 }, .base = 0.55 },
    .{ .name = "tripod_string", .ramp = &.{1}, .detail = true, .bare = true },
    .{ .name = "tripod_bubble", .ramp = &.{15}, .detail = true },
    .{ .name = "tripod_vial", .ramp = &.{13}, .detail = true },
};

pub fn material_index(name: []const u8) ?u8 {
    for (materials, 0..) |m, i| if (std.mem.eql(u8, m.name, name)) return @intCast(i);
    return null;
}

// the material each one renders as: itself, or the one it recolors
const renders_as = blk: {
    @setEvalBranchQuota(100_000);
    var r: [materials.len]u8 = undefined;
    for (materials, &r, 0..) |m, *as, i| as.* = if (m.recolors) |n| material_index(n).? else i;
    break :blk r;
};

pub const Vertex = struct { x: f32, y: f32, d: f32, n: [3]f32 };
pub const Tri = struct { part: u16, mat: u8, v: [3]Vertex };
pub const Mark = struct { key: []const u8, x: f32, y: f32, ang: f32 };

pub const Shot = struct {
    w: usize,
    h: usize,
    // the export's ground point in the cell and its tilt (`ground` line), for `Relief`
    ground: ?[3]f32 = null,
    // per frame: its triangles and marks
    tris: [][]Tri,
    marks: [][]Mark,
};

fn floats(it: *std.mem.TokenIterator(u8, .scalar), out: []f32) !void {
    for (out) |*f| f.* = try std.fmt.parseFloat(f32, it.next() orelse return error.Short);
}

// the frames of one shot from an export
pub fn parse(gpa: std.mem.Allocator, text: []const u8, shot: []const u8) !Shot {
    var w: usize = 16;
    var h: usize = 32;
    var ground: ?[3]f32 = null;
    var tris: std.ArrayList([]Tri) = .empty;
    var marks: std.ArrayList([]Mark) = .empty;
    var cur_tris: std.ArrayList(Tri) = .empty;
    var cur_marks: std.ArrayList(Mark) = .empty;
    var in_shot = false;
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var it = std.mem.tokenizeScalar(u8, line, ' ');
        const kind = it.next() orelse continue;
        if (std.mem.eql(u8, kind, "cell")) {
            w = try std.fmt.parseInt(usize, it.next() orelse "", 10);
            h = try std.fmt.parseInt(usize, it.next() orelse "", 10);
        } else if (std.mem.eql(u8, kind, "ground")) {
            var g: [3]f32 = undefined;
            try floats(&it, &g);
            ground = g;
        } else if (std.mem.eql(u8, kind, "frame")) {
            if (in_shot) {
                try tris.append(gpa, try cur_tris.toOwnedSlice(gpa));
                try marks.append(gpa, try cur_marks.toOwnedSlice(gpa));
            }
            in_shot = std.mem.eql(u8, it.next() orelse "", shot);
        } else if (!in_shot) {
            continue;
        } else if (std.mem.eql(u8, kind, "mark")) {
            var v: [3]f32 = undefined;
            const key = it.next() orelse return error.Short;
            try floats(&it, &v);
            try cur_marks.append(gpa, .{ .key = key, .x = v[0], .y = v[1], .ang = v[2] });
        } else if (std.mem.eql(u8, kind, "tri")) {
            const part = try std.fmt.parseInt(u16, it.next() orelse "", 10);
            const mat = material_index(it.next() orelse "") orelse return error.NoMaterial;
            var t: Tri = .{ .part = part, .mat = mat, .v = undefined };
            for (&t.v) |*vx| {
                var f: [6]f32 = undefined;
                try floats(&it, &f);
                vx.* = .{ .x = f[0], .y = f[1], .d = f[2], .n = .{ f[3], f[4], f[5] } };
            }
            try cur_tris.append(gpa, t);
        }
    }
    if (in_shot) {
        try tris.append(gpa, try cur_tris.toOwnedSlice(gpa));
        try marks.append(gpa, try cur_marks.toOwnedSlice(gpa));
    }
    if (tris.items.len == 0) return error.NoSuchShot;
    return .{ .w = w, .h = h, .ground = ground, .tris = tris.items, .marks = marks.items };
}

const Samples = struct {
    w: usize,
    h: usize,
    depth: []f32,
    mat: []u8,
    part: []u16,
    normal: [][3]f32,

    fn init(gpa: std.mem.Allocator, w: usize, h: usize) !Samples {
        const n = w * ss * h * ss;
        const s: Samples = .{
            .w = w * ss,
            .h = h * ss,
            .depth = try gpa.alloc(f32, n),
            .mat = try gpa.alloc(u8, n),
            .part = try gpa.alloc(u16, n),
            .normal = try gpa.alloc([3]f32, n),
        };
        @memset(s.depth, -std.math.inf(f32));
        @memset(s.mat, none);
        return s;
    }
};

fn edge(a: Vertex, b: Vertex, x: f32, y: f32) f32 {
    return (b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x);
}

fn fill(s: *Samples, t: Tri) void {
    const v = t.v;
    const area = edge(v[0], v[1], v[2].x, v[2].y);
    if (@abs(area) < 1e-6) return;
    const fss: f32 = ss;
    const lo_x = @min(v[0].x, @min(v[1].x, v[2].x)) * fss;
    const hi_x = @max(v[0].x, @max(v[1].x, v[2].x)) * fss;
    const lo_y = @min(v[0].y, @min(v[1].y, v[2].y)) * fss;
    const hi_y = @max(v[0].y, @max(v[1].y, v[2].y)) * fss;
    const x0: usize = @intFromFloat(std.math.clamp(@floor(lo_x), 0, @as(f32, @floatFromInt(s.w))));
    const x1: usize = @intFromFloat(std.math.clamp(@ceil(hi_x), 0, @as(f32, @floatFromInt(s.w))));
    const y0: usize = @intFromFloat(std.math.clamp(@floor(lo_y), 0, @as(f32, @floatFromInt(s.h))));
    const y1: usize = @intFromFloat(std.math.clamp(@ceil(hi_y), 0, @as(f32, @floatFromInt(s.h))));
    for (y0..y1) |sy| for (x0..x1) |sx| {
        const px = (@as(f32, @floatFromInt(sx)) + 0.5) / fss;
        const py = (@as(f32, @floatFromInt(sy)) + 0.5) / fss;
        const w0 = edge(v[1], v[2], px, py) / area;
        const w1 = edge(v[2], v[0], px, py) / area;
        const w2 = 1 - w0 - w1;
        if (w0 < 0 or w1 < 0 or w2 < 0) continue;
        const d = w0 * v[0].d + w1 * v[1].d + w2 * v[2].d;
        const i = sy * s.w + sx;
        if (d <= s.depth[i]) continue;
        s.depth[i] = d;
        s.mat[i] = t.mat;
        s.part[i] = t.part;
        for (0..3) |k| s.normal[i][k] = w0 * v[0].n[k] + w1 * v[1].n[k] + w2 * v[2].n[k];
    };
}

// one art pixel after resolving its samples; tint: the recoloring material it shows; sy:
// the screen row of its nearest sample, n: its unit normal (x right, y away, z up)
const Pixel = struct {
    mat: u8 = none,
    part: u16 = 0,
    depth: f32 = 0,
    level: f32 = 0,
    tint: u8 = none,
    sy: f32 = 0,
    n: [3]f32 = .{ 0, 0, 0 },
};

fn resolve(s: *const Samples, x: usize, y: usize) Pixel {
    var count: [materials.len]u8 = @splat(0);
    for (0..ss) |j| for (0..ss) |i| {
        const m = s.mat[(y * ss + j) * s.w + x * ss + i];
        if (m != none) count[renders_as[m]] += 1;
    };
    var pick: u8 = none;
    for (materials, 0..) |m, i| if (m.detail and count[i] >= detail_share) {
        pick = @intCast(i);
        break;
    };
    if (pick == none) {
        var total: u32 = 0;
        var best: u8 = 0;
        for (count, 0..) |c, i| {
            total += c;
            if (c > best) {
                best = c;
                pick = @intCast(i);
            }
        }
        if (total < cover_share) return .{};
    }
    var n: [3]f32 = .{ 0, 0, 0 };
    var out: Pixel = .{ .mat = pick, .depth = -std.math.inf(f32) };
    for (0..ss) |j| for (0..ss) |i| {
        const at = (y * ss + j) * s.w + x * ss + i;
        const m = s.mat[at];
        if (m == none or renders_as[m] != pick) continue;
        if (m != pick) out.tint = m;
        for (0..3) |k| n[k] += s.normal[at][k];
        if (s.depth[at] > out.depth) {
            out.depth = s.depth[at];
            out.part = s.part[at];
            out.sy = (@as(f32, @floatFromInt(y * ss + j)) + 0.5) / ss;
        }
    };
    const len = @sqrt(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
    if (len > 0) out.n = .{ n[0] / len, n[1] / len, n[2] / len };
    const ll = @sqrt(light[0] * light[0] + light[1] * light[1] + light[2] * light[2]);
    const lit = n[0] * light[0] + n[1] * light[1] + n[2] * light[2];
    const b = if (len > 0) lit / (len * ll) else 0;
    out.level = std.math.clamp(materials[pick].base + b * 0.5, 0, 1);
    return out;
}

// the ramp step for a light level, held at the previous frame's step when close
fn band(m: Material, level: f32, prev: ?u8) u8 {
    const steps: f32 = @floatFromInt(m.ramp.len - 1);
    const at = level * steps;
    if (prev) |p| {
        if (@abs(at - @as(f32, @floatFromInt(p))) < 0.5 + hold) return p;
    }
    return @intFromFloat(@round(at));
}

// the biggest frame in px (a house: 16 x 12 tiles)
pub const max_cell = 256 * 192;

// a pattern laid over one material in screen space: per px a step on its ramp added to the
// rendered band (the user's own pixels as texture, the render's light kept)
pub const Texture = struct { mat: u8, w: usize, h: usize, step: []const i8 };

// pad: clear px added on both sides of the cell, the figure stays where it was in it (a
// pose leaving the cell keeps its full silhouette and outline)
pub const Options = struct {
    flash: bool = false,
    lines: bool = true,
    pad: usize = 0,
    tex: []const Texture = &.{},
    // filled per px like the output (needs the shot's ground): terrain stamps (a house)
    relief: ?[]Relief = null,
};

// a figure px as terrain: art px above its ground point (0 for clear and ground px) and
// its normal in the sprite's frame (x right, y down, z toward the viewer); outline px take
// a neighbour's
pub const Relief = struct { drawn: bool = false, lift: u8 = 0, normal: [3]f32 = .{ 0, 0, 1 } };
const max_lift = 127;
// the render bakes its light: normals tilt half as far, so the sun leaves slates facing
// the view flat (a full tilt darkened them in patches at noon); walls and sides still turn
const relief_tilt = 0.5;

// renders every frame of a shot side by side into `out` ((w + 2 pad) * frames x h palette
// indices)
pub fn render(gpa: std.mem.Allocator, shot: Shot, opt: Options) ![]u8 {
    const w = shot.w + 2 * opt.pad;
    const h = shot.h;
    const pad: f32 = @floatFromInt(opt.pad);
    const nf = shot.tris.len;
    const out = try gpa.alloc(u8, w * nf * h);
    @memset(out, 0);
    var prev_mat = try gpa.alloc(u8, w * h);
    var prev_band = try gpa.alloc(u8, w * h);
    @memset(prev_mat, none);
    const pix = try gpa.alloc(Pixel, w * h);
    const color = try gpa.alloc(u8, w * h);
    const before = try gpa.alloc(u8, w * h);
    for (shot.tris, 0..) |tris, f| {
        var s = try Samples.init(gpa, w, h);
        for (tris) |t| {
            var moved = t;
            for (&moved.v) |*v| v.x += pad;
            fill(&s, moved);
        }
        for (0..h) |y| for (0..w) |x| {
            pix[y * w + x] = resolve(&s, x, y);
        };
        for (pix, 0..) |p, i| {
            if (p.mat == none) {
                color[i] = 0;
                prev_mat[i] = none;
                continue;
            }
            const m = materials[p.mat];
            const keep: ?u8 = if (prev_mat[i] == p.mat) prev_band[i] else null;
            const b = band(m, p.level, keep);
            prev_mat[i] = p.mat;
            prev_band[i] = b;
            color[i] = m.ramp[b];
        }
        if (opt.lines) contour(pix, color, w, h);
        merge_lone(pix, color, w, h, null);
        for (opt.tex) |t| texture(pix, color, prev_band, h, t);
        for (pix) |p| {
            if (p.tint == none) continue;
            @memcpy(before, color);
            recolor(pix, color, w, h);
            merge_lone(pix, color, w, h, before);
            break;
        }
        if (opt.flash) {
            for (color) |*c| if (c.* != 0) {
                c.* = snow;
            };
        }
        outline(color, pix, w, h);
        for (0..h) |y| @memcpy(out[y * w * nf + f * w ..][0..w], color[y * w ..][0..w]);
        if (opt.relief) |r| {
            const g = shot.ground orelse return error.NoGround;
            relief(pix, color, w, h, g, r[f * w ..], w * nf);
        }
    }
    return out;
}

// with tilt k a point at x, y (away), z (up) shows at screen row gy - z - y k with depth
// z k - y, so its height is (gy - sy + k d) / (1 + k^2); a normal turns into the view's
// frame: down is minus the screen's up (0, k, 1), toward the viewer is (0, -1, k)
fn relief(
    pix: []const Pixel,
    color: []const u8,
    w: usize,
    h: usize,
    g: [3]f32,
    out: []Relief,
    stride: usize,
) void {
    const k = g[2];
    const norm = @sqrt(1 + k * k);
    const near = [_][2]isize{ .{ 0, 1 }, .{ 0, -1 }, .{ -1, 0 }, .{ 1, 0 } };
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        var p = pix[i];
        if (color[i] != 0 and p.mat == none) for (near) |o| {
            const nx = @as(isize, @intCast(x)) + o[0];
            const ny = @as(isize, @intCast(y)) + o[1];
            if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
            const q = pix[@as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx))];
            if (q.mat == none) continue;
            p = q;
            break;
        };
        if (color[i] == 0 or p.mat == none) {
            out[y * stride + x] = .{};
            continue;
        }
        const z = (g[1] - p.sy + k * p.depth) / (1 + k * k);
        const n = p.n;
        const v = [3]f32{
            n[0] * relief_tilt,
            -(k * n[1] + n[2]) / norm * relief_tilt,
            (k * n[2] - n[1]) / norm,
        };
        const len = @sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
        out[y * stride + x] = .{
            .drawn = true,
            .lift = @intFromFloat(std.math.clamp(@round(z), 0, max_lift)),
            .normal = .{ v[0] / len, v[1] / len, v[2] / len },
        };
    };
}

// the farther of two neighbours gets a line: ink where materials meet with a gap (the
// masses of the figure read apart, like the outline), else the material's darkest step;
// never on the silhouette's edge (no double lines with the outline)
fn contour(pix: []const Pixel, color: []u8, w: usize, h: usize) void {
    for (0..h) |y| for (0..w) |x| {
        const p = pix[y * w + x];
        if (p.mat == none or materials[p.mat].detail) continue;
        const near = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        // the silhouette's own pixels keep their color: the outline lines them already
        if (at_edge(pix, w, h, x, y)) continue;
        for (near) |o| {
            const nx = @as(isize, @intCast(x)) + o[0];
            const ny = @as(isize, @intCast(y)) + o[1];
            if (nx < 0 or ny < 0 or nx >= w or ny >= h) continue;
            const q = pix[@as(usize, @intCast(ny)) * w + @as(usize, @intCast(nx))];
            if (q.mat == none or q.part == p.part) continue;
            const gap = q.depth - p.depth;
            const apart = q.mat != p.mat or materials[p.mat].seam;
            const other = apart and !materials[q.mat].detail;
            if (other and gap > ink_depth and is_inked(p.mat, q.mat)) {
                color[y * w + x] = ink;
                break;
            }
            if ((other and gap > seam_depth) or gap > line_depth) {
                color[y * w + x] = materials[p.mat].ramp[0];
                break;
            }
        }
    };
}

fn at_edge(pix: []const Pixel, w: usize, h: usize, x: usize, y: usize) bool {
    if (x == 0 or y == 0 or x + 1 == w or y + 1 == h) return true;
    const i = y * w + x;
    return pix[i - 1].mat == none or pix[i + 1].mat == none or pix[i - w].mat == none or
        pix[i + w].mat == none;
}

// a pixel with no neighbour of its color (an orphan, 8 neighbours, as `px grade` counts
// them) takes the color most of its figure neighbours share; details stay. after a recolor
// (`before`: the colors it started from) only the orphans it made
fn merge_lone(pix: []const Pixel, color: []u8, w: usize, h: usize, before: ?[]const u8) void {
    var buf: [max_cell]u8 = undefined;
    const copy = buf[0 .. w * h];
    @memcpy(copy, color);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        const p = pix[i];
        if (p.mat == none or materials[p.mat].detail) continue;
        var count: [16]u8 = @splat(0);
        var alone = true;
        var was_alone = true;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
            const at = (y + dy - 1) * w + x + dx - 1;
            const c = copy[at];
            if (c == copy[i]) alone = false;
            if (c != 0) count[c] += 1;
            if (before) |b| was_alone = was_alone and b[at] != b[i];
        };
        if (!alone or (before != null and was_alone)) continue;
        const best = std.mem.indexOfMax(u8, &count);
        if (count[best] > 0) color[i] = @intCast(best);
    };
}

// a recolored px takes its own ramp's step for the step it shows of the material it renders
// as; a color a lone px took from another recolored material's ramp (merge_lone) maps by
// that one; a px they enclose (`enclosed` of 8 neighbours) in one of those steps recolors
// with them: to the eye it was theirs (a far hand seen between plates)
fn recolor(pix: []const Pixel, color: []u8, w: usize, h: usize) void {
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        const p = pix[i];
        if (p.mat == none or (p.tint == none and materials[p.mat].detail)) continue;
        var tint: u8 = if (p.tint != none and shows(p.tint, color[i])) p.tint else none;
        var n: u8 = 0;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            if (x + dx < 1 or y + dy < 1 or x + dx > w or y + dy > h) continue;
            const t = pix[(y + dy - 1) * w + x + dx - 1].tint;
            if (t == none) continue;
            n += 1;
            if (tint == none and shows(t, color[i])) tint = t;
        };
        if (tint == none or (p.tint == none and n < enclosed)) continue;
        const shape = materials[renders_as[tint]].ramp;
        color[i] = materials[tint].ramp[std.mem.indexOfScalar(u8, shape, color[i]).?];
    };
}

// the color is a step of the material the recolor renders as
fn shows(tint: u8, c: u8) bool {
    return std.mem.indexOfScalar(u8, materials[renders_as[tint]].ramp, c) != null;
}

// the texture's steps on its material's px that still show their band (lines and merged
// px stay), wrapped in screen space
fn texture(pix: []const Pixel, color: []u8, bands: []const u8, h: usize, t: Texture) void {
    const w = pix.len / h;
    const m = materials[t.mat];
    const top: isize = @intCast(m.ramp.len - 1);
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (pix[i].mat != t.mat or color[i] != m.ramp[bands[i]]) continue;
        const s = @as(isize, bands[i]) + t.step[(y % t.h) * t.w + x % t.w];
        color[i] = m.ramp[@intCast(std.math.clamp(s, 0, top))];
    };
}

// clear pixels touching the figure on a side become ink (bare materials' px grow none)
fn outline(color: []u8, pix: []const Pixel, w: usize, h: usize) void {
    var buf: [max_cell]u8 = undefined;
    const copy = buf[0 .. w * h];
    for (copy, color, pix) |*c, src, p| {
        c.* = if (p.mat != none and materials[p.mat].bare) 0 else src;
    }
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        if (color[i] != 0) continue;
        const touches = (x > 0 and copy[i - 1] != 0) or (x + 1 < w and copy[i + 1] != 0) or
            (y > 0 and copy[i - w] != 0) or (y + 1 < h and copy[i + w] != 0);
        if (touches) color[i] = ink;
    };
}

fn square(part: u16, mat: u8, x0: f32, y0: f32, x1: f32, y1: f32, d: f32) [2]Tri {
    const n: [3]f32 = .{ 0, -1, 0 };
    const a: Vertex = .{ .x = x0, .y = y0, .d = d, .n = n };
    const b: Vertex = .{ .x = x1, .y = y0, .d = d, .n = n };
    const c: Vertex = .{ .x = x1, .y = y1, .d = d, .n = n };
    const e: Vertex = .{ .x = x0, .y = y1, .d = d, .n = n };
    return .{
        .{ .part = part, .mat = mat, .v = .{ a, b, c } },
        .{ .part = part, .mat = mat, .v = .{ a, c, e } },
    };
}

test "a square fills its pixels, gets an ink outline outside, nothing else" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = material_index("skin").?;
    var tris = square(0, skin, 2, 2, 6, 6, 0);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    for (0..8) |y| for (0..8) |x| {
        const inside = x >= 2 and x < 6 and y >= 2 and y < 6;
        const ring = !inside and x >= 1 and x < 7 and y >= 1 and y < 7 and
            !((x == 1 or x == 6) and (y == 1 or y == 6));
        const c = px[y * 8 + x];
        if (inside) try t.expect(std.mem.indexOfScalar(u8, materials[skin].ramp, c) != null);
        if (ring) try t.expectEqual(@as(u8, ink), c);
        if (!inside and !ring) try t.expectEqual(@as(u8, 0), c);
    };
}

test "a bare string grows no outline, the square under it keeps its own" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = material_index("skin").?;
    const string = material_index("tripod_string").?;
    var tris: [4]Tri = undefined;
    tris[0..2].* = square(0, string, 3, 0, 4, 5, 0);
    tris[2..4].* = square(1, skin, 2, 5, 6, 7, 0);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    for (0..4) |y| {
        try t.expectEqual(@as(u8, ink), px[y * 8 + 3]);
        try t.expectEqual(@as(u8, 0), px[y * 8 + 2]);
        try t.expectEqual(@as(u8, 0), px[y * 8 + 4]);
    }
    try t.expectEqual(@as(u8, ink), px[4 * 8 + 2]);
    try t.expectEqual(@as(u8, ink), px[5 * 8 + 1]);
}

test "a pupil shows with a quarter of a pixel, nearer parts win, flash is snow" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = material_index("skin").?;
    const pupil = material_index("pupil").?;
    var tris: [6]Tri = undefined;
    tris[0..2].* = square(0, skin, 1, 1, 7, 7, 0);
    tris[2..4].* = square(1, pupil, 3, 3, 3.5, 3.5, 1);
    tris[4..6].* = square(2, skin, 5, 1, 7, 7, -1);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const px = try render(gpa, shot, .{});
    try t.expectEqual(@as(u8, 1), px[3 * 8 + 3]);
    const flash = try render(gpa, shot, .{ .flash = true });
    try t.expectEqual(@as(u8, snow), flash[4 * 8 + 4]);
    try t.expectEqual(@as(u8, ink), flash[0 * 8 + 4]);
}

test "pad: a figure past the cell's edge stays whole and outlined, nothing else moves" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const skin = material_index("skin").?;
    var tris = square(0, skin, -2, 2, 3, 6, 0);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
    const cut = try render(gpa, shot, .{});
    const pad = 4;
    const whole = try render(gpa, shot, .{ .pad = pad });
    try t.expect(cut[3 * 8] != ink and cut[3 * 8] != 0);
    try t.expectEqual(@as(u8, ink), whole[3 * 16 + pad - 3]);
    for (0..8) |y| for (1..8) |x| {
        try t.expectEqual(cut[y * 8 + x], whole[y * 16 + pad + x]);
    };
}

test "new materials sit after every older one: older exports render the same" {
    // a material counts only where a triangle uses it; armor_orchid was the last before the
    // arm recolors
    try std.testing.expectEqual(@as(?u8, 28), material_index("lamp_off"));
    try std.testing.expectEqual(@as(?u8, 29), material_index("armor_night"));
    try std.testing.expectEqual(@as(?u8, 31), material_index("armor_orchid"));
    for (materials[0..32]) |m| try std.testing.expect(m.recolors == null);
}

test "the collie and banger materials sit after the armor schemes" {
    const last_older = material_index("armor_orchid").?;
    for ([_][]const u8{ "collie_coat", "aerial", "bottle", "brass", "flash", "lamp_snow" }) |n|
        try std.testing.expect(material_index(n).? > last_older);
}

test "house materials sit after the armor schemes; a texture steps only its material" {
    const t = std.testing;
    try t.expect(material_index("thatch").? > material_index("armor_orchid").?);
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const stone = material_index("stone").?;
    const skin = material_index("skin").?;
    var tris: [4]Tri = undefined;
    tris[0..2].* = square(0, stone, 1, 1, 5, 7, 0);
    tris[2..4].* = square(1, skin, 5, 1, 9, 7, 0);
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 10, .h = 8, .tris = &frames, .marks = &marks };
    const plain = try render(gpa, shot, .{});
    const step = [_]i8{ 1, -1 };
    const tex = [_]Texture{.{ .mat = stone, .w = 2, .h = 1, .step = &step }};
    const laid = try render(gpa, shot, .{ .tex = &tex });
    const ramp = materials[stone].ramp;
    const at = std.mem.indexOfScalar(u8, ramp, plain[3 * 10 + 2]).?;
    try t.expectEqual(ramp[at + 1], laid[3 * 10 + 2]);
    try t.expectEqual(ramp[at - 1], laid[3 * 10 + 3]);
    for (0..8) |y| for (5..10) |x| try t.expectEqual(plain[y * 10 + x], laid[y * 10 + x]);
}

test "the vampire's materials come after the older ones, dark ramps on the palette" {
    const t = std.testing;
    const names = [_][]const u8{
        "vampire_coat",       "vampire_lining", "vampire_skin",
        "vampire_hair",       "vampire_ink",    "vampire_hair_dim",
        "vampire_collar_red",
    };
    for (names) |n| {
        const i = material_index(n).?;
        try t.expect(i > material_index("armor_orchid").?);
        const m = materials[i];
        try t.expect(!m.detail);
        for (m.ramp) |c| try t.expect(c >= 1 and c <= snow);
        // the coat, lining, hair and ink start at ink: a muted base, color only lit
        if (!std.mem.eql(u8, n, "vampire_skin")) try t.expectEqual(@as(u8, ink), m.ramp[0]);
    }
    const hair = material_index("vampire_hair").?;
    try t.expect(is_inked(hair, material_index("vampire_coat").?));
    try t.expect(!is_inked(hair, material_index("vampire_ink").?));
    try t.expect(is_inked(material_index("vampire_hair_dim").?, material_index("vampire_coat").?));
    const red = material_index("vampire_collar_red").?;
    try t.expect(is_inked(material_index("vampire_skin").?, red));
}

test "relief: a front wall rises a px a row from its ground line and faces down" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const stone = material_index("stone").?;
    // the wall at y 0 from z 0 to 6 over x 1..5, ground row 8, tilt 1: depth = z
    const n: [3]f32 = .{ 0, -1, 0 };
    const v = [4]Vertex{
        .{ .x = 1, .y = 8, .d = 0, .n = n }, .{ .x = 5, .y = 8, .d = 0, .n = n },
        .{ .x = 5, .y = 2, .d = 6, .n = n }, .{ .x = 1, .y = 2, .d = 6, .n = n },
    };
    var tris = [_]Tri{
        .{ .part = 0, .mat = stone, .v = .{ v[0], v[1], v[2] } },
        .{ .part = 0, .mat = stone, .v = .{ v[0], v[2], v[3] } },
    };
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const g: [3]f32 = .{ 0, 8, 1 };
    const shot: Shot = .{ .w = 6, .h = 8, .ground = g, .tris = &frames, .marks = &marks };
    const r = try gpa.alloc(Relief, 6 * 8);
    _ = try render(gpa, shot, .{ .relief = r });
    for (2..8) |y| try t.expectEqual(@as(u8, @intCast(8 - y)), r[y * 6 + 3].lift);
    try t.expect(r[4 * 6 + 3].normal[1] > 0.4 and r[4 * 6 + 3].normal[2] > 0.8);
    // the outline px above the wall takes the top row's, clear px stay ground
    try t.expectEqual(r[2 * 6 + 3].lift, r[1 * 6 + 3].lift);
    try t.expectEqual(@as(u8, 0), r[0 * 6 + 3].lift);
}

test "a band holds from the previous frame near a step, moves past it" {
    const m: Material = .{ .name = "x", .ramp = &.{ 1, 2, 3, 4 } };
    try std.testing.expectEqual(@as(u8, 1), band(m, 0.5, 1));
    try std.testing.expectEqual(@as(u8, 2), band(m, 0.5, null));
    try std.testing.expectEqual(@as(u8, 3), band(m, 0.95, 1));
}

test "the kite and sorter materials sit after the older ones and shade inside their ramps" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const names = [_][]const u8{
        "kite_canvas", "kite_strut",     "kite_ribbon", "reel_coil",
        "sorter_wood", "sorter_shutter", "sorter_hole", "sorter_lamp",
    };
    for (names) |n| {
        const m = material_index(n).?;
        try t.expect(m > material_index("armor_orchid").?);
        var tris = square(0, m, 1, 1, 7, 7, 0);
        for (&tris) |*tri| for (&tri.v, 0..) |*v, j| {
            v.n = .{ -0.9 + 0.6 * @as(f32, @floatFromInt(j)), -0.3, 0.4 };
        };
        var frames = [_][]Tri{&tris};
        var marks = [_][]Mark{&.{}};
        const shot: Shot = .{ .w = 8, .h = 8, .tris = &frames, .marks = &marks };
        const px = try render(arena.allocator(), shot, .{});
        for (px[2 * 8 + 2 .. 2 * 8 + 6]) |c| {
            try t.expect(std.mem.indexOfScalar(u8, materials[m].ramp, c) != null);
        }
    }
}

test "parse picks one shot's frames and marks" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const text =
        \\cell 8 8
        \\frame a 0
        \\mark hand 1 2 30
        \\tri 0 skin 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
        \\frame b 0
        \\tri 0 skin 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
        \\frame a 1
        \\tri 0 hair 0 0 0 0 0 1 4 0 0 0 0 1 0 4 0 0 0 1
    ;
    const s = try parse(arena.allocator(), text, "a");
    try t.expectEqual(@as(usize, 2), s.tris.len);
    try t.expectEqual(@as(f32, 30), s.marks[0][0].ang);
    try t.expectEqual(material_index("hair").?, s.tris[1][0].mat);
}

test "materials added later leave the older ones' output byte equal (base 19f2071)" {
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const names = [_][]const u8{
        "skin", "plate", "lamp",  "lamp_hot", "lamp_off", "joint",
        "rust", "shell", "metal", "pupil",    "moss",     "claw",
    };
    var tris: [names.len]Tri = undefined;
    for (names, &tris, 0..) |n, *tri, i| {
        const x: f32 = @floatFromInt(1 + (i % 6) * 3);
        const y: f32 = @floatFromInt(1 + (i / 6) * 4);
        const nz: f32 = @as(f32, @floatFromInt(i)) / 12.0;
        const a: Vertex = .{ .x = x, .y = y, .d = nz, .n = .{ -0.5 + nz, -0.6, 0.4 + nz } };
        const b: Vertex = .{ .x = x + 3.5, .y = y + 0.25, .d = nz, .n = .{ 0.3, -0.2, 0.9 } };
        const c: Vertex = .{ .x = x + 0.5, .y = y + 3.5, .d = nz, .n = .{ -0.9, 0.1, 0.2 } };
        tri.* = .{ .part = @intCast(i), .mat = material_index(n).?, .v = .{ a, b, c } };
    }
    var frames = [_][]Tri{&tris};
    var marks = [_][]Mark{&.{}};
    const shot: Shot = .{ .w = 22, .h = 10, .tris = &frames, .marks = &marks };
    const px = try render(arena.allocator(), shot, .{});
    const want = "0111111111111111111000" ++ "1777999fff999333bbb100" ++
        "1777999fff999333bbb100" ++ "1771791ff1991331bb1000" ++ "0111111111111111111000" ++
        "1755dddfff111888fff100" ++ "1775dddfff111888fff100" ++ "1551dd1ff1111881ff1000" ++
        "0110110110110110110000" ++ "0000000000000000000000";
    for (px, want) |p, w| try t.expectEqual(try std.fmt.charToDigit(w, 16), p);
}

// overlapping squares (the arm's two materials, body materials of other colors, a rivet) at
// stepped depths and normals over two frames (the band hold), the arm rendered as plate, joint
fn arm_scene(gpa: std.mem.Allocator, plate: []const u8, joint: []const u8) ![]u8 {
    const names = [_][]const u8{ plate, "shell", joint, "moss", plate, "pupil", joint, plate };
    var frames: [2][]Tri = undefined;
    for (&frames, 0..) |*fr, f| {
        fr.* = try gpa.alloc(Tri, names.len * 2);
        const lean: f32 = @floatFromInt(f);
        for (names, 0..) |n, i| {
            const x: f32 = @floatFromInt(1 + i % 4 * 4);
            const y: f32 = @floatFromInt(1 + i / 4 * 5 + f);
            const d: f32 = @floatFromInt(i % 3);
            const k: f32 = @floatFromInt(i);
            const sq = square(@intCast(i), material_index(n).?, x, y, x + 6, y + 6, d);
            for (sq, fr.*[i * 2 ..][0..2]) |tri, *to| {
                to.* = tri;
                for (&to.v, 0..) |*v, j| {
                    const jf: f32 = @floatFromInt(j);
                    v.n = .{ -0.8 + 0.25 * k, -0.6 + 0.1 * jf, 0.3 + 0.1 * k * lean };
                }
            }
        }
    }
    var marks = [_][]Mark{ &.{}, &.{} };
    const shot: Shot = .{ .w = 24, .h = 16, .tris = &frames, .marks = &marks };
    return render(gpa, shot, .{});
}

test "a recolor renders its material's px and lines, its steps take the new ramp's colors" {
    // the body's colors differ from both arms': every px is the old one through the step map
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const old = try arm_scene(arena.allocator(), "plate", "boots");
    const new = try arm_scene(arena.allocator(), "plate_violet", "joint_violet");
    var to: [16]u8 = undefined;
    for (&to, 0..) |*c, i| c.* = @intCast(i);
    to[5] = 10;
    to[7] = 12;
    to[9] = 15;
    var seen: [16]bool = @splat(false);
    for (old, new) |o, n| {
        try t.expectEqual(to[o], n);
        seen[o] = true;
    }
    for ([_]u8{ 2, 3, 5, 7, 9 }) |c| try t.expect(seen[c]);
}

test "px the recolored ones enclose or lend their color to go with them" {
    // a 1x2 skin island in the plate's orange (a far hand between plates) and a lone joint px
    // that merge_lone gave the plate's orange
    const t = std.testing;
    var arena = std.heap.ArenaAllocator.init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    var px: [2][]u8 = undefined;
    const arms = [2][2][]const u8{ .{ "plate", "boots" }, .{ "plate_violet", "joint_violet" } };
    for (arms, &px) |arm, *out| {
        var tris: [6]Tri = undefined;
        tris[0..2].* = square(0, material_index(arm[0]).?, 1, 1, 11, 9, 0);
        tris[2..4].* = square(1, material_index("skin").?, 3, 3, 4, 5, 0.1);
        tris[4..6].* = square(2, material_index(arm[1]).?, 7, 4, 8, 5, 0.1);
        var frames = [_][]Tri{&tris};
        var marks = [_][]Mark{&.{}};
        out.* = try render(gpa, .{ .w = 12, .h = 10, .tris = &frames, .marks = &marks }, .{});
    }
    for ([_]usize{ 3 * 12 + 3, 4 * 12 + 3, 4 * 12 + 7 }) |i| {
        try t.expectEqual(@as(u8, 7), px[0][i]);
        try t.expectEqual(@as(u8, 12), px[1][i]);
    }
}
