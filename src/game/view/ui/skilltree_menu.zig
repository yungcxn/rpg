//! the skill tree menu: the atlas as a view through the tree, nodes, bloom, cursor, board

const std = @import("std");
const ui_skilltree_words = @import("../../ui/skilltree_words.zig");
const skilltree_spots = @import("../../skilltree/spots.zig");
const skilltree_nodes = @import("../../skilltree/nodes.zig");
const UiSkilltreeMenu = @import("../../ui/SkilltreeMenu.zig");
const Skilltree = @import("../../Skilltree.zig");
const ui_text = @import("../../ui/text.zig");
const UiTextStrings = @import("../../ui/text/Strings.zig");
const lettering = @import("lettering.zig");
const art_hud = @import("../../art/hud.zig");
const art_base_sheet = @import("../../art/base/sheet.zig");
const art_menu_skilltree = @import("../../art/menu/skilltree.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const atlas_w = 960;
pub const atlas_h = 720;
const view_up = 70;
const board_gap = 2;
const cursor_half = [2]f32{ 14, 13 };
const cursor_dy = 9;
const bud_dy = 2;
const twig_step = 1.5;
const trail = [_]u8{ 0, 2, 4, 6, 9, 12, 16 };
const glints = [4][2]f32{ .{ -13, -6 }, .{ 12, -9 }, .{ 15, 5 }, .{ -10, 8 } };
const petals = 9;
const capsule_pitch = 6;
const tag_at = [2]f32{ 4, 3 };

pub fn camera(menu: *const UiSkilltreeMenu, view: [2]f32) [2]f32 {
    const x = std.math.clamp(menu.focus[0] - view[0] / 2, 0, @max(0, atlas_w - view[0]));
    const bottom = @max(0, atlas_h - view[1]);
    const y = std.math.clamp(menu.focus[1] - view_up, 0, bottom);
    if (!menu.rising()) return .{ @round(x), @round(y) };
    const land = std.math.clamp(UiSkilltreeMenu.spot_of(menu.node)[1] - view_up, 0, bottom);
    return .{ @round(x), @round(bottom + (land - bottom) * menu.rise_of()) };
}

const ring_table = blk: {
    var rings = std.EnumArray(skilltree_nodes.Id, u8).initFill(0);
    var tops = std.EnumArray(skilltree_nodes.Track, u8).initFill(0);
    for (std.enums.values(skilltree_nodes.Id)) |node| switch (skilltree_nodes.info(node).unlocks) {
        .level => |level| tops.set(level.track, @max(tops.get(level.track), level.at)),
        else => {},
    };
    for (std.enums.values(skilltree_nodes.Id)) |node| switch (skilltree_nodes.info(node).unlocks) {
        .level => |level| {
            const count = tops.get(level.track);
            const step: u8 = if (count <= 3) 2 else 1;
            rings.set(node, art_menu_skilltree.level_rings - step * (count - level.at));
        },
        else => {},
    };
    break :blk rings;
};

pub fn ring_of(node: skilltree_nodes.Id) u8 {
    return ring_table.get(node);
}

fn branch_of(node: skilltree_nodes.Id) u8 {
    return @intCast(@backingInt(skilltree_nodes.info(node).branch));
}

fn owned_in(skilltree: *const Skilltree, branch: skilltree_nodes.Branch) [2]u32 {
    var have: u32 = 0;
    var all: u32 = 0;
    for (std.enums.values(skilltree_nodes.Id)) |node| {
        if (skilltree_nodes.info(node).branch != branch) continue;
        all += 1;
        have += @intFromBool(skilltree.owned.contains(node));
    }
    return .{ have, all };
}

fn lead_len(lead: []const [2]u16) f32 {
    var total: f32 = 0;
    for (lead[0 .. lead.len - 1], lead[1..]) |from, to| total += dist(from, to);
    return total;
}

fn dist(from: [2]u16, to: [2]u16) f32 {
    const dx = @as(f32, @floatFromInt(to[0])) - @as(f32, @floatFromInt(from[0]));
    const dy = @as(f32, @floatFromInt(to[1])) - @as(f32, @floatFromInt(from[1]));
    return @sqrt(dx * dx + dy * dy);
}

fn lead_at(lead: []const [2]u16, along: f32) [2]f32 {
    var acc: f32 = 0;
    for (lead[0 .. lead.len - 1], lead[1..]) |from, to| {
        const length = dist(from, to);
        if (acc + length >= along and length > 0) {
            const share = (along - acc) / length;
            const from_x: f32 = @floatFromInt(from[0]);
            const from_y: f32 = @floatFromInt(from[1]);
            const to_x: f32 = @floatFromInt(to[0]);
            const to_y: f32 = @floatFromInt(to[1]);
            const x = from_x + (to_x - from_x) * share;
            const y = from_y + (to_y - from_y) * share;
            return .{ @round(x), @round(y) };
        }
        acc += length;
    }
    const last = lead[lead.len - 1];
    return .{ @floatFromInt(last[0]), @floatFromInt(last[1]) };
}

pub fn draw(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiSkilltreeMenu,
    skilltree: *const Skilltree,
    view: [2]f32,
) usize {
    const cam = camera(menu, view);
    var n: usize = 0;
    out[n] = engine_sheet_cell.menu_atlas(-cam[0], -cam[1], atlas_w, atlas_h);
    n += 1;
    n += buds(out[n..], menu, skilltree, cam, view);
    if (menu.anim) |anim| n += bloom(out[n..], anim, cam);
    n += hold_ring(out[n..], menu, cam);
    if (!menu.rising()) n += cursor(out[n..], menu, cam);
    const slide = menu.slide_of();
    if (slide > 0) {
        const tag_rise = art_menu_skilltree.tag_size[1] + tag_at[1];
        n += tag(out[n..], skilltree, menu.node, @round((slide - 1) * tag_rise));
        const board_drop = art_menu_skilltree.board_size[1] + board_gap;
        n += board(out[n..], menu, skilltree, view, @round((1 - slide) * board_drop));
    }
    return n;
}

fn buds(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiSkilltreeMenu,
    skilltree: *const Skilltree,
    cam: [2]f32,
    view: [2]f32,
) usize {
    const breathe = menu.ticks / 15 % 2 == 0;
    var n: usize = 0;
    for (std.enums.values(skilltree_nodes.Id)) |node| {
        const at = UiSkilltreeMenu.spot_of(node);
        const screen_x = at[0] - cam[0];
        const screen_y = at[1] + bud_dy - cam[1];
        const off_x = screen_x < -20 or screen_x > view[0] + 20;
        if (off_x or screen_y < -30 or screen_y > view[1] + 20) continue;
        const branch = branch_of(node);
        if (UiSkilltreeMenu.status(skilltree, node) == .dark) continue;
        const slot: u8 = blk: {
            const ring = ring_of(node);
            const settled = if (ring == 0)
                art_menu_skilltree.stage_slot(UiSkilltreeMenu.stages - 1)
            else
                art_menu_skilltree.level_slot(ring);
            if (menu.anim) |anim| if (anim.node == node) {
                const stage = UiSkilltreeMenu.stage_of(anim) orelse 0;
                if (stage == UiSkilltreeMenu.stages - 1) break :blk settled;
                break :blk art_menu_skilltree.stage_slot(stage);
            };
            break :blk switch (UiSkilltreeMenu.status(skilltree, node)) {
                .owned => settled,
                .dark, .locked, .no_tool => art_menu_skilltree.slot_locked,
                .too_dear => art_menu_skilltree.slot_dear,
                .buyable => if (breathe)
                    art_menu_skilltree.slot_rim
                else
                    art_menu_skilltree.stage_slot(0),
            };
        };
        out[n] = art_menu_skilltree.node(branch, slot, screen_x, screen_y);
        n += 1;
    }
    return n;
}

fn bloom(out: []engine_shaders_layout.Sprite, anim: UiSkilltreeMenu.Anim, cam: [2]f32) usize {
    var n: usize = 0;
    const at = UiSkilltreeMenu.spot_of(anim.node);
    const branch = branch_of(anim.node);
    const middle_x, const middle_y = bud_middle(at, cam);
    if (UiSkilltreeMenu.light_of(anim)) |progress| {
        const lead = skilltree_spots.spots.get(anim.node).twig;
        const head = UiSkilltreeMenu.eased(progress) * lead_len(lead);
        for (trail) |step| {
            const along = head - @as(f32, @floatFromInt(step)) * twig_step;
            if (along < 0) break;
            const spot = lead_at(lead, along);
            const which: art_menu_skilltree.Small = which: {
                if (step < 3) break :which .light_big;
                if (step < 9) break :which .light_mid;
                break :which .light_dot;
            };
            out[n] = art_menu_skilltree.small(which, spot[0] - cam[0], spot[1] - cam[1]);
            n += 1;
        }
    }
    if (UiSkilltreeMenu.burst_of(anim)) |progress| {
        for (0..petals) |step| {
            const index: f32 = @floatFromInt(step);
            const angle = index / petals * std.math.tau + 0.4;
            const speed = 14 + @as(f32, @floatFromInt(step % 3)) * 5;
            const petal_x = @round(middle_x + @cos(angle) * speed * progress);
            const fall = 18 * progress * progress;
            const petal_y = @round(middle_y + @sin(angle) * speed * progress * 0.8 + fall);
            if (progress < 0.9) {
                const fresh = progress < 0.55;
                out[n] = art_menu_skilltree.petal(branch, step % 2 == 1, fresh, petal_x, petal_y);
                n += 1;
            }
        }
        if (progress < 0.3) {
            const radius: u8 = @intFromFloat(@round(9 + progress * 30));
            out[n] = art_menu_skilltree.ring(radius, progress >= 0.15, middle_x, middle_y);
            n += 1;
        }
        if (progress < 0.6) {
            const step: usize = @intFromFloat(progress * 20);
            for (glints, 0..) |glint, glint_index| {
                if ((step + glint_index) % 3 == 0) continue;
                const glint_x = @round(middle_x + glint[0]);
                const glint_y = @round(middle_y + glint[1] - progress * 6);
                out[n] = art_menu_skilltree.small(.glint, glint_x, glint_y);
                n += 1;
            }
        }
    }
    for (std.enums.values(skilltree_nodes.Id)) |child| {
        const progress = UiSkilltreeMenu.waking(anim, child) orelse continue;
        const middle = bud_middle(UiSkilltreeMenu.spot_of(child), cam);
        const radius: u8 = @intFromFloat(@round(6 + progress * 10));
        out[n] = art_menu_skilltree.ring(radius, progress >= 0.5, middle[0], middle[1]);
        n += 1;
    }
    return n;
}

fn hold_ring(out: []engine_shaders_layout.Sprite, menu: *const UiSkilltreeMenu, cam: [2]f32) usize {
    if (menu.hold == 0) return 0;
    const middle = bud_middle(UiSkilltreeMenu.spot_of(menu.node), cam);
    const frame = @min(menu.hold, art_menu_skilltree.arc_frames);
    out[0] = art_menu_skilltree.arc(frame, middle[0], middle[1]);
    return 1;
}

// the screen point the cursor frames and every ring circles: a bud's middle
fn bud_middle(spot: [2]f32, cam: [2]f32) [2]f32 {
    return .{ spot[0] - cam[0], spot[1] + bud_dy - cam[1] - cursor_dy };
}

fn cursor(out: []engine_shaders_layout.Sprite, menu: *const UiSkilltreeMenu, cam: [2]f32) usize {
    const breathe: f32 = @floatFromInt(menu.ticks / 20 % 2);
    return cursor_corners(out, bud_middle(menu.cursor, cam), breathe);
}

fn cursor_corners(out: []engine_shaders_layout.Sprite, middle: [2]f32, breathe: f32) usize {
    const size: f32 = art_hud.cursor_px;
    const left = middle[0] - cursor_half[0] - breathe;
    const right = middle[0] + cursor_half[0] + breathe - size;
    const top = middle[1] - cursor_half[1] - breathe;
    const bottom = middle[1] + cursor_half[1] + breathe - size;
    const corners = [4][2]f32{
        .{ left, top },
        .{ right, top },
        .{ left, bottom },
        .{ right, bottom },
    };
    for (art_hud.cursor, corners, 0..) |cell, corner, i| {
        out[i] = engine_sheet_cell.hud(@round(corner[0]), @round(corner[1]), cell);
    }
    return 4;
}

const tag_look: ui_text.Look = .{ .plain = .gild };

const tag_middles = blk: {
    @setEvalBranchQuota(200_000);
    var widest: u32 = 0;
    for (ui_text.languages) |lang| for (std.enums.values(skilltree_nodes.Branch)) |branch| {
        const all = owned_in(&.{}, branch)[1];
        const name = lang.tree_menu.branches.get(branch);
        const line = std.fmt.comptimePrint(lang.tree_menu.count, .{ name, all, all });
        widest = @max(widest, @as(u32, @intCast(ui_text.layout.extent(line, tag_look).width())));
    };
    const room = art_menu_skilltree.tag_size[0] - 2 * art_menu_skilltree.tag_text_inset;
    break :blk art_menu_skilltree.tag_middles + (widest -| room + 15) / 16;
};
const tag_w = 16 + tag_middles * 16 + art_menu_skilltree.tag_end_w;

const plank: ui_text.layout.Space = .{
    .w = art_menu_skilltree.board_text_x[1] - art_menu_skilltree.board_text_x[0],
    .edge = 0,
};
const count_space: ui_text.layout.Space = .{ .w = plank.w - capsule_pitch, .edge = 0 };
const board_name_look: ui_text.Look = .{ .plain = .gild };

const tag_space: ui_text.layout.Space = .{ .w = tag_w, .edge = art_menu_skilltree.tag_text_inset };

fn tag(
    out: []engine_shaders_layout.Sprite,
    skilltree: *const Skilltree,
    node: skilltree_nodes.Id,
    dy: f32,
) usize {
    const branch = skilltree_nodes.info(node).branch;
    const y = tag_at[1] + dy;
    out[0] = art_menu_skilltree.tag_piece(tag_at[0], y, 0, 1);
    for (0..tag_middles) |middle| {
        const middle_x = tag_at[0] + 16 + @as(f32, @floatFromInt(middle * 16));
        const look = 1 + @as(u8, @intCast(middle % 2));
        out[1 + middle] = art_menu_skilltree.tag_piece(middle_x, y, look, 1);
    }
    const end_x = tag_at[0] + 16 + tag_middles * 16;
    const end_look = 1 + art_menu_skilltree.tag_middles;
    out[1 + tag_middles] = art_menu_skilltree.tag_piece(end_x, y, end_look, 3);
    var n: usize = 2 + tag_middles;

    const count = owned_in(skilltree, branch);
    var buf: [40]u8 = undefined;
    // a dark branch's tag: no name until its ring is found
    const menu_words = ui_text.lang.tree_menu;
    const line = if (!skilltree.branch_open(branch))
        menu_words.unknown
    else
        std.fmt.bufPrint(&buf, menu_words.count, .{
            menu_words.branches.get(branch),
            count[0],
            count[1],
        }) catch unreachable;
    const x = tag_at[0] + @as(f32, @floatFromInt(tag_space.x_of(line, tag_look, .center)));
    const text_y = y + art_menu_skilltree.tag_text_y;
    n += lettering.text_at(out[n..], line, x, text_y, .{ .plain = .gild });
    return n;
}

fn board(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiSkilltreeMenu,
    skilltree: *const Skilltree,
    view: [2]f32,
    dy: f32,
) usize {
    const board_x = @floor((view[0] - art_menu_skilltree.board_size[0]) / 2);
    const board_y = view[1] - art_menu_skilltree.board_size[1] - board_gap + dy;
    out[0] = art_menu_skilltree.board(board_x, board_y);
    var n: usize = 1;
    const node = menu.node;
    const words = ui_text.lang.tree.get(node);
    const state = UiSkilltreeMenu.status(skilltree, node);
    const text_x = board_x + art_menu_skilltree.board_text_x[0];
    const name_y = board_y + art_menu_skilltree.board_name_y;
    const about_y = board_y + art_menu_skilltree.board_about_y;
    const dark = state == .dark;
    const name = if (dark) ui_text.lang.tree_menu.unknown else words.name;
    n += lettering.text_at(out[n..], name, text_x, name_y, .{ .plain = board_name_look.plain });
    var have_buf: [16]u8 = undefined;
    const held = ui_text.lang.tree_menu.enhancers;
    const have = std.fmt.bufPrint(&have_buf, held, .{skilltree.enhancers}) catch unreachable;
    const have_x = text_x + @as(f32, @floatFromInt(count_space.x_of(have, .{}, .right)));
    const have_left = have_x + @as(f32, @floatFromInt(ui_text.layout.extent(have, .{}).left));
    n += lettering.text_at(out[n..], have, have_x, name_y, .{});
    const held_x = text_x + @as(f32, @floatFromInt(plank.w)) - 2;
    out[n] = art_menu_skilltree.small(.capsule_pink, held_x, name_y + 5);
    n += 1;
    if (state != .owned) {
        const cost = skilltree_nodes.info(node).cost;
        const first = have_left - 8 - @as(f32, @floatFromInt(@as(u32, cost) * capsule_pitch));
        for (0..cost) |capsule| {
            const short = state == .too_dear and capsule >= skilltree.enhancers;
            const which: art_menu_skilltree.Small = if (short) .capsule_red else .capsule_pink;
            const capsule_x: f32 = @floatFromInt(capsule * capsule_pitch);
            out[n] = art_menu_skilltree.small(which, first + capsule_x + 3, name_y + 5);
            n += 1;
        }
    }
    var note_buf: [64]u8 = undefined;
    const about = about: {
        if (menu.note) |why| break :about refusal(ui_text.lang, &note_buf, skilltree, node, why);
        if (dark) break :about refusal(ui_text.lang, &note_buf, skilltree, node, .dark);
        break :about words.about;
    };
    n += lettering.text_at(out[n..], about, text_x, about_y, .{});
    return n;
}

pub fn refusal(
    comptime lang: *const UiTextStrings,
    buf: []u8,
    skilltree: *const Skilltree,
    node: skilltree_nodes.Id,
    why: UiSkilltreeMenu.Status,
) []const u8 {
    const info = skilltree_nodes.info(node);
    const menu_words = lang.tree_menu;
    return switch (why) {
        .locked => if (info.alt) |alt|
            std.fmt.bufPrint(buf, menu_words.needs_two, .{
                lang.tree.get(info.parent.?).name,
                lang.tree.get(alt).name,
            }) catch unreachable
        else
            std.fmt.bufPrint(buf, menu_words.needs_one, .{
                lang.tree.get(info.parent.?).name,
            }) catch unreachable,
        .dark => menu_words.find_its_ring,
        .no_tool => switch (info.needs) {
            .tool => |tool| std.fmt.bufPrint(buf, menu_words.find_tool, .{
                menu_words.tools.get(tool),
            }) catch unreachable,
            .form, .any_form => menu_words.find_a_ring,
            else => menu_words.not_yet,
        },
        .too_dear => blk: {
            const short = info.cost - @min(info.cost, skilltree.enhancers);
            break :blk if (short == 1)
                std.fmt.bufPrint(buf, menu_words.more_enhancers[0], .{short}) catch unreachable
            else
                std.fmt.bufPrint(buf, menu_words.more_enhancers[1], .{short}) catch unreachable;
        },
        .owned, .buyable => "",
    };
}

test "the camera follows the focus and stays inside the atlas" {
    var menu: UiSkilltreeMenu = .{};
    for ([_][2]f32{ .{ 0, 0 }, .{ 480, 360 }, .{ 960, 720 } }) |focus| {
        menu.focus = focus;
        for ([_][2]f32{ .{ 240, 180 }, .{ 320, 180 }, .{ 420, 180 } }) |view| {
            const cam = camera(&menu, view);
            try std.testing.expect(cam[0] >= 0 and cam[0] + view[0] <= atlas_w);
            try std.testing.expect(cam[1] >= 0 and cam[1] + view[1] <= atlas_h);
        }
    }
}

test "every refusal names what is missing and fits the board" {
    var buf: [64]u8 = undefined;
    for (std.enums.values(skilltree_nodes.Id)) |node| {
        var skilltree: Skilltree = .{ .enhancers = 0 };
        const why = UiSkilltreeMenu.status(&skilltree, node);
        if (why == .owned or why == .buyable) continue;
        inline for (ui_text.languages) |lang| {
            const line = refusal(lang, &buf, &skilltree, node, why);
            try std.testing.expect(line.len > 0);
            try std.testing.expect(plank.fits(line, .{}, .left));
        }
    }
}

test "the tag's line fits between its nails at every branch's full count" {
    var buf: [40]u8 = undefined;
    inline for (ui_text.languages) |lang| for (std.enums.values(skilltree_nodes.Branch)) |branch| {
        const all = owned_in(&.{}, branch)[1];
        const name = lang.tree_menu.branches.get(branch);
        const line = try std.fmt.bufPrint(&buf, lang.tree_menu.count, .{ name, all, all });
        try std.testing.expect(tag_space.fits(line, tag_look, .center));
    };
}

test "the board's lines stay on the planks: about inside, the name clear of the cost" {
    try std.testing.expect(ui_skilltree_words.max_about_px <= plank.w);
    var have_buf: [16]u8 = undefined;
    inline for (ui_text.languages) |lang| {
        const have = try std.fmt.bufPrint(&have_buf, lang.tree_menu.enhancers, .{999});
        for (std.enums.values(skilltree_nodes.Id)) |node| {
            const cost: i32 = skilltree_nodes.info(node).cost;
            const left = count_space.x_of(
                have,
                .{},
                .right,
            ) + ui_text.layout.extent(have, .{}).left;
            const room = left - 8 - cost * capsule_pitch - 4;
            const name_space: ui_text.layout.Space = .{ .w = @intCast(room), .edge = 0 };
            const name = lang.tree.get(node).name;
            try std.testing.expect(name_space.fits(name, board_name_look, .left));
        }
    }
}

test "a chain's top level shows the full look and the lower ones spread evenly" {
    const t = std.testing;
    try t.expectEqual(@as(u8, 5), ring_of(.cannon_5));
    try t.expectEqual(@as(u8, 4), ring_of(.cannon_4));
    try t.expectEqual(@as(u8, 2), ring_of(.cannon_2));
    try t.expectEqual(@as(u8, 5), ring_of(.punch_5));
    try t.expectEqual(@as(u8, 3), ring_of(.saber_2));
    try t.expectEqual(@as(u8, 5), ring_of(.saber_3));
    try t.expectEqual(@as(u8, 3), ring_of(.claws_1));
    try t.expectEqual(@as(u8, 5), ring_of(.claws_2));
    try t.expectEqual(@as(u8, 5), ring_of(.red_eyes));
    try t.expectEqual(@as(u8, 0), ring_of(.blade_root));
    for (std.enums.values(skilltree_nodes.Id)) |node| {
        try t.expect(ring_of(node) <= art_menu_skilltree.level_rings);
    }
}

test "the rise moves the camera every tick in a tall view too and lands where it settles" {
    for ([_][2]f32{ .{ 320, 180 }, .{ 420, 360 }, .{ 640, 600 } }) |view| {
        var skilltree: Skilltree = .{};
        var menu: UiSkilltreeMenu = .{ .node = .punch_2 };
        menu.open();
        const start = camera(&menu, view);
        var last = start;
        var stills: usize = 0;
        for (0..UiSkilltreeMenu.rise_ticks) |_| {
            _ = menu.step(&skilltree, .{});
            const cam = camera(&menu, view);
            try std.testing.expect(cam[1] <= last[1]);
            if (cam[1] == last[1]) stills += 1;
            last = cam;
        }
        if (start[1] - last[1] > 4 * UiSkilltreeMenu.rise_ticks) try std.testing.expect(stills <=
            2);
        try std.testing.expect(!menu.rising());
        try std.testing.expectEqual(last, camera(&menu, view));
    }
}

test "the hold arc and every ring circle the middle the cursor frames" {
    const middle = bud_middle(.{ 200, 150 }, .{ 40, 30 });
    var corners: [4]engine_shaders_layout.Sprite = undefined;
    _ = cursor_corners(&corners, middle, 0);
    const size: f32 = art_hud.cursor_px;
    const framed = [2]f32{
        corners[0].x + corners[3].x + size,
        corners[0].y + corners[3].y + size,
    };
    const full_arc = art_menu_skilltree.arc(art_menu_skilltree.arc_frames, middle[0], middle[1]);
    try expect_ringed(framed, full_arc);
    const first_radius = art_menu_skilltree.ring_first_radius;
    for (first_radius..first_radius + art_menu_skilltree.ring_frames) |radius| {
        for ([_]bool{ false, true }) |sand| {
            const ring = art_menu_skilltree.ring(@intCast(radius), sand, middle[0], middle[1]);
            try expect_ringed(framed, ring);
        }
    }
}

// within half a px: an odd wide ring has no middle on the even cursor frame
fn expect_ringed(framed: [2]f32, sprite: engine_shaders_layout.Sprite) !void {
    const drawn = drawn_ends_sum(sprite);
    for (framed, drawn) |want, got| try std.testing.expect(@abs(want - got) <= 1);
}

// a menu sprite's drawn px on screen: left plus right edge, top plus bottom edge
fn drawn_ends_sum(sprite: engine_shaders_layout.Sprite) [2]f32 {
    const cell: engine_shaders_layout.Cell = @bitCast(sprite.cell);
    const size: engine_shaders_layout.Size = @bitCast(sprite.size);
    const tile: usize = engine_shaders_layout.tile_px;
    var low = [2]usize{ std.math.maxInt(usize), std.math.maxInt(usize) };
    var high = [2]usize{ 0, 0 };
    for (0..size.h * tile) |y| for (0..size.w * tile) |x| {
        if (art_base_sheet.menu_pixel(cell.tx * tile + x, cell.ty * tile + y) == 0) continue;
        low = .{ @min(low[0], x), @min(low[1], y) };
        high = .{ @max(high[0], x + 1), @max(high[1], y + 1) };
    };
    return .{
        2 * sprite.x + @as(f32, @floatFromInt(low[0] + high[0])),
        2 * sprite.y + @as(f32, @floatFromInt(low[1] + high[1])),
    };
}
