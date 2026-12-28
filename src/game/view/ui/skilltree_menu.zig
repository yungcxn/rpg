//! the skill tree menu: the atlas as a view through the tree, nodes, bloom, cursor, board

const std = @import("std");
const vecmath = @import("engine:vecmath.zig");
const ease = @import("engine:ease.zig");
const player_pack = @import("../../art/player/pack.zig");
const skilltree_word = @import("../../ui/skilltree_word.zig");
const Spot = @import("../../skilltree/Spot.zig");
const node = @import("../../skilltree/node.zig");
const SkilltreeMenu = @import("../../ui/SkilltreeMenu.zig");
const Skilltree = @import("../../Skilltree.zig");
const ui_text = @import("../../ui/text.zig");
const Strings = @import("../../ui/text/Strings.zig");
const lettering = @import("lettering.zig");
const art_hud = @import("../../art/hud.zig");
const base_sheet = @import("../../art/base/sheet.zig");
const skilltree = @import("../../art/menu/skilltree.zig");
const atlas = @import("../../art/menu/atlas.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");

const atlas_w = atlas.w;
const atlas_h = atlas.tree_h;
// a sprite is at most 63 tiles wide: the tree is drawn in two, first tile column and tiles
const halves = [2][2]u8{ .{ 0, 38 }, .{ 38, atlas_w / layout.tile_px - 38 } };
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

pub fn camera(menu: *const SkilltreeMenu, view: [2]f32) [2]f32 {
    const x = std.math.clamp(menu.focus[0] - view[0] / 2, 0, @max(0, atlas_w - view[0]));
    const bottom = @max(0, atlas_h - view[1]);
    const y = std.math.clamp(menu.focus[1] - view_up, 0, bottom);
    if (!menu.rising()) return .{ @round(x), @round(y) };
    const land = std.math.clamp(SkilltreeMenu.spot_of(menu.selected)[1] - view_up, 0, bottom);
    return .{ @round(x), @round(bottom + (land - bottom) * menu.rise_of()) };
}

const ring_table = blk: {
    @setEvalBranchQuota(4000);
    var rings = std.EnumArray(node.Id, u8).initFill(0);
    var tops = std.EnumArray(node.Track, u8).initFill(0);
    for (std.enums.values(node.Id)) |node_id| switch (node.info(node_id).unlocks) {
        .level => |level| tops.set(level.track, @max(tops.get(level.track), level.at)),
        .rule, .class_rule, .class_art => {},
    };
    for (std.enums.values(node.Id)) |node_id| switch (node.info(node_id).unlocks) {
        .level => |level| {
            const count = tops.get(level.track);
            const step: u8 = if (count <= 3) 2 else 1;
            rings.set(node_id, skilltree.level_rings - step * (count - level.at));
        },
        .rule, .class_rule, .class_art => {},
    };
    break :blk rings;
};

pub fn ring_of(node_id: node.Id) u8 {
    return ring_table.get(node_id);
}

fn branch_of(node_id: node.Id) u8 {
    return @intCast(@backingInt(node.info(node_id).branch));
}

fn owned_in(tree: *const Skilltree, branch: node.Branch) [2]u32 {
    const all = branch_nodes.getPtrConst(branch);
    return .{ @intCast(tree.owned.intersectWith(all.*).count()), @intCast(all.count()) };
}

const branch_nodes = blk: {
    @setEvalBranchQuota(4000);
    var out: std.EnumArray(node.Branch, Skilltree.Owned) = .initFill(.empty);
    for (std.enums.values(node.Id)) |node_id| {
        out.getPtr(node.info(node_id).branch).insert(node_id);
    }
    break :blk out;
};

pub fn draw(
    out: []layout.Sprite,
    menu: *const SkilltreeMenu,
    tree: *const Skilltree,
    view: [2]f32,
) usize {
    const cam = camera(menu, view);
    var n: usize = 0;
    for (halves) |half| {
        const left, const tiles = half;
        const x: f32 = @floatFromInt(@as(u32, left) * layout.tile_px);
        const w = @as(u32, tiles) * layout.tile_px;
        out[n] = cell.menu_atlas(x - cam[0], -cam[1], left, w, atlas_h);
        n += 1;
    }
    n += buds(out[n..], menu, tree, cam, view);
    if (menu.anim) |anim| n += bloom(out[n..], anim, cam);
    n += hold_ring(out[n..], menu, cam);
    if (!menu.rising()) n += cursor(out[n..], menu, cam);
    const slide = menu.slide_of();
    if (slide > 0) {
        const tag_rise = skilltree.tag_size[1] + tag_at[1];
        n += tag(out[n..], tree, menu.selected, @round((slide - 1) * tag_rise));
        const board_drop = skilltree.board_size[1] + board_gap;
        n += board(out[n..], menu, tree, view, @round((1 - slide) * board_drop));
    }
    return n;
}

fn buds(
    out: []layout.Sprite,
    menu: *const SkilltreeMenu,
    tree: *const Skilltree,
    cam: [2]f32,
    view: [2]f32,
) usize {
    const breathe = menu.ticks / 15 % 2 == 0;
    var n: usize = 0;
    for (std.enums.values(node.Id)) |node_id| {
        const at = SkilltreeMenu.spot_of(node_id);
        const screen_x = at[0] - cam[0];
        const screen_y = at[1] + bud_dy - cam[1];
        const off_x = screen_x < -20 or screen_x > view[0] + 20;
        if (off_x or screen_y < -30 or screen_y > view[1] + 20) continue;
        const branch = branch_of(node_id);
        const state = SkilltreeMenu.status(tree, node_id);
        if (state == .dark) continue;
        const slot: u8 = blk: {
            const ring = ring_of(node_id);
            const settled = if (ring == 0)
                skilltree.stage_slot(SkilltreeMenu.stages - 1)
            else
                skilltree.level_slot(ring);
            if (menu.anim) |anim| if (anim.node == node_id) {
                const stage = SkilltreeMenu.stage_of(anim) orelse 0;
                if (stage == SkilltreeMenu.stages - 1) break :blk settled;
                break :blk skilltree.stage_slot(stage);
            };
            break :blk switch (state) {
                .owned => settled,
                .dark, .locked, .no_tool, .small_body => skilltree.slot_locked,
                .too_dear => skilltree.slot_dear,
                .buyable => if (breathe)
                    skilltree.slot_rim
                else
                    skilltree.stage_slot(0),
            };
        };
        out[n] = skilltree.node(branch, slot, screen_x, screen_y);
        n += 1;
    }
    return n;
}

fn bloom(out: []layout.Sprite, anim: SkilltreeMenu.Anim, cam: [2]f32) usize {
    var n: usize = 0;
    const at = SkilltreeMenu.spot_of(anim.node);
    const branch = branch_of(anim.node);
    const middle_x, const middle_y = bud_middle(at, cam);
    if (SkilltreeMenu.light_of(anim)) |progress| {
        const lead = Spot.all.getPtrConst(anim.node).twig;
        const head = ease.smoothstep(progress) * vecmath.path_len(lead);
        for (trail) |step| {
            const along = head - @as(f32, @floatFromInt(step)) * twig_step;
            if (along < 0) break;
            const spot = vecmath.path_at(lead, along);
            const which: skilltree.Small = which: {
                if (step < 3) break :which .light_big;
                if (step < 9) break :which .light_mid;
                break :which .light_dot;
            };
            out[n] = skilltree.small(which, spot[0] - cam[0], spot[1] - cam[1]);
            n += 1;
        }
    }
    if (SkilltreeMenu.burst_of(anim)) |progress| {
        for (0..petals) |step| {
            const index: f32 = @floatFromInt(step);
            const angle = index / petals * std.math.tau + 0.4;
            const speed = 14 + @as(f32, @floatFromInt(step % 3)) * 5;
            const petal_x = @round(middle_x + @cos(angle) * speed * progress);
            const fall = 18 * progress * progress;
            const petal_y = @round(middle_y + @sin(angle) * speed * progress * 0.8 + fall);
            if (progress < 0.9) {
                const fresh = progress < 0.55;
                out[n] = skilltree.petal(branch, step % 2 == 1, fresh, petal_x, petal_y);
                n += 1;
            }
        }
        if (progress < 0.3) {
            const radius: u8 = @intFromFloat(@round(9 + progress * 30));
            out[n] = skilltree.ring(radius, progress >= 0.15, middle_x, middle_y);
            n += 1;
        }
        if (progress < 0.6) {
            const step: usize = @intFromFloat(progress * 20);
            for (glints, 0..) |glint, glint_index| {
                if ((step + glint_index) % 3 == 0) continue;
                const glint_x = @round(middle_x + glint[0]);
                const glint_y = @round(middle_y + glint[1] - progress * 6);
                out[n] = skilltree.small(.glint, glint_x, glint_y);
                n += 1;
            }
        }
    }
    for (std.enums.values(node.Id)) |child| {
        const progress = SkilltreeMenu.waking(anim, child) orelse continue;
        const middle = bud_middle(SkilltreeMenu.spot_of(child), cam);
        const radius: u8 = @intFromFloat(@round(6 + progress * 10));
        out[n] = skilltree.ring(radius, progress >= 0.5, middle[0], middle[1]);
        n += 1;
    }
    return n;
}

fn hold_ring(out: []layout.Sprite, menu: *const SkilltreeMenu, cam: [2]f32) usize {
    if (menu.hold == 0) return 0;
    const middle = bud_middle(SkilltreeMenu.spot_of(menu.selected), cam);
    const frame = @min(menu.hold, skilltree.arc_frames);
    out[0] = skilltree.arc(frame, middle[0], middle[1]);
    return 1;
}

// the screen point the cursor frames and every ring circles: a bud's middle
fn bud_middle(spot: [2]f32, cam: [2]f32) [2]f32 {
    return .{ spot[0] - cam[0], spot[1] + bud_dy - cam[1] - cursor_dy };
}

fn cursor(out: []layout.Sprite, menu: *const SkilltreeMenu, cam: [2]f32) usize {
    const breathe: f32 = @floatFromInt(menu.ticks / 20 % 2);
    return cursor_corners(out, bud_middle(menu.cursor, cam), breathe);
}

fn cursor_corners(out: []layout.Sprite, middle: [2]f32, breathe: f32) usize {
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
    for (art_hud.cursor, corners, 0..) |sheet_cell, corner, i| {
        out[i] = cell.hud(@round(corner[0]), @round(corner[1]), sheet_cell);
    }
    return 4;
}

const tag_look: ui_text.Look = .{ .plain = .gild };

const tag_middles = blk: {
    @setEvalBranchQuota(200_000);
    var widest: u32 = 0;
    for (ui_text.languages) |lang| for (std.enums.values(node.Branch)) |branch| {
        const all = owned_in(&.{}, branch)[1];
        const name = lang.tree_menu.branches.get(branch);
        const words = lang.tree_menu;
        const plain = std.fmt.comptimePrint(words.count, .{ name, all, all });
        const line = if (branch == .body)
            plain ++ std.fmt.comptimePrint(words.raises, .{player_pack.levels})
        else
            plain;
        widest = @max(widest, @as(u32, @intCast(ui_text.layout.extent(line, tag_look).width())));
    };
    const room = skilltree.tag_size[0] - 2 * skilltree.tag_text_inset;
    break :blk skilltree.tag_middles + (widest -| room + 15) / 16;
};
const tag_w = 16 + tag_middles * 16 + skilltree.tag_end_w;

const plank: ui_text.layout.Space = .{
    .w = skilltree.board_text_x[1] - skilltree.board_text_x[0],
    .edge = 0,
};
const count_space: ui_text.layout.Space = .{ .w = plank.w - capsule_pitch, .edge = 0 };
const board_name_look: ui_text.Look = .{ .plain = .gild };

const tag_space: ui_text.layout.Space = .{ .w = tag_w, .edge = skilltree.tag_text_inset };

fn tag(
    out: []layout.Sprite,
    tree: *const Skilltree,
    node_id: node.Id,
    dy: f32,
) usize {
    const y = tag_at[1] + dy;
    out[0] = skilltree.tag_piece(tag_at[0], y, 0, 1);
    for (0..tag_middles) |middle| {
        const middle_x = tag_at[0] + 16 + @as(f32, @floatFromInt(middle * 16));
        const look = 1 + @as(u8, @intCast(middle % 2));
        out[1 + middle] = skilltree.tag_piece(middle_x, y, look, 1);
    }
    const end_x = tag_at[0] + 16 + tag_middles * 16;
    const end_look = 1 + skilltree.tag_middles;
    out[1 + tag_middles] = skilltree.tag_piece(end_x, y, end_look, 3);
    var n: usize = 2 + tag_middles;

    const branch = node.info(node_id).branch;
    const count = owned_in(tree, branch);
    var buf: [40]u8 = undefined;
    // a dark branch's tag: no name until its ring is found
    const menu_words = ui_text.lang.tree_menu;
    const open_line = switch (branch) {
        .body => body_line(ui_text.lang, tree, node_id),
        .blade, .signal, .hands, .forms, .cyborg, .vampire, .wolf, .pirate => std.fmt.bufPrint(
            &buf,
            menu_words.count,
            .{ menu_words.branches.get(branch), count[0], count[1] },
        ) catch unreachable,
    };
    const line = if (tree.branch_open(branch)) open_line else menu_words.unknown;
    const x = tag_at[0] + @as(f32, @floatFromInt(tag_space.x_of(line, tag_look, .center)));
    const text_y = y + skilltree.tag_text_y;
    n += lettering.text_at(out[n..], line, x, text_y, .{ .plain = .gild });
    return n;
}

// the body branch raises him: his level, or the one the node looked at would bring
fn body_line(
    comptime lang: *const Strings,
    tree: *const Skilltree,
    node_id: node.Id,
) []const u8 {
    const after = tree.player_level_after(node_id);
    const raises = after > tree.player_level();
    const lines = comptime body_lines(lang);
    return lines[@intFromBool(raises)][owned_in(tree, .body)[0]][after - 1];
}

const body_nodes = owned_in(&.{}, .body)[1];

// every line written ahead: at a level, on the way to one
fn body_lines(
    comptime lang: *const Strings,
) [2][body_nodes + 1][player_pack.levels][]const u8 {
    @setEvalBranchQuota(200_000);
    const words = lang.tree_menu;
    const name = words.branches.get(.body);
    var out: [2][body_nodes + 1][player_pack.levels][]const u8 = undefined;
    for (&out, .{ words.at_level, words.raises }) |*counts, format| {
        for (counts, 0..) |*levels, owned| for (levels, 1..) |*line, level| {
            line.* = std.fmt.comptimePrint(words.count, .{ name, owned, body_nodes }) ++
                std.fmt.comptimePrint(format, .{level});
        };
    }
    return out;
}

fn board(
    out: []layout.Sprite,
    menu: *const SkilltreeMenu,
    tree: *const Skilltree,
    view: [2]f32,
    dy: f32,
) usize {
    const board_x = @floor((view[0] - skilltree.board_size[0]) / 2);
    const board_y = view[1] - skilltree.board_size[1] - board_gap + dy;
    out[0] = skilltree.board(board_x, board_y);
    var n: usize = 1;
    const node_id = menu.selected;
    const words = ui_text.lang.tree.getPtrConst(node_id);
    const state = SkilltreeMenu.status(tree, node_id);
    const text_x = board_x + skilltree.board_text_x[0];
    const name_y = board_y + skilltree.board_name_y;
    const about_y = board_y + skilltree.board_about_y;
    const dark = state == .dark;
    const name = if (dark) ui_text.lang.tree_menu.unknown else words.name;
    n += lettering.text_at(out[n..], name, text_x, name_y, .{ .plain = board_name_look.plain });
    var have_buf: [16]u8 = undefined;
    const held = ui_text.lang.tree_menu.enhancers;
    const have = std.fmt.bufPrint(&have_buf, held, .{tree.enhancers}) catch unreachable;
    const have_x = text_x + @as(f32, @floatFromInt(count_space.x_of(have, .{}, .right)));
    const have_left = have_x + @as(f32, @floatFromInt(ui_text.layout.extent(have, .{}).left));
    n += lettering.text_at(out[n..], have, have_x, name_y, .{});
    const held_x = text_x + @as(f32, @floatFromInt(plank.w)) - 2;
    out[n] = skilltree.small(.capsule_pink, held_x, name_y + 5);
    n += 1;
    if (state != .owned) {
        const cost = node.info(node_id).cost;
        const first = have_left - 8 - @as(f32, @floatFromInt(@as(u32, cost) * capsule_pitch));
        for (0..cost) |capsule| {
            const short = state == .too_dear and capsule >= tree.enhancers;
            const which: skilltree.Small = if (short) .capsule_red else .capsule_pink;
            const capsule_x: f32 = @floatFromInt(capsule * capsule_pitch);
            out[n] = skilltree.small(which, first + capsule_x + 3, name_y + 5);
            n += 1;
        }
    }
    var note_buf: [64]u8 = undefined;
    const about = about: {
        if (menu.note) |why| break :about refusal(ui_text.lang, &note_buf, tree, node_id, why);
        if (dark) break :about refusal(ui_text.lang, &note_buf, tree, node_id, .dark);
        break :about words.about;
    };
    n += lettering.text_at(out[n..], about, text_x, about_y, .{});
    return n;
}

fn refusal(
    comptime lang: *const Strings,
    buf: []u8,
    tree: *const Skilltree,
    node_id: node.Id,
    why: SkilltreeMenu.Status,
) []const u8 {
    const info = node.info(node_id);
    const menu_words = lang.tree_menu;
    return switch (why) {
        .locked => if (info.alt) |alt|
            std.fmt.bufPrint(buf, menu_words.needs_two, .{
                lang.tree.getPtrConst(info.parent.?).name,
                lang.tree.getPtrConst(alt).name,
            }) catch unreachable
        else
            std.fmt.bufPrint(buf, menu_words.needs_one, .{
                lang.tree.getPtrConst(info.parent.?).name,
            }) catch unreachable,
        .small_body => std.fmt.bufPrint(buf, menu_words.needs_one, .{
            lang.tree.getPtrConst(node.body_node(node_id).?).name,
        }) catch unreachable,
        .dark => menu_words.find_its_ring,
        .no_tool => switch (info.needs) {
            .tool => |tool| std.fmt.bufPrint(buf, menu_words.find_tool, .{
                menu_words.tools.get(tool),
            }) catch unreachable,
            .any_form => menu_words.find_a_ring,
            .none, .found => menu_words.not_yet,
        },
        .too_dear => blk: {
            const short = info.cost - @min(info.cost, tree.enhancers);
            break :blk if (short == 1)
                std.fmt.bufPrint(buf, menu_words.more_enhancers[0], .{short}) catch unreachable
            else
                std.fmt.bufPrint(buf, menu_words.more_enhancers[1], .{short}) catch unreachable;
        },
        .owned, .buyable => "",
    };
}

test "the camera follows the focus and stays inside the atlas" {
    var menu: SkilltreeMenu = .{};
    for ([_][2]f32{ .{ 0, 0 }, .{ 480, 360 }, .{ atlas_w, atlas_h } }) |focus| {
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
    for (std.enums.values(node.Id)) |node_id| {
        var tree: Skilltree = .{ .enhancers = 0 };
        const why = SkilltreeMenu.status(&tree, node_id);
        if (why == .owned or why == .buyable) continue;
        inline for (ui_text.languages) |lang| {
            const line = refusal(lang, &buf, &tree, node_id, why);
            try std.testing.expect(line.len > 0);
            try std.testing.expect(plank.fits(line, .{}, .left));
        }
    }
}

test "the tag's line fits between its nails at every branch's full count" {
    var buf: [40]u8 = undefined;
    inline for (ui_text.languages) |lang| {
        for (std.enums.values(node.Branch)) |branch| {
            const all = owned_in(&.{}, branch)[1];
            const name = lang.tree_menu.branches.get(branch);
            const line = try std.fmt.bufPrint(&buf, lang.tree_menu.count, .{ name, all, all });
            try std.testing.expect(tag_space.fits(line, tag_look, .center));
        }
        for (comptime body_lines(lang)) |counts| for (counts) |levels| for (levels) |line| {
            try std.testing.expect(tag_space.fits(line, tag_look, .center));
        };
    }
}

test "the body's tag says his level, and the one a node brings before it is bought" {
    var tree: Skilltree = .{ .owned = .empty };
    const Seen = struct { node: node.Id, says: []const u8 };
    const seen = [_]Seen{
        .{ .node = .body_root, .says = "Body 0 of 6, to level 2" },
        .{ .node = .body_a1, .says = "Body 1 of 6, level 2" },
        .{ .node = .body_a2, .says = "Body 2 of 6, to level 3" },
        .{ .node = .body_b1, .says = "Body 3 of 6, level 3" },
        .{ .node = .body_b2, .says = "Body 4 of 6, to level 4" },
        .{ .node = .body_tip, .says = "Body 5 of 6, to level 5" },
    };
    for (seen) |one| {
        const line = body_line(ui_text.lang, &tree, one.node);
        try std.testing.expectEqualStrings(one.says, line);
        tree.owned.insert(one.node);
    }
    const line = body_line(ui_text.lang, &tree, .body_root);
    try std.testing.expectEqualStrings("Body 6 of 6, level 5", line);
}

test "the board's lines stay on the planks: about inside, the name clear of the cost" {
    try std.testing.expect(skilltree_word.max_about_px <= plank.w);
    var have_buf: [16]u8 = undefined;
    inline for (ui_text.languages) |lang| {
        const have = try std.fmt.bufPrint(&have_buf, lang.tree_menu.enhancers, .{999});
        for (std.enums.values(node.Id)) |node_id| {
            const cost: i32 = node.info(node_id).cost;
            const left = count_space.x_of(
                have,
                .{},
                .right,
            ) + ui_text.layout.extent(have, .{}).left;
            const room = left - 8 - cost * capsule_pitch - 4;
            const name_space: ui_text.layout.Space = .{ .w = @intCast(room), .edge = 0 };
            const name = lang.tree.get(node_id).name;
            try std.testing.expect(name_space.fits(name, board_name_look, .left));
        }
    }
}

test "a chain's top level shows the full look and the lower ones spread evenly" {
    const t = std.testing;
    try t.expectEqual(@as(u8, 3), ring_of(.saber_2));
    try t.expectEqual(@as(u8, 5), ring_of(.saber_3));
    try t.expectEqual(@as(u8, 3), ring_of(.claws_2));
    try t.expectEqual(@as(u8, 5), ring_of(.claws_3));
    try t.expectEqual(@as(u8, 5), ring_of(.red_eyes));
    try t.expectEqual(@as(u8, 0), ring_of(.blade_root));
    for (std.enums.values(node.Id)) |node_id| {
        try t.expect(ring_of(node_id) <= skilltree.level_rings);
    }
}

test "the rise moves the camera every tick in a tall view too and lands where it settles" {
    for ([_][2]f32{ .{ 320, 180 }, .{ 420, 360 }, .{ 640, 600 } }) |view| {
        var tree: Skilltree = .{};
        var menu: SkilltreeMenu = .{ .selected = .punch_2 };
        menu.open();
        const start = camera(&menu, view);
        var last = start;
        var stills: usize = 0;
        for (0..SkilltreeMenu.rise_ticks) |_| {
            _ = menu.step(&tree, .{});
            const cam = camera(&menu, view);
            try std.testing.expect(cam[1] <= last[1]);
            if (cam[1] == last[1]) stills += 1;
            last = cam;
        }
        if (start[1] - last[1] > 4 * SkilltreeMenu.rise_ticks) try std.testing.expect(stills <=
            2);
        try std.testing.expect(!menu.rising());
        try std.testing.expectEqual(last, camera(&menu, view));
    }
}

test "the hold arc and every ring circle the middle the cursor frames" {
    const middle = bud_middle(.{ 200, 150 }, .{ 40, 30 });
    var corners: [4]layout.Sprite = undefined;
    _ = cursor_corners(&corners, middle, 0);
    const size: f32 = art_hud.cursor_px;
    const framed = [2]f32{
        corners[0].x + corners[3].x + size,
        corners[0].y + corners[3].y + size,
    };
    const full_arc = skilltree.arc(skilltree.arc_frames, middle[0], middle[1]);
    try expect_ringed(framed, full_arc);
    const first_radius = skilltree.ring_first_radius;
    for (first_radius..first_radius + skilltree.ring_frames) |radius| {
        for ([_]bool{ false, true }) |sand| {
            const ring = skilltree.ring(@intCast(radius), sand, middle[0], middle[1]);
            try expect_ringed(framed, ring);
        }
    }
}

// within half a px: an odd wide ring has no middle on the even cursor frame
fn expect_ringed(framed: [2]f32, sprite: layout.Sprite) !void {
    const drawn = drawn_ends_sum(sprite);
    for (framed, drawn) |want, got| try std.testing.expect(@abs(want - got) <= 1);
}

// a menu sprite's drawn px on screen: left plus right edge, top plus bottom edge
fn drawn_ends_sum(sprite: layout.Sprite) [2]f32 {
    const sheet_cell: layout.Cell = @bitCast(sprite.cell);
    const size: layout.Size = @bitCast(sprite.size);
    const tile: usize = layout.tile_px;
    var low = [2]usize{ std.math.maxInt(usize), std.math.maxInt(usize) };
    var high = [2]usize{ 0, 0 };
    for (0..size.h * tile) |y| for (0..size.w * tile) |x| {
        const pixel = base_sheet.menu_pixel(sheet_cell.tx * tile + x, sheet_cell.ty * tile + y);
        if (pixel == 0) continue;
        low = .{ @min(low[0], x), @min(low[1], y) };
        high = .{ @max(high[0], x + 1), @max(high[1], y + 1) };
    };
    return .{
        2 * sprite.x + @as(f32, @floatFromInt(low[0] + high[0])),
        2 * sprite.y + @as(f32, @floatFromInt(low[1] + high[1])),
    };
}
