//! vulkan setup up to the device: instance, surface, physical device, debug messenger

const std = @import("std");
const builtin = @import("builtin");
const c = @import("c_vk_glfw");
const vk_result = @import("vk_result.zig");
const QueueFamilyIds = @import("QueueFamilyIds.zig");
const swap_chain = @import("swap_chain.zig");

const enable_validation_layers: bool = builtin.mode == .debug;
const Name = [*c]const u8;
const macos = builtin.os.tag == .macos;
const portability = if (macos) [_]Name{"VK_KHR_portability_subset"} else [_]Name{};
const extensions =
    (if (enable_validation_layers) [_]Name{c.VK_EXT_DEBUG_UTILS_EXTENSION_NAME} else [_]Name{}) ++
    (if (macos) [_]Name{c.VK_KHR_PORTABILITY_ENUMERATION_EXTENSION_NAME} else [_]Name{});
const device_extensions = portability ++ [_]Name{c.VK_KHR_SWAPCHAIN_EXTENSION_NAME};
const offscreen_device_extensions = portability;

pub const Mode = enum {
    window,
    headless_surface,
    offscreen,

    pub fn choose(headless: bool, offscreen: bool) Mode {
        if (offscreen) return .offscreen;
        return if (headless) .headless_surface else .window;
    }

    fn device_exts(self: Mode) []const [*c]const u8 {
        return if (self == .offscreen) &offscreen_device_extensions else &device_extensions;
    }
};

window: ?*c.GLFWwindow,
vk_instance: c.VkInstance,
debug_messenger: c.VkDebugUtilsMessengerEXT = null,
mode: Mode,
surface: c.VkSurfaceKHR,
phys_device: c.VkPhysicalDevice,
swap_support: swap_chain.SupportDetails,
family_ids: QueueFamilyIds,
device: c.VkDevice,

// FIXME: two module globals mirror the instance: active_mode copies self.mode so
// instance_extensions and init_surface need no parameter, fixed_size makes
// framebuffer_size(window) answer for windowless modes (Renderer, swap_chain call it). Pass
// the mode, and store the fixed size on the Base the callers already hold
var fixed_size: ?[2]u32 = null;
var active_mode: Mode = .window;

pub fn framebuffer_size(window: ?*c.GLFWwindow) [2]u32 {
    if (fixed_size) |s| return s;
    var wh: [2]c_int = .{ 0, 0 };
    c.glfwGetFramebufferSize(window, &wh[0], &wh[1]);
    return .{ @intCast(wh[0]), @intCast(wh[1]) };
}

pub fn init(
    alloc: std.mem.Allocator,
    appname: [:0]const u8,
    window_size: [2]u32,
    mode: Mode,
    quiet: bool,
) vk_result.Error!@This() {
    var self: @This() = undefined;
    self.mode = mode;
    active_mode = mode;
    fixed_size = if (mode == .window) null else window_size;
    self.window = if (mode == .window) try init_window(appname, window_size, quiet) else null;
    self.vk_instance = try init_vk_instance(alloc, appname);

    self.debug_messenger = if (comptime enable_validation_layers)
        try debug.init_debug_messenger(self.vk_instance)
    else
        null;

    self.surface = if (mode == .offscreen)
        null
    else
        try init_surface(self.vk_instance, self.window);
    const physdevices = try alloc_physdevice_slice(alloc, self.vk_instance);
    defer alloc.free(physdevices);

    const family_lists = try QueueFamilyIds.alloc_qf_slice(alloc, physdevices, self.surface);
    defer alloc.free(family_lists);

    self.phys_device, self.swap_support, self.family_ids = try pick_device(
        alloc,
        physdevices,
        family_lists,
        self.surface,
        mode,
    );

    self.device = try init_device(alloc, self.phys_device, self.family_ids, mode);

    return self;
}

pub fn deinit(self: *@This()) void {
    if (comptime enable_validation_layers) {
        debug.deinit_debug_utils_messenger_ext(
            self.vk_instance,
            self.debug_messenger,
            null,
        );
    }

    c.vkDestroyDevice(self.device, null);
    if (self.mode != .offscreen) c.vkDestroySurfaceKHR(self.vk_instance, self.surface, null);
    c.vkDestroyInstance(self.vk_instance, null);
    if (self.window == null) return;
    c.glfwDestroyWindow(self.window);
    c.glfwTerminate();
}

fn supports_dev_extensions(
    alloc: std.mem.Allocator,
    physdevice: c.VkPhysicalDevice,
    mode: Mode,
) vk_result.Error!bool {
    var extension_count: u32 = 0;
    try vk_result.require_success(
        c.vkEnumerateDeviceExtensionProperties(physdevice, null, &extension_count, null),
    );

    const supported_exts = alloc.alloc(c.VkExtensionProperties, extension_count) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    defer alloc.free(supported_exts);

    try vk_result.require_success(
        c.vkEnumerateDeviceExtensionProperties(
            physdevice,
            null,
            &extension_count,
            supported_exts.ptr,
        ),
    );

    for (mode.device_exts()) |d| {
        var is_supported = false;
        for (supported_exts) |s| {
            if (std.mem.eql(
                u8,
                std.mem.sliceTo(&s.extensionName, 0),
                std.mem.sliceTo(d, 0),
            )) {
                is_supported = true;
                break;
            }
        }
        if (!is_supported) return false;
    }
    return true;
}

fn alloc_physdevice_slice(
    alloc: std.mem.Allocator,
    instance: c.VkInstance,
) vk_result.Error![]c.VkPhysicalDevice {
    var device_count: u32 = 0;
    try vk_result.require_success(c.vkEnumeratePhysicalDevices(instance, &device_count, null));
    const physdevices = alloc.alloc(c.VkPhysicalDevice, device_count) catch
        return vk_result.Error.ErrorOutOfHostMemory;
    try vk_result.require_success(
        c.vkEnumeratePhysicalDevices(instance, &device_count, physdevices.ptr),
    );
    return physdevices;
}

fn instance_extensions(
    alloc: std.mem.Allocator,
) vk_result.Error![][*c]const u8 {
    const headless_exts = [_][*c]const u8{
        c.VK_KHR_SURFACE_EXTENSION_NAME,
        c.VK_EXT_HEADLESS_SURFACE_EXTENSION_NAME,
    };
    var count: u32 = 0;
    const glfw_exts: []const [*c]const u8 = switch (active_mode) {
        .offscreen => &.{},
        .headless_surface => &headless_exts,
        .window => c.glfwGetRequiredInstanceExtensions(&count)[0..count],
    };

    const all_exts: [][*c]const u8 = alloc.alloc(
        [*c]const u8,
        glfw_exts.len + extensions.len,
    ) catch return vk_result.Error.ErrorOutOfHostMemory;

    @memcpy(all_exts[0..glfw_exts.len], glfw_exts);
    @memcpy(all_exts[glfw_exts.len..], &extensions);

    return all_exts;
}

fn init_surface(
    vk_instance: c.VkInstance,
    window: ?*c.GLFWwindow,
) vk_result.Error!c.VkSurfaceKHR {
    var surface: c.VkSurfaceKHR = undefined;
    if (active_mode == .window) {
        try vk_result.require_success(
            c.glfwCreateWindowSurface(vk_instance, window, null, &surface),
        );
        return surface;
    }
    const create: c.PFN_vkCreateHeadlessSurfaceEXT = @ptrCast(
        c.vkGetInstanceProcAddr(vk_instance, "vkCreateHeadlessSurfaceEXT"),
    );
    const info: c.VkHeadlessSurfaceCreateInfoEXT = .{
        .sType = c.VK_STRUCTURE_TYPE_HEADLESS_SURFACE_CREATE_INFO_EXT,
    };
    try vk_result.require_success((create orelse return vk_result.Error.ErrorExtensionNotPresent)(
        vk_instance,
        &info,
        null,
        &surface,
    ));
    return surface;
}

// FIXME: dead fn: init_queue has no caller (Queue.zig gets the queues)
fn init_queue(dev: c.VkDevice, family_id: u32) vk_result.Error!c.VkQueue {
    var queue: c.VkQueue = null;
    c.vkGetDeviceQueue(dev, family_id, 0, &queue);
    if (queue == null) return vk_result.Error.ErrorInitializationFailed;
    return queue;
}

fn init_device(
    alloc: std.mem.Allocator,
    physdevice: c.VkPhysicalDevice,
    family_ids: QueueFamilyIds,
    mode: Mode,
) vk_result.Error!c.VkDevice {
    const feature_chain = FeatDeviceCreateInfo.init(
        alloc,
        family_ids,
        mode,
    ) catch return vk_result.Error.ErrorInitializationFailed;
    defer FeatDeviceCreateInfo.deinit(feature_chain, alloc);

    var device: c.VkDevice = undefined;

    const device_info = (feature_chain.*.dev_create_info);
    try vk_result.require_success(c.vkCreateDevice(physdevice, &device_info, null, &device));
    return device;
}

fn init_window(appname: [:0]const u8, size: [2]u32, quiet: bool) vk_result.Error!*c.GLFWwindow {
    if (c.glfwInit() == c.GLFW_FALSE) return vk_result.Error.ErrorInitializationFailed;
    _ = c.glfwWindowHint(c.GLFW_CLIENT_API, c.GLFW_NO_API);
    _ = c.glfwWindowHint(c.GLFW_RESIZABLE, c.GLFW_TRUE);
    if (quiet) {
        _ = c.glfwWindowHint(c.GLFW_FOCUSED, c.GLFW_FALSE);
        _ = c.glfwWindowHint(c.GLFW_FOCUS_ON_SHOW, c.GLFW_FALSE);
    }

    const w: c_int = @intCast(size[0]);
    const h: c_int = @intCast(size[1]);
    const window = c.glfwCreateWindow(w, h, appname.ptr, null, null) orelse
        return vk_result.Error.ErrorInitializationFailed;
    if (quiet) place_leftmost(window, w, h);
    return window;
}

fn place_leftmost(window: *c.GLFWwindow, w: c_int, h: c_int) void {
    var n: c_int = 0;
    const monitors = c.glfwGetMonitors(&n) orelse return;
    var best: ?[4]c_int = null;
    for (monitors[0..@intCast(n)]) |m| {
        var a: [4]c_int = undefined;
        c.glfwGetMonitorWorkarea(m, &a[0], &a[1], &a[2], &a[3]);
        if (best == null or a[0] < best.?[0]) best = a;
    }
    const a = best orelse return;
    c.glfwSetWindowPos(window, a[0] + @divTrunc(a[2] - w, 2), a[1] + @divTrunc(a[3] - h, 2));
}

fn init_vk_instance(
    alloc: std.mem.Allocator,
    appname: [:0]const u8,
) vk_result.Error!c.VkInstance {
    if (enable_validation_layers) {
        const supported: bool = debug.check_validation_layer_support(
            alloc,
        ) catch @panic("validation layers in debug not available.");

        if (!supported) @panic("validation layers in debug not available.");
    }

    const app_info: c.VkApplicationInfo = .{
        .sType = c.VK_STRUCTURE_TYPE_APPLICATION_INFO,
        .pApplicationName = appname.ptr,
        .apiVersion = c.VK_API_VERSION_1_3,
    };

    const required_extensions = instance_extensions(
        alloc,
    ) catch return vk_result.Error.ErrorOutOfHostMemory;
    defer alloc.free(required_extensions);

    var create_info: c.VkInstanceCreateInfo = .{
        .sType = c.VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO,
        .pApplicationInfo = &app_info,
        .enabledExtensionCount = @intCast(required_extensions.len),
        .ppEnabledExtensionNames = required_extensions.ptr,
    };

    var dbg_create_info: c.VkDebugUtilsMessengerCreateInfoEXT = undefined;

    if (enable_validation_layers) {
        create_info.enabledLayerCount = @intCast(debug.validation_layers.len);
        create_info.ppEnabledLayerNames = &debug.validation_layers;

        dbg_create_info = debug.get_debug_utils_messenger_create_info();
        create_info.pNext = &dbg_create_info;
    }

    if (builtin.os.tag == .macos) {
        create_info.flags |= c.VK_INSTANCE_CREATE_ENUMERATE_PORTABILITY_BIT_KHR;
    }

    var instance: c.VkInstance = undefined;
    try vk_result.require_success(c.vkCreateInstance(&create_info, null, &instance));

    return instance;
}

fn pick_device(
    alloc: std.mem.Allocator,
    physdevices: []c.VkPhysicalDevice,
    family_lists: []QueueFamilyIds,
    surface: c.VkSurfaceKHR,
    mode: Mode,
) vk_result.Error!struct {
    c.VkPhysicalDevice,
    swap_chain.SupportDetails,
    QueueFamilyIds,
} {
    // FIXME: two pickers: offscreen ranks the devices by type (discrete first), a window takes
    // the first adequate one, so a laptop listing its igpu first plays on it: one ranked pick,
    // the swap chain check only where a surface exists
    if (mode == .offscreen) {
        var best: ?usize = null;
        var best_rank: u32 = std.math.maxInt(u32);
        for (physdevices, 0..) |candidate, i| {
            const usable = try supports_dev_extensions(alloc, candidate, mode) and
                family_lists[i].complete();
            if (!usable) continue;
            var props: c.VkPhysicalDeviceProperties = undefined;
            c.vkGetPhysicalDeviceProperties(candidate, &props);
            const rank = device_rank(props.deviceType);
            if (rank < best_rank) {
                best = i;
                best_rank = rank;
            }
        }
        const i = best orelse return vk_result.Error.Unhandled;
        return .{ physdevices[i], .{ .capabilities = undefined }, family_lists[i] };
    }

    var swap_chain_support: ?swap_chain.SupportDetails = null;
    for (physdevices, 0..) |candidate, i| {
        const dev_ext_support: bool = try supports_dev_extensions(
            alloc,
            candidate,
            mode,
        );

        if (dev_ext_support) {
            if (swap_chain_support != null) {
                swap_chain_support.?.deinit(alloc);
            }
            swap_chain_support = try swap_chain.SupportDetails.init(
                alloc,
                candidate,
                surface,
            );

            if (family_lists[i].complete() and swap_chain_support.?.adequate()) {
                return .{ candidate, swap_chain_support.?, family_lists[i] };
            }
        }
    }
    return vk_result.Error.Unhandled;
}

fn device_rank(device_type: c.VkPhysicalDeviceType) u32 {
    return switch (device_type) {
        c.VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU => 0,
        c.VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU => 1,
        c.VK_PHYSICAL_DEVICE_TYPE_VIRTUAL_GPU => 2,
        c.VK_PHYSICAL_DEVICE_TYPE_CPU => 3,
        else => 4,
    };
}

// FIXME: both tests restate a two line fn and a five row switch (trivia, rules.txt tests): cut
// them; the gate's headless and offscreen golden runs cover choose() and the pick
test "the path: offscreen wins, then headless, else a window" {
    const t = std.testing;
    try t.expectEqual(Mode.window, Mode.choose(false, false));
    try t.expectEqual(Mode.headless_surface, Mode.choose(true, false));
    try t.expectEqual(Mode.offscreen, Mode.choose(false, true));
    try t.expectEqual(Mode.offscreen, Mode.choose(true, true));
}

test "offscreen prefers the real gpu to a cpu rasterizer" {
    const t = std.testing;
    try t.expect(device_rank(c.VK_PHYSICAL_DEVICE_TYPE_DISCRETE_GPU) <
        device_rank(c.VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU));
    try t.expect(device_rank(c.VK_PHYSICAL_DEVICE_TYPE_INTEGRATED_GPU) <
        device_rank(c.VK_PHYSICAL_DEVICE_TYPE_CPU));
    try t.expect(device_rank(c.VK_PHYSICAL_DEVICE_TYPE_CPU) <
        device_rank(c.VK_PHYSICAL_DEVICE_TYPE_OTHER));
}

// FIXME: a heap made struct plus an ArrayList only to keep the feature chain and one or two
// queue infos alive across one vkCreateDevice call: init_device builds them on its own stack
// (a [2] queue info array) and the type goes
const FeatDeviceCreateInfo = struct {
    features: c.VkPhysicalDeviceFeatures,
    vk12f: c.VkPhysicalDeviceVulkan12Features,
    vk13f: c.VkPhysicalDeviceVulkan13Features,

    qf_prio: f32,
    queue_create_infos: std.ArrayList(c.VkDeviceQueueCreateInfo),
    dev_create_info: c.VkDeviceCreateInfo,

    pub fn init(
        alloc: std.mem.Allocator,
        family_ids: QueueFamilyIds,
        mode: Mode,
    ) vk_result.Error!*@This() {
        const enabled_extensions = mode.device_exts();
        var unique_ids: std.ArrayList(u32) = try family_ids.alloc_unique_set(alloc);
        defer unique_ids.deinit(alloc);

        var queue_create_infos = std.ArrayList(c.VkDeviceQueueCreateInfo).empty;

        var self = alloc.create(@This()) catch
            return vk_result.Error.ErrorOutOfHostMemory;

        self.qf_prio = 1.0;

        for (unique_ids.items) |family_index| {
            queue_create_infos.append(alloc, c.VkDeviceQueueCreateInfo{
                .sType = c.VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO,
                .queueFamilyIndex = family_index,
                .queueCount = 1,
                .pQueuePriorities = &self.qf_prio,
            }) catch return vk_result.Error.ErrorOutOfHostMemory;
        }

        self.features = c.VkPhysicalDeviceFeatures{
            .samplerAnisotropy = c.VK_TRUE,
            .shaderInt16 = c.VK_TRUE,
        };
        self.vk12f = c.VkPhysicalDeviceVulkan12Features{
            .sType = c.VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_FEATURES,
            .descriptorIndexing = c.VK_TRUE,
            .shaderSampledImageArrayNonUniformIndexing = c.VK_TRUE,
            .descriptorBindingVariableDescriptorCount = c.VK_TRUE,
            .runtimeDescriptorArray = c.VK_TRUE,
            .bufferDeviceAddress = c.VK_TRUE,
            .shaderInt8 = c.VK_TRUE,
        };
        self.vk13f = c.VkPhysicalDeviceVulkan13Features{
            .sType = c.VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_3_FEATURES,
            .pNext = null,
            .synchronization2 = c.VK_TRUE,
            .dynamicRendering = c.VK_TRUE,
        };
        self.queue_create_infos = queue_create_infos;
        self.dev_create_info = c.VkDeviceCreateInfo{
            .sType = c.VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO,
            .pNext = null,
            .queueCreateInfoCount = @intCast(queue_create_infos.items.len),
            .pQueueCreateInfos = queue_create_infos.items.ptr,
            .enabledExtensionCount = @intCast(enabled_extensions.len),
            .ppEnabledExtensionNames = enabled_extensions.ptr,
            .pEnabledFeatures = &self.features,
        };

        self.*.vk13f.pNext = &self.vk12f;
        self.*.dev_create_info.pNext = &self.vk13f;

        return self;
    }

    pub fn deinit(self: *@This(), alloc: std.mem.Allocator) void {
        self.queue_create_infos.deinit(alloc);
        alloc.destroy(self);
    }
};

const debug = struct {
    const validation_layers = [_][*c]const u8{
        "VK_LAYER_KHRONOS_validation",
    };

    pub fn init_debug_messenger(instance: c.VkInstance) vk_result.Error!c.VkDebugUtilsMessengerEXT {
        var debug_messenger: c.VkDebugUtilsMessengerEXT = undefined;

        var dbg_create_info: c.VkDebugUtilsMessengerCreateInfoEXT =
            get_debug_utils_messenger_create_info();

        try vk_result.require_success(create_debug_utils_messenger_ext(
            instance,
            &dbg_create_info,
            null,
            &debug_messenger,
        ));

        return debug_messenger;
    }

    pub fn deinit_debug_utils_messenger_ext(
        instance: c.VkInstance,
        debug_messenger: c.VkDebugUtilsMessengerEXT,
        p_allocator: ?*c.VkAllocationCallbacks,
    ) void {
        const voidfptr: c.PFN_vkVoidFunction = c.vkGetInstanceProcAddr(
            instance,
            "vkDestroyDebugUtilsMessengerEXT",
        );
        const fptr: c.PFN_vkDestroyDebugUtilsMessengerEXT = @ptrCast(voidfptr);

        if (fptr) |f| f(
            instance,
            debug_messenger,
            p_allocator,
        );
    }

    pub fn check_validation_layer_support(
        alloc: std.mem.Allocator,
    ) vk_result.Error!bool {
        var layers: c_uint = undefined;
        _ = c.vkEnumerateInstanceLayerProperties(&layers, null);

        const available_layers: []c.VkLayerProperties = alloc.alloc(
            c.VkLayerProperties,
            layers,
        ) catch return vk_result.Error.ErrorOutOfHostMemory;
        defer alloc.free(available_layers);

        _ = c.vkEnumerateInstanceLayerProperties(&layers, available_layers.ptr);

        for (validation_layers) |layer_name| {
            var layer_found = false;

            for (available_layers) |layer_properties| {
                if (std.mem.eql(
                    u8,
                    std.mem.sliceTo(&layer_properties.layerName, 0),
                    std.mem.sliceTo(layer_name, 0),
                )) {
                    layer_found = true;
                    break;
                }
            }

            if (!layer_found) {
                return false;
            }
        }

        return true;
    }

    pub fn get_debug_utils_messenger_create_info() c.VkDebugUtilsMessengerCreateInfoEXT {
        return c.VkDebugUtilsMessengerCreateInfoEXT{
            .sType = c.VK_STRUCTURE_TYPE_DEBUG_UTILS_MESSENGER_CREATE_INFO_EXT,
            .messageSeverity = c.VK_DEBUG_UTILS_MESSAGE_SEVERITY_VERBOSE_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT,
            .messageType = c.VK_DEBUG_UTILS_MESSAGE_TYPE_GENERAL_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_TYPE_VALIDATION_BIT_EXT |
                c.VK_DEBUG_UTILS_MESSAGE_TYPE_PERFORMANCE_BIT_EXT,
            .pfnUserCallback = &debug_callback,
            .pUserData = null,
        };
    }

    fn create_debug_utils_messenger_ext(
        instance: c.VkInstance,
        p_create_info: *c.VkDebugUtilsMessengerCreateInfoEXT,
        p_allocator: ?*c.VkAllocationCallbacks,
        p_debug_messenger: *c.VkDebugUtilsMessengerEXT,
    ) c.VkResult {
        const voidfptr: c.PFN_vkVoidFunction = c.vkGetInstanceProcAddr(
            instance,
            "vkCreateDebugUtilsMessengerEXT",
        );
        const fptr: c.PFN_vkCreateDebugUtilsMessengerEXT = @ptrCast(voidfptr);

        return if (fptr) |f| f(
            instance,
            p_create_info,
            p_allocator,
            p_debug_messenger,
        ) else c.VK_ERROR_EXTENSION_NOT_PRESENT;
    }

    pub fn debug_callback(
        message_severity: c.VkDebugUtilsMessageSeverityFlagBitsEXT,
        message_type: c.VkDebugUtilsMessageTypeFlagsEXT,
        pCallbackData: [*c]const c.VkDebugUtilsMessengerCallbackDataEXT,
        pUserData: ?*anyopaque,
    ) callconv(.c) c.VkBool32 {
        _ = .{ message_severity, message_type, pUserData };
        const id: [*:0]const u8 = pCallbackData.*.pMessageIdName orelse "";
        std.log.debug("[VALIDATE] {s} {s}", .{ id, pCallbackData.*.pMessage });
        return c.VK_FALSE;
    }
};
