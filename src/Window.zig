//! Maps to an OS window, and save all the state needed between frames.
//!
//! Usually this is created at app startup and `deinit` called on app shutdown.
//!
//! `dvui.currentWindow` returns this when between `begin`/`end`.

pub const Window = @This();
const Self = Window;

// Would it make sense to have a separate scope for the window ?
pub const log = std.log.scoped(.dvui);

backend: dvui.Backend,
previous_window: ?*Window = null,

subwindows: dvui.Subwindows = .{},
defer_render_cmds: ?*std.ArrayList(dvui.RenderCommand) = null,
defer_render_cmds_after: ?*std.ArrayList(dvui.RenderCommand) = null,

last_focused_id_this_frame: Id = .zero,
last_focused_id_in_subwindow: Id = .zero,
last_registered_id_this_frame: Id = .zero,
/// The widget that had the focus in the focused subwindow when it last
/// registered, and its physical border rect then.  See `dvui.focusedWidgetRect`.
focused_widget_rect: ?struct { id: Id, rect: dvui.Rect.Physical } = null,
scroll_to_focused: bool = false,

/// natural rect telling the backend where our text input box is:
/// * when non-null, we want an on screen keyboard if needed (phones)
/// * when showing the IME input window, position it near this
text_input_rect: ?Rect.Natural = null,

snap_to_pixels: bool = true,
kerning: bool = true,
/// The alpha value for all rendering. All colors alpha values will be
/// multiplied by this value.
alpha: f32 = 1.0,

/// Uses `arena` allocator
events: std.ArrayList(Event) = .empty,
event_num: u16 = 0,
/// mouse_pt tracks the last position we got a mouse event for
/// 1) used to add position info to mouse wheel events
/// 2) used to highlight the widget under the mouse (`dvui.Event.Mouse.Action` .position event)
/// 3) used to change the cursor (`dvui.Event.Mouse.Action` .position event)
// Start off screen so nothing is highlighted on the first frame
mouse_pt: Point.Physical = .{ .x = -1, .y = -1 },
mouse_pt_prev: Point.Physical = .{ .x = -1, .y = -1 },
mouse_type: dvui.enums.MouseType = .unknown,
mouse_type_min: [2]f32 = .{ 99999, 99999 },
mouse_type_last_wheel_ns: i128 = 0,
/// Holds the current state of the modifiers from the most
/// recently added key event. Used for adding modifiers to
/// mouse events
modifiers: dvui.enums.Mod = .none,
inject_motion_event: bool = false,

dragging: dvui.Dragging = .{},

/// Press-and-hold duration before a context menu opens from touch or long click.
hold_menu_duration_ns: i128 = 500_000_000,

/// Longest time between two presses of a button that makes them one run of
/// clicks, as a double click.  A backend that knows the system's sets it.  See
/// `dvui.Event.Mouse.clicks`.
click_interval_ns: i128 = 500 * std.time.ns_per_ms,
/// Farthest, in natural pixels along each axis, a press may be from the one
/// before to be in its run of clicks.  A backend that knows the system's sets
/// it.  See `dvui.Event.Mouse.clicks`.
click_distance: f32 = 5,
/// The run of clicks the last press began or went on with.
click_run: ClickRun = .{},

frame_time_ns: i128 = 0,
loop_wait_target: ?i128 = null,
loop_wait_target_can_interrupt: bool = false,
loop_target_slop: i32 = 1000, // 1ms frame overhead seems a good place to start
loop_target_slop_frames: i32 = 0,
frame_times: [10]u32 = @splat(0),

/// Render stats accumulated during the in-progress frame. Reset in `begin`,
/// snapshotted at the end of rendering. Query the last completed frame with
/// `renderStats`.
render_stats: RenderStats = .{},
render_stats_last: RenderStats = .{},

/// `FrameTiming` snapshot of the last completed frame. Query with
/// `frameTiming`. The `ft_*` fields below are per-frame scratch used to
/// compute it; they are not meant to be read directly.
frame_timing_last: FrameTiming = .{},
/// `backend.nanoTime` at the top of `begin` (start of the whole frame).
ft_total_start: i128 = 0,
/// `backend.nanoTime` at the bottom of `begin` (start of the event-injection
/// phase, before the backend pumps OS events into the window).
ft_events_start: i128 = 0,
/// `backend.nanoTime` when the first widget of the frame registered (start of
/// the build phase). Defaults to `ft_events_start` so empty frames are sane.
ft_build_start: i128 = 0,
/// True between `begin` returning and the first widget registering, i.e. while
/// the window is still in the event phase. See `WidgetData.register`.
ft_awaiting_build: bool = false,

/// Debugging aid, only used in waitTime(), null means no max
max_fps: ?f32 = null,

secs_since_last_frame: f32 = 0,
extra_frames_needed: u8 = 0,
clipRect: dvui.Rect.Physical = .{},

/// Active theme for colors and fonts. Set with `dvui.themeSet` or `themeSet`.
theme: Theme,

/// Used by `dvui.dialog` for button order of Ok and Cancel.
button_order: dvui.enums.DialogButtonOrder = .cancel_ok,

/// Whether the focus last moved by the keyboard: a key or a text, or a move
/// made by the program while the last input was a key.  A press of any
/// pointer makes it false.
focus_by_keyboard: bool = false,
/// Whether the last input added was a key (down or repeat, not a modifier
/// alone) and not a press of a pointer.
input_by_keyboard: bool = false,

/// Uses `gpa` allocator
min_sizes: dvui.TrackingAutoHashMap(Id, Size, .put_only, void) = .empty,
/// Uses `gpa` allocator
tags: dvui.TrackingAutoHashMap([]const u8, dvui.TagData, .put_only, void) = .empty,
/// Uses `gpa` allocator
data_store: dvui.Data = .{},
/// Uses `gpa` allocator
animations: dvui.TrackingAutoHashMap(Id, Animation, .get_and_put, void) = .empty,
/// Uses `gpa` allocator
tab_index_prev: std.ArrayList(dvui.TabIndex) = .empty,
/// Uses `gpa` allocator
tab_index: std.ArrayList(dvui.TabIndex) = .empty,
/// Uses `gpa` allocator
fonts: dvui.Font.Cache = .{},
/// Uses `gpa` allocator
texture_cache: dvui.Texture.Cache = .{},
/// Uses `gpa` allocator
icon_mesh_cache: dvui.render_tvg.MeshCache = .{},
/// Uses `gpa` allocator
path_mesh_cache: dvui.Path.MeshCache = .{},
/// Uses `gpa` allocator
dialogs: dvui.Dialogs = .{},
/// Uses `gpa` allocator
///
/// A toast is a dialog that will be displayed is a special
/// positioned floating window at the end of the frame
toasts: dvui.Dialogs = .{},
/// Uses `gpa` allocator
keybinds: std.StringHashMapUnmanaged(dvui.enums.Keybind) = .empty,

/// Uses `gpa` allocator
child_os_wins: dvui.OsWindowWidget.ChildTrackMap = .empty,
/// set to false by `dvui.OsWindow` to spot child windows.
///  Noticably allow `dvui.debug` to know when we reach the "last" `dvui.end()`
is_primary: bool = true,

cursor_requested: ?dvui.enums.Cursor = null,

wd: WidgetData,
current_parent: Widget,
rect_pixels: dvui.Rect.Physical = .{},
natural_scale: f32 = 1.0,
/// used for whole-app scaling, combined with backend/system/monitor content
/// scale and all folded into natural_scale
content_scale: f32 = 1.0,
layout: dvui.BasicLayout = .{},

/// Mouse capture per pointer, uses `Button.finger`
captures: [dvui.enums.Button.FINGERS]?dvui.CaptureMouse = @splat(null),
captured_last_frame: [dvui.enums.Button.FINGERS]bool = @splat(false),
/// Button of the most recent pointer event.  `.position` events and captures
/// not tied to an event use its slot.
pointer_last: dvui.enums.Button = .none,

gpa: std.mem.Allocator,
_arena: std.heap.ArenaAllocator,
_lifo_arena: std.heap.ArenaAllocator,
/// Used to allocate widgets with a fixed location
_widget_stack: WidgetStack,
render_target: dvui.RenderTarget = .{ .texture = null, .offset = .{} },
end_rendering_done: bool = false,

/// See `InitOptions.open_flag`
open_flag: ?*bool = null,

accesskit: dvui.AccessKit,

/// Per-frame rendering cost counters. Accumulated above the backend, so the
/// numbers are backend-agnostic. See `Window.renderStats`.
pub const RenderStats = struct {
    /// Calls to `Backend.drawClippedTriangles` (one per `render.renderTriangles`).
    draw_calls: u32 = 0,
    /// Triangles submitted (sum of index counts / 3).
    triangles: u32 = 0,
    /// Vertices submitted.
    vertices: u32 = 0,
    /// Draw calls that bound a texture.
    texture_binds: u32 = 0,
    /// Textures created this frame via `Texture.create`.
    textures_created: u32 = 0,
};

/// CPU phase timing for one dvui frame, in nanoseconds. Measured with the
/// backend's `nanoTime`, the same clock used by `waitTime`. The phases are the
/// major work and do not necessarily sum to `total_ns` (the small `begin`/`end`
/// bookkeeping in between is not attributed to a phase). See `Window.frameTiming`.
pub const FrameTiming = struct {
    /// Event-injection phase: `begin` returning until the first widget registers
    /// (the backend pumping OS events into the window via `addEvent*`).
    events_ns: u64 = 0,
    /// Build phase: user widget code, from the first widget registering until
    /// rendering starts in `endRendering`.
    build_ns: u64 = 0,
    /// Render phase: submitting the deferred render commands in `endRendering`.
    render_ns: u64 = 0,
    /// Whole frame's CPU work, from the top of `begin` to the end of `end`, but
    /// stopping before the backend presents so a blocking/vsync present is
    /// excluded. Includes the small bookkeeping the phases above leave out.
    total_ns: u64 = 0,
};

pub const InitOptions = struct {
    id_extra: usize = 0,
    arena: ?std.heap.ArenaAllocator = null,
    theme: ?Theme = null,
    /// `null` means ask the backend for the preferred theme
    ///
    /// Does nothing if the `theme` option is populated
    color_scheme: ?dvui.enums.ColorScheme = null,

    /// What flavor (Mac vs Windows) of keybinds to use.
    /// `null` means use mac if the target isDarwin(), otherwise windows
    /// `none` adds no keybinds
    /// `windows` adds typical Windows keybinds using control
    /// `mac` adds typical Mac keybinds using command
    keybinds: ?enum {
        none,
        windows,
        mac,
    } = null,

    /// Whether to add browser-style command/control-plus/minus scaling.  Not
    /// used if `keybinds` is `none`.
    keybinds_zoom: bool = false,

    /// If dvui process a "quit window" event for this window, it will set this flag to false.
    ///
    /// Leave to `null` if you are dealing with such events yourself.
    open_flag: ?*bool = null,

    button_order: ?dvui.enums.DialogButtonOrder = null,
};

pub fn init(
    src: std.builtin.SourceLocation,
    gpa: std.mem.Allocator,
    backend_ctx: dvui.Backend,
    init_opts: InitOptions,
) !Self {
    const hashval = if (dvui.current_window) |cw|
        cw.data().id.extendId(src, init_opts.id_extra)
    else
        dvui.Id.extendId(null, src, init_opts.id_extra);

    var self = Self{
        .gpa = gpa,
        ._arena = if (init_opts.arena) |a| a else .init(gpa),
        ._lifo_arena = .init(gpa),
        ._widget_stack = .init(gpa),
        .wd = WidgetData{
            .src = src,
            .id = hashval,
            .init_options = .{ .subwindow = true },
            .options = .{ .name = "Window", .role = .window },
            // Unused
            .min_size = .{},
            // Set in `begin`
            .rect = undefined,
            // Set in `begin`
            .parent = undefined,
        },
        // Set in `begin`
        .current_parent = undefined,
        .theme = undefined, // set below
        .open_flag = init_opts.open_flag,
        .backend = backend_ctx,
        .accesskit = .{},
    };

    if (init_opts.theme) |t| {
        self.themeSet(t);
    } else switch (init_opts.color_scheme orelse backend_ctx.preferredColorScheme() orelse .light) {
        .light => self.themeSet(Theme.builtin.adwaita_light),
        .dark => self.themeSet(Theme.builtin.adwaita_dark),
    }

    try self.initEvents();

    self.button_order = init_opts.button_order orelse switch (builtin.os.tag) {
        .windows => .ok_cancel,
        else => .cancel_ok,
    };

    const kb = init_opts.keybinds orelse blk: {
        if (builtin.os.tag.isDarwin()) {
            break :blk .mac;
        } else {
            break :blk .windows;
        }
    };

    if (kb == .windows or kb == .mac) {
        try self.keybinds.putNoClobber(self.gpa, "activate", .{ .key = .enter, .also = "activate_1" });
        try self.keybinds.putNoClobber(self.gpa, "activate_1", .{ .key = .space });

        try self.keybinds.putNoClobber(self.gpa, "next_widget", .{ .key = .tab, .shift = false });
        try self.keybinds.putNoClobber(self.gpa, "prev_widget", .{ .key = .tab, .shift = true });

        // opens the context menu of the focused widget, see `dvui.context`
        try self.keybinds.putNoClobber(self.gpa, "context_menu", .{ .key = .menu, .also = "context_menu_1" });
        try self.keybinds.putNoClobber(self.gpa, "context_menu_1", .{
            .key = .f10,
            .shift = true,
            .control = false,
            .alt = false,
            .command = false,
        });
    }

    switch (kb) {
        .none => {},
        .windows => {
            // zig fmt: off
                try self.keybinds.putNoClobber(self.gpa, "cut",        .{ .key = .x, .control = true });
                try self.keybinds.putNoClobber(self.gpa, "copy",       .{ .key = .c, .control = true, .also = "copy_1" });
                try self.keybinds.putNoClobber(self.gpa, "copy_1",       .{ .key = .insert, .control = true, .shift = false, .alt = false, .command = false });
                try self.keybinds.putNoClobber(self.gpa, "paste",      .{ .key = .v, .control = true, .also = "paste_1" });
                try self.keybinds.putNoClobber(self.gpa, "paste_1",       .{ .key = .insert, .control = false, .shift = true, .alt = false, .command = false });
                try self.keybinds.putNoClobber(self.gpa, "select_all", .{ .key = .a, .control = true });

                // use with mod.matchBind
                try self.keybinds.putNoClobber(self.gpa, "ctrl/cmd",   .{ .control = true });

                try self.keybinds.putNoClobber(self.gpa, "text_start",        .{ .key = .home, .shift = false, .control = true });
                try self.keybinds.putNoClobber(self.gpa, "text_end",          .{ .key = .end,  .shift = false, .control = true });
                try self.keybinds.putNoClobber(self.gpa, "text_start_select", .{ .key = .home, .shift = true,  .control = true });
                try self.keybinds.putNoClobber(self.gpa, "text_end_select",   .{ .key = .end,  .shift = true,  .control = true });

                try self.keybinds.putNoClobber(self.gpa, "line_start",        .{ .key = .home, .shift = false, .control = false });
                try self.keybinds.putNoClobber(self.gpa, "line_end",          .{ .key = .end,  .shift = false, .control = false });
                try self.keybinds.putNoClobber(self.gpa, "line_start_select", .{ .key = .home, .shift = true,  .control = false });
                try self.keybinds.putNoClobber(self.gpa, "line_end_select",   .{ .key = .end,  .shift = true,  .control = false });

                try self.keybinds.putNoClobber(self.gpa, "word_left",         .{ .key = .left,  .shift = false, .control = true });
                try self.keybinds.putNoClobber(self.gpa, "word_right",        .{ .key = .right, .shift = false, .control = true });
                try self.keybinds.putNoClobber(self.gpa, "word_left_select",  .{ .key = .left,  .shift = true,  .control = true });
                try self.keybinds.putNoClobber(self.gpa, "word_right_select", .{ .key = .right, .shift = true,  .control = true });

                try self.keybinds.putNoClobber(self.gpa, "char_left",         .{ .key = .left,  .shift = false, .control = false });
                try self.keybinds.putNoClobber(self.gpa, "char_right",        .{ .key = .right, .shift = false, .control = false });
                try self.keybinds.putNoClobber(self.gpa, "char_left_select",  .{ .key = .left,  .shift = true,  .control = false });
                try self.keybinds.putNoClobber(self.gpa, "char_right_select", .{ .key = .right, .shift = true,  .control = false });

                try self.keybinds.putNoClobber(self.gpa, "char_up",          .{ .key = .up,   .shift = false });
                try self.keybinds.putNoClobber(self.gpa, "char_down",        .{ .key = .down, .shift = false });
                try self.keybinds.putNoClobber(self.gpa, "char_up_select",   .{ .key = .up,   .shift = true });
                try self.keybinds.putNoClobber(self.gpa, "char_down_select", .{ .key = .down, .shift = true });

                try self.keybinds.putNoClobber(self.gpa, "delete_prev_word",     .{ .key = .backspace, .control = true, .shift = false });
                try self.keybinds.putNoClobber(self.gpa, "delete_next_word",     .{ .key = .delete,    .control = true, .shift = false });
                try self.keybinds.putNoClobber(self.gpa, "delete_to_line_start", .{ .key = .backspace, .control = true, .shift = true });
                try self.keybinds.putNoClobber(self.gpa, "delete_to_line_end",   .{ .key = .delete,    .control = true, .shift = true });
                if (init_opts.keybinds_zoom) {
                    try self.keybinds.putNoClobber(self.gpa, "zoom_in",   .{ .key = .equal, .control = true, .alt = false });
                    try self.keybinds.putNoClobber(self.gpa, "zoom_out",  .{ .key = .minus, .control = true, .alt = false });
                }
                // zig fmt: on
        },
        .mac => {
            // zig fmt: off
                try self.keybinds.putNoClobber(self.gpa, "cut",        .{ .key = .x, .command = true });
                try self.keybinds.putNoClobber(self.gpa, "copy",       .{ .key = .c, .command = true });
                try self.keybinds.putNoClobber(self.gpa, "paste",      .{ .key = .v, .command = true });
                try self.keybinds.putNoClobber(self.gpa, "select_all", .{ .key = .a, .command = true });

                // use with mod.matchBind
                try self.keybinds.putNoClobber(self.gpa, "ctrl/cmd",   .{ .command = true });

                try self.keybinds.putNoClobber(self.gpa, "text_start",        .{ .key = .up,   .shift = false, .command = true });
                try self.keybinds.putNoClobber(self.gpa, "text_end",          .{ .key = .down, .shift = false, .command = true });
                try self.keybinds.putNoClobber(self.gpa, "text_start_select", .{ .key = .up,   .shift = true,  .command = true });
                try self.keybinds.putNoClobber(self.gpa, "text_end_select",   .{ .key = .down, .shift = true,  .command = true });

                try self.keybinds.putNoClobber(self.gpa, "line_start",        .{ .key = .left,  .shift = false, .command = true });
                try self.keybinds.putNoClobber(self.gpa, "line_end",          .{ .key = .right, .shift = false, .command = true });
                try self.keybinds.putNoClobber(self.gpa, "line_start_select", .{ .key = .left,  .shift = true,  .command = true });
                try self.keybinds.putNoClobber(self.gpa, "line_end_select",   .{ .key = .right, .shift = true,  .command = true });

                try self.keybinds.putNoClobber(self.gpa, "word_left",         .{ .key = .left,  .shift = false, .alt = true });
                try self.keybinds.putNoClobber(self.gpa, "word_right",        .{ .key = .right, .shift = false, .alt = true });
                try self.keybinds.putNoClobber(self.gpa, "word_left_select",  .{ .key = .left,  .shift = true,  .alt = true });
                try self.keybinds.putNoClobber(self.gpa, "word_right_select", .{ .key = .right, .shift = true,  .alt = true });

                try self.keybinds.putNoClobber(self.gpa, "char_left",         .{ .key = .left,  .shift = false, .alt = false });
                try self.keybinds.putNoClobber(self.gpa, "char_right",        .{ .key = .right, .shift = false, .alt = false });
                try self.keybinds.putNoClobber(self.gpa, "char_left_select",  .{ .key = .left,  .shift = true,  .alt = false });
                try self.keybinds.putNoClobber(self.gpa, "char_right_select", .{ .key = .right, .shift = true,  .alt = false });

                try self.keybinds.putNoClobber(self.gpa, "char_up",          .{ .key = .up,   .shift = false, .command = false });
                try self.keybinds.putNoClobber(self.gpa, "char_down",        .{ .key = .down, .shift = false, .command = false });
                try self.keybinds.putNoClobber(self.gpa, "char_up_select",   .{ .key = .up,   .shift = true,  .command = false });
                try self.keybinds.putNoClobber(self.gpa, "char_down_select", .{ .key = .down, .shift = true,  .command = false });

                try self.keybinds.putNoClobber(self.gpa, "delete_prev_word",     .{ .key = .backspace, .alt = true });
                try self.keybinds.putNoClobber(self.gpa, "delete_next_word",     .{ .key = .delete,    .alt = true });
                try self.keybinds.putNoClobber(self.gpa, "delete_to_line_start", .{ .key = .backspace, .command = true, .alt = false });
                try self.keybinds.putNoClobber(self.gpa, "delete_to_line_end",   .{ .key = .delete,    .command = true, .alt = false });
                if (init_opts.keybinds_zoom) {
                    try self.keybinds.putNoClobber(self.gpa, "zoom_in",   .{ .key = .equal, .command = true, .alt = false });
                    try self.keybinds.putNoClobber(self.gpa, "zoom_out",  .{ .key = .minus, .command = true, .alt = false });
                }
                // zig fmt: on
        },
    }

    const winSize = self.backend.windowSize();
    const pxSize = self.backend.pixelSize();
    const sysContentScale = self.backend.contentScale();

    // Even on hidpi screens I see slight flattening of the sides of glyphs
    // when snap_to_pixels is false, so we are going to default on for now.
    //const total_scale = self.content_scale * pxSize.w / winSize.w;
    //if (total_scale >= 2.0) {
    //    self.snap_to_pixels = false;
    //}

    log.info("window logical {f} pixels {f} pixel scale {d} initial content scale {d} snap_to_pixels {any} accesskit {any}\n", .{ winSize, pxSize, pxSize.w / winSize.w, sysContentScale, self.snap_to_pixels, dvui.accesskit_enabled });

    errdefer self.deinit();

    self.subwindows.focused_id = self.data().id;
    self.frame_time_ns = 1;

    if (dvui.useFreeType) {
        dvui.Font.FreeType.intToError(c.FT_Init_FreeType(&dvui.ft2lib)) catch |err| {
            dvui.log.err("freetype error {any} trying to init freetype library\n", .{err});
            return error.freetypeError;
        };
    }

    return self;
}

pub fn realTime(self: *const Self) i128 {
    return self.backend.realTime();
}

pub const Native = switch (builtin.os.tag) {
    .windows => struct { hwnd: ?*anyopaque },
    .macos => struct { cocoa_window: ?*anyopaque },
    else => void,
};

pub fn native(self: *Self) Native {
    return self.backend.native(self);
}

/// Change the title of the OS window, if supported by the backend.
pub fn title(self: *Self, new_title: []const u8) void {
    self.backend.title(self, new_title);
}

pub fn stateSet(self: *Self, state: dvui.enums.WindowState) void {
    self.backend.windowStateSet(self, state);
}

pub fn addFont(self: *Self, name: []const u8, ttf_bytes: []const u8, ttf_bytes_allocator: ?std.mem.Allocator) (std.mem.Allocator.Error || dvui.Font.Error)!void {
    try self.fonts.database.ensureUnusedCapacity(self.gpa, 1);
    // TODO: try to get this info from the ttf file, and also add override options
    const font: dvui.Font = .find(.{ .family = name });
    // Test if we can successfully open this font
    // TODO: Find some more elegant way of validating ttf files
    const source: dvui.Font.Source = .{
        .family = dvui.Font.array(name),
        .bytes = ttf_bytes,
        .allocator = ttf_bytes_allocator,
    };
    var entry = try dvui.Font.Cache.Entry.init(self.gpa, source, font, false);
    // Try and cache the entry since the work is already done
    self.fonts.cache.put(self.gpa, font.hash(), entry) catch entry.deinit(self.gpa, self.backend);
    self.fonts.database.appendAssumeCapacity(source);
}

pub fn addEmbeddedFontsFromTheme(self: *Self, theme: *const Theme) void {
    // load any embedded fonts we haven't yet
    loop: for (theme.embedded_fonts) |fs| {
        for (self.fonts.database.items) |dbs| {
            if (dbs.bytes.ptr == fs.bytes.ptr) continue :loop;
        }

        const name = fs.name(self.arena());
        defer self.arena().free(name);

        dvui.log.debug("adding embedded font {s}", .{name});
        self.fonts.database.append(self.gpa, fs) catch |err| {
            dvui.logError(@src(), err, "trying to add embedded font {s}", .{name});
        };
    }
}

pub fn themeSet(self: *Self, theme: Theme) void {
    self.theme = theme;
    self.addEmbeddedFontsFromTheme(&theme);
}

pub fn deinit(self: *Self) void {
    // Make ourselves the current window to support data deinit functions.
    const prev_window = dvui.current_window;
    dvui.current_window = self;
    defer dvui.current_window = prev_window;

    if (dvui.accesskit_enabled) self.accesskit.deinit();

    self.data_store.deinit(self.gpa);

    self.texture_cache.deinit(self.gpa, self.backend);
    self.icon_mesh_cache.deinit(self.gpa);
    self.path_mesh_cache.deinit(self.gpa);
    self.fonts.deinit(self.gpa, self.backend);

    if (self.is_primary)
        dvui.debug.deinit(self.gpa);

    self.subwindows.deinit(self.gpa);
    self.min_sizes.deinit(self.gpa);

    {
        var it = self.tags.map.keyIterator();
        while (it.next()) |name| {
            //std.debug.print("tag free {s}\n", .{name.*});
            self.gpa.free(name.*);
        }
        self.tags.deinit(self.gpa);
    }

    self.animations.deinit(self.gpa);
    self.tab_index_prev.deinit(self.gpa);
    self.tab_index.deinit(self.gpa);

    self.dialogs.deinit(self.gpa);
    self.toasts.deinit(self.gpa);

    var child_win_it = self.child_os_wins.iterator();
    while (child_win_it.next()) |remaining_win| {
        remaining_win.value_ptr.deinit(self.gpa);
    }
    self.child_os_wins.deinit(self.gpa);

    self.keybinds.deinit(self.gpa);
    self._arena.deinit();
    self._lifo_arena.deinit();
    self._widget_stack.deinit();
    dvui.struct_ui.deinit(self.gpa);
    self.* = undefined;
}

/// This allocator requires that the allocations are freed in a
/// LIFO (Last In First Out) order. The purpose is to reuse as
/// much memory as possible throughout a frame.
///
/// Can be very useful for quickly printing some text with
/// `std.fmt.allocPrint` or for temporary arrays.
///
/// ```zig
/// const msg = std.fmt.allocPrint(dvui.currentWindow().lifo(), "{d}", number);
/// defer dvui.currentWindow().lifo().free(msg);
/// // ... Render text in some widget here
/// ```
///
/// For allocations that should live for the entire frame, see
/// `Window.arena`
pub fn lifo(self: *Self) std.mem.Allocator {
    return self._lifo_arena.allocator();
}

/// A general allocator for using during a frame. All allocations
/// will be freed at the end of the frame.
///
/// If any dvui functions are called before freeing memory, it is
/// not guaranteed that the allocation can be freed.
///
/// For temporary allocations, see `Window.lifo`
pub fn arena(self: *Self) std.mem.Allocator {
    return self._arena.allocator();
}

/// called from gui thread
pub fn refreshWindow(self: *Self, src: std.builtin.SourceLocation, id: ?Id) void {
    if (dvui.debug.logRefresh(null)) {
        log.debug("{s}:{d} refresh {?x}", .{ src.file, src.line, id });
    }
    self.extra_frames_needed = 1;
}

/// called from any thread
pub fn refreshBackend(self: *Self, src: std.builtin.SourceLocation, id: ?Id) void {
    if (dvui.debug.logRefresh(null)) {
        log.debug("{s}:{d} refreshBackend {?x}", .{ src.file, src.line, id });
    }
    self.backend.refresh();
}

pub fn focusWidget(self: *Self, id: ?Id, subwindow_id: ?Id, event_num: ?u16) void {
    self.scroll_to_focused = false;
    const swid = subwindow_id orelse self.subwindows.current_id;
    if (self.subwindows.get(swid)) |sw| {
        if (sw.focused_widget_id == id) return;
        sw.focused_widget_id = id;
        self.focus_by_keyboard = self.byKeyboard(event_num);
        if (event_num) |en| {
            self.focusEvents(en, sw.focused_widget_id);
        }
        self.refreshWindow(@src(), null);

        var kb_nav = false;

        if (id) |wid| {
            self.scroll_to_focused = true;

            for (self.tab_index_prev.items) |ti| {
                if (ti.windowId == sw.id and ti.widgetId == wid) {
                    kb_nav = true;
                }
            }

            if (self.last_registered_id_this_frame == wid) {
                self.last_focused_id_this_frame = wid;
                self.last_focused_id_in_subwindow = wid;
            } else {
                // walk parent chain
                var iter = self.current_parent.data().iterator();
                while (iter.next()) |wd| {
                    if (wd.id == wid) {
                        self.last_focused_id_this_frame = wid;
                        self.last_focused_id_in_subwindow = wid;
                        break;
                    }
                }
            }
        }

        if (!kb_nav) {
            var closest: f32 = 0;
            var found_left: bool = false;
            for (self.tab_index_prev.items) |ti| {
                if (ti.windowId == sw.id) {
                    if (ti.rect) |r| {
                        const diff = self.mouse_pt.diff(r.topLeft());
                        const d = diff.x * diff.x + diff.y * diff.y;
                        if (diff.x >= 0 and ((diff.y >= 0 and diff.y <= diff.x) or (diff.y < 0 and @abs(diff.y) <= diff.x * 0.1))) {
                            if (sw.kb_restart_widget_id == null or !found_left or d < closest) {
                                sw.kb_restart_widget_id = ti.widgetId;
                                closest = d;
                            }
                            found_left = true;
                        } else if (!found_left) {
                            if (sw.kb_restart_widget_id == null or d < closest) {
                                sw.kb_restart_widget_id = ti.widgetId;
                                closest = d;
                            }
                        }
                    }
                }
            }
        }
    }
}

pub fn focusSubwindow(self: *Self, subwindow_id: ?Id, event_num: ?u16) void {
    const winId = subwindow_id orelse self.subwindows.current_id;
    if (self.subwindows.focused_id == winId) return;

    self.subwindows.focused_id = winId;
    self.focus_by_keyboard = self.byKeyboard(event_num);
    self.refreshWindow(@src(), null);
    if (event_num) |en| {
        if (self.subwindows.focused()) |sw| {
            self.focusEvents(en, sw.focused_widget_id);
        }
    }
}

/// True if the focus move caused by event `event_num` came from the keyboard,
/// meaning the event is a key or text event.  If `event_num` is null or is not
/// among this frame's events, returns whether the last input was a key.
fn byKeyboard(self: *const Self, event_num: ?u16) bool {
    if (event_num) |en| {
        for (self.events.items) |e| {
            if (e.num == en) return switch (e.evt) {
                .key, .text => true,
                .mouse, .window, .app => false,
            };
        }
    }
    return self.input_by_keyboard;
}

// Only for keyboard events
pub fn focusEvents(self: *Self, event_num: u16, widgetId: ?Id) void {
    for (self.events.items) |*e| {
        if (e.num > event_num) {
            switch (e.evt) {
                .key, .text => {
                    e.target_widgetId = widgetId;
                },
                .mouse => {},
                .window, .app => {},
            }
        }
    }
}

pub fn captureId(self: *const Self, b: dvui.enums.Button) ?Id {
    return if (self.captures[b.finger()]) |cap| cap.id else null;
}

// Only for mouse/touch events of the given button
pub fn captureEvents(self: *Self, event_num: u16, widgetId: ?Id, button: dvui.enums.Button) void {
    for (self.events.items) |*e| {
        if (e.num > event_num) {
            switch (e.evt) {
                .key, .text => {},
                .mouse => |me| {
                    const b = if (me.action == .position) self.pointer_last else me.button;
                    if (me.action != .wheel_x and me.action != .wheel_y and b.finger() == button.finger()) {
                        e.target_widgetId = widgetId;
                    }
                },
                .window, .app => {},
            }
        }
    }
}

/// Add a keyboard event (key up/down/repeat) to the dvui event list.
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventKey(self: *Self, event: Event.Key) std.mem.Allocator.Error!bool {
    if (dvui.debug.target == .mouse_until_esc and event.action == .down and event.code == .escape) {
        // an escape will stop the debug stuff from following the mouse,
        // but need to stop it at the end of the frame when we've gotten
        // the info
        dvui.debug.target = .mouse_quitting;
        return true;
    }

    self.positionMouseEventRemove();

    self.modifiers = event.mod;
    if (event.action != .up and !event.code.isModifier()) self.input_by_keyboard = true;

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .evt = .{ .key = event },
        .target_widgetId = if (self.subwindows.focused()) |sw| sw.focused_widget_id else null,
    });

    const ret = (self.data().id != self.subwindows.focused_id);
    try self.positionMouseEventAdd();
    return ret;
}

pub const AddEventTextOptions = struct {
    text: []const u8,
    selected: bool = false,
    target_id: ?dvui.Id = null,
};

/// Add an event that represents text being typed.  This is distinct from
/// key up/down because the text could come from an IME (Input Method
/// Editor).
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventText(self: *Self, opts: AddEventTextOptions) std.mem.Allocator.Error!bool {
    self.positionMouseEventRemove();

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .evt = .{
            .text = .{ .action = .{ .value = .{
                .txt = try self.arena().dupe(u8, opts.text),
                .selected = opts.selected,
            } } },
        },
        .target_widgetId = opts.target_id orelse if (self.subwindows.focused()) |sw| sw.focused_widget_id else null,
    });

    const ret = (self.data().id != self.subwindows.focused_id);
    try self.positionMouseEventAdd();
    return ret;
}

pub const AddEventTextSelectOptions = struct {
    start: usize,
    end: usize,
    target_id: ?dvui.Id = null,
};

/// Add an event that represents text being selected.
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventTextSelect(self: *Self, opts: AddEventTextSelectOptions) std.mem.Allocator.Error!bool {
    self.positionMouseEventRemove();

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .evt = .{
            .text = .{ .action = .{ .selection = .{
                .start = opts.start,
                .end = opts.end,
            } } },
        },
        .target_widgetId = opts.target_id orelse if (self.subwindows.focused()) |sw| sw.focused_widget_id else null,
    });

    const ret = (self.data().id != self.subwindows.focused_id);
    try self.positionMouseEventAdd();
    return ret;
}

pub const AddEventFocusOptions = struct {
    pt: Point.Physical,
    button: dvui.enums.Button = .none,
    target_id: ?dvui.Id = null,
};

/// Focus the widget under pt, without moving mouse_pt.
pub fn addEventFocus(self: *Self, opts: AddEventFocusOptions) std.mem.Allocator.Error!bool {
    self.positionMouseEventRemove();

    const target_id = opts.target_id orelse self.captureId(opts.button);
    const winId = self.subwindows.windowFor(opts.pt);

    // normally the focus event is what focuses windows, but since the
    // base window is instantiated before events are added, it has to
    // do any event processing as the events come in, right now
    if (winId == self.data().id) {
        // focus the window here so any more key events get routed
        // properly
        self.focusSubwindow(self.data().id, null);
    }

    // add focus event
    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .target_widgetId = target_id,
        .evt = .{
            .mouse = .{
                .action = .focus,
                .button = opts.button,
                .mod = self.modifiers,
                .p = opts.pt,
                .floating_win = winId,
            },
        },
    });

    try self.positionMouseEventAdd();
    return (self.data().id != winId);
}

pub const AddEventMouseMotionOptions = struct {
    pt: Point.Physical,
    target_id: ?dvui.Id = null,
};

/// Add a mouse motion event that the mouse is now at physical pixel pt.  This
/// is only for a mouse - for touch motion use addEventTouchMotion().
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventMouseMotion(self: *Self, opts: AddEventMouseMotionOptions) std.mem.Allocator.Error!bool {
    self.positionMouseEventRemove();

    //log.debug("mouse motion {d} {d} -> {d} {d}", .{ x, y, newpt.x, newpt.y });
    const dp = opts.pt.diff(self.mouse_pt);
    self.mouse_pt = opts.pt;
    const winId = self.subwindows.windowFor(self.mouse_pt);

    // maybe could do focus follows mouse here
    // - generate a .focus event here instead of just doing focusWindow(winId, null);
    // - how to make it optional?

    const button: dvui.enums.Button = if (dvui.debug.touch_simulate_events and dvui.debug.touch_simulate_down) .touch0 else .none;
    self.pointer_last = button;
    const target_id = opts.target_id orelse self.captureId(button);

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .target_widgetId = target_id,
        .evt = .{
            .mouse = .{
                .action = .{ .motion = dp },
                .button = button,
                .mod = self.modifiers,
                .p = self.mouse_pt,
                .floating_win = winId,
            },
        },
    });

    const ret = (self.data().id != winId);
    try self.positionMouseEventAdd();
    return ret;
}

/// Add a mouse button event (like left button down/up).
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventMouseButton(self: *Self, b: dvui.enums.Button, action: Event.Mouse.Action) std.mem.Allocator.Error!bool {
    return addEventPointer(self, .{ .button = b, .action = action });
}

pub const AddEventPointerOptions = struct {
    button: dvui.enums.Button,
    action: Event.Mouse.Action,
    xynorm: ?Point = null,
    target_id: ?dvui.Id = null,
    /// For a press or a release, the system's count of the click, as SDL's
    /// `clicks`.  `null` has dvui count it.  See `dvui.Event.Mouse.clicks`.
    clicks: ?u8 = null,
};

/// The presses of one button in one place, each within
/// `click_interval_ns` of the one before.
pub const ClickRun = struct {
    button: dvui.enums.Button = .none,
    /// 0 before the first press.
    count: u8 = 0,
    time_ns: i128 = 0,
    pt: Point.Physical = .{},
};

/// The count of a press or a release of `button` at `pt`, `clicks` where the
/// system gave it.  A press begins a run or goes on with it.
fn clickCount(
    self: *Self,
    action: Event.Mouse.Action,
    button: dvui.enums.Button,
    pt: Point.Physical,
    clicks: ?u8,
) u8 {
    const run = self.click_run;
    switch (action) {
        .press => {
            const now = self.backend.nanoTime();
            const d = pt.diff(run.pt).scale(1 / self.natural_scale, Point.Natural);
            const goes_on = run.count > 0 and run.button == button and
                now - run.time_ns <= self.click_interval_ns and
                @abs(d.x) <= self.click_distance and @abs(d.y) <= self.click_distance;
            const count = clicks orelse if (goes_on) run.count +| 1 else 1;
            self.click_run = .{ .button = button, .count = count, .time_ns = now, .pt = pt };
            return count;
        },
        .release => {
            if (clicks) |given| return given;
            return if (run.button == button and run.count > 0) run.count else 1;
        },
        else => return 0,
    }
}

/// Add a touch up/down event.  This is similar to addEventMouseButton but
/// also includes a normalized (0-1) touch point.
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventPointer(self: *Self, opts: AddEventPointerOptions) std.mem.Allocator.Error!bool {

    // do this before debug check so a debug touch will set mouse_pt
    if (opts.xynorm) |xyn| {
        self.mouse_pt = (Point{ .x = xyn.x * self.data().rect.w, .y = xyn.y * self.data().rect.h }).scale(self.natural_scale, Point.Physical);
    }

    if (dvui.debug.target == .mouse_until_click and opts.action == .press and opts.button.pointer()) {
        // a left click or touch will stop the debug stuff from following
        // the mouse, but need to stop it at the end of the frame when
        // we've gotten the info
        dvui.debug.target = .mouse_quitting;
        return true;
    }

    var bb = opts.button;
    if (dvui.debug.touch_simulate_events and bb == .left) {
        bb = .touch0;
        if (opts.action == .press) {
            dvui.debug.touch_simulate_down = true;
        } else if (opts.action == .release) {
            dvui.debug.touch_simulate_down = false;
        }
    }

    if (bb.pointer()) self.pointer_last = bb;
    const target_id = opts.target_id orelse self.captureId(bb);
    const winId = self.subwindows.windowFor(self.mouse_pt);

    if (opts.action == .press) {
        self.input_by_keyboard = false;
        self.focus_by_keyboard = false;
    }
    if (opts.action == .press and bb.pointer()) {
        _ = try self.addEventFocus(.{ .pt = self.mouse_pt, .button = bb });
    }

    self.positionMouseEventRemove();

    const clicks = self.clickCount(opts.action, bb, self.mouse_pt, opts.clicks);

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .target_widgetId = target_id,
        .evt = .{
            .mouse = .{
                .action = opts.action,
                .button = bb,
                .mod = self.modifiers,
                .clicks = clicks,
                .p = self.mouse_pt,
                .floating_win = winId,
            },
        },
    });

    const ret = (self.data().id != winId);
    try self.positionMouseEventAdd();
    return ret;
}

/// Heuristic for detecting MouseType for GLFW-based backends (like raylib)
pub fn mouseTypeGLFW(batch_min: f32) dvui.enums.MouseType {
    if (builtin.os.tag.isDarwin()) {
        return if (batch_min == 0.1) .trackpad else .mouse;
    }

    // windows/linux - mouse is whole integers
    return if (batch_min - @trunc(batch_min) == 0) .mouse else .trackpad;
}

/// This helps backends guess at the mouse type to pass to `addEventMouseWheel`.
///
/// Backends can call this, passing the raw wheel amount, and getting back the
/// smallest raw wheel amount seen in this batch.  First call you get the same
/// thing back, batch resets if there is 1 second without data.
pub fn mouseWheelBatch(self: *Self, dir: dvui.enums.Direction, raw_delta: f32) f32 {
    //dvui.log.debug("mouseWheelBatch: {any} {d}", .{ dir, raw_delta });
    const delta_abs = @abs(raw_delta);

    const now = std.Io.Clock.awake.now(dvui.io).nanoseconds;
    if (now - self.mouse_type_last_wheel_ns > std.time.ns_per_s) {
        self.mouse_type_min = .{ 99999, 99999 };
    }
    self.mouse_type_last_wheel_ns = now;

    const ax: usize = if (dir == .horizontal) 0 else 1;
    self.mouse_type_min[ax] = @min(self.mouse_type_min[ax], delta_abs);
    return self.mouse_type_min[ax];
}

/// Add a mouse wheel event.  Positive ticks means scrolling up / scrolling right.
///
/// If the shift key is being held, any vertical scroll will be transformed to
/// horizontal.
///
/// When `mouse_type` is non-null, it sets what `dvui.mouseType` returns. See
/// `mouseWheelBatch`.
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventMouseWheel(self: *Self, ticks: f32, dir: dvui.enums.Direction, mouse_type: ?dvui.enums.MouseType) std.mem.Allocator.Error!bool {
    if (mouse_type) |mt| self.mouse_type = mt;

    self.positionMouseEventRemove();

    const winId = self.subwindows.windowFor(self.mouse_pt);

    //std.debug.print("mouse wheel {d}\n", .{ticks});

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .evt = .{
            .mouse = .{
                .action = if (dir == .vertical)
                    if (self.modifiers.shiftOnly())
                        .{ .wheel_x = ticks }
                    else
                        .{ .wheel_y = ticks }
                else
                    .{ .wheel_x = ticks },
                .button = .none,
                .mod = self.modifiers,
                .p = self.mouse_pt,
                .floating_win = winId,
            },
        },
    });

    const ret = (self.data().id != winId);
    try self.positionMouseEventAdd();
    return ret;
}

/// Add an event that represents a finger moving while touching the screen.
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventTouchMotion(self: *Self, finger: dvui.enums.Button, xnorm: f32, ynorm: f32, dxnorm: f32, dynorm: f32) std.mem.Allocator.Error!bool {
    self.positionMouseEventRemove();

    const newpt = (Point{ .x = xnorm * self.data().rect.w, .y = ynorm * self.data().rect.h }).scale(self.natural_scale, Point.Physical);
    //std.debug.print("touch motion {} {d} {d}\n", .{ finger, newpt.x, newpt.y });
    self.mouse_pt = newpt;

    const dp = (Point{ .x = dxnorm * self.data().rect.w, .y = dynorm * self.data().rect.h }).scale(self.natural_scale, Point.Physical);

    const winId = self.subwindows.windowFor(self.mouse_pt);

    self.pointer_last = finger;
    const widget_id = self.captureId(finger);

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .target_widgetId = widget_id,
        .evt = .{
            .mouse = .{
                .action = .{ .motion = dp },
                .button = finger,
                .mod = self.modifiers,
                .p = self.mouse_pt,
                .floating_win = winId,
            },
        },
    });

    const ret = (self.data().id != winId);
    try self.positionMouseEventAdd();
    return ret;
}

/// Add an event that represents a touch gesture.
///
/// finger is used for event matching.
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventGesture(self: *Self, finger: dvui.enums.Button, gesture: Event.Mouse.Action) std.mem.Allocator.Error!bool {
    self.positionMouseEventRemove();

    const winId = self.subwindows.windowFor(self.mouse_pt);

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .target_widgetId = self.captureId(.touch0),
        .evt = .{
            .mouse = .{
                .action = gesture,
                .button = finger,
                .mod = self.modifiers,
                .p = self.mouse_pt,
                .floating_win = winId,
            },
        },
    });

    const ret = (self.data().id != winId);
    try self.positionMouseEventAdd();
    return ret;
}

/// Add an event for a OS Window-level action (close, resize, etc.)
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventWindow(self: *Self, evt: Event.Window) std.mem.Allocator.Error!void {
    self.positionMouseEventRemove();

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .target_widgetId = self.data().id,
        .evt = .{ .window = evt },
    });

    try self.positionMouseEventAdd();
}

/// Add an event for an Application-level action (quit, going to background, etc.)
///
/// This can be called outside begin/end.  You should add all the events
/// for a frame either before begin() or just after begin() and before
/// calling normal dvui widgets.  end() clears the event list.
pub fn addEventApp(self: *Self, evt: Event.App) std.mem.Allocator.Error!void {
    self.positionMouseEventRemove();

    self.event_num += 1;
    try self.events.append(self.arena(), Event{
        .num = self.event_num,
        .evt = .{ .app = evt },
    });

    try self.positionMouseEventAdd();
}

pub fn FPS(self: *const Self) f32 {
    const diff = self.frame_times[0];
    if (diff == 0) {
        return 0;
    }

    const avg = @as(f32, @floatFromInt(diff)) / @as(f32, @floatFromInt(self.frame_times.len - 1));
    const fps = 1_000_000.0 / avg;

    if (false) {
        std.debug.print("frame times\n", .{});
        var last: u32 = self.frame_times[0];
        for (self.frame_times, 0..) |t, i| {
            std.debug.print("  {d} {d} - {d}\n", .{ i, t, last - t });
            last = t;
        }
    }

    return fps;
}

/// `RenderStats` from the last completed frame: draw calls, triangles,
/// vertices, texture binds, and textures created. Counters are reset at the
/// start of each frame and snapshotted once rendering finishes, so this is
/// stable to read at any point in the frame loop.
pub fn renderStats(self: *const Self) RenderStats {
    return self.render_stats_last;
}

/// `FrameTiming` from the last completed frame: CPU nanoseconds spent in the
/// event, build, and render phases plus the frame total. Computed at phase
/// boundaries and snapshotted in `end`, so this is stable to read at any point
/// in the frame loop.
pub fn frameTiming(self: *const Self) FrameTiming {
    return self.frame_timing_last;
}

/// `a - b` clamped to a non-negative `u64`. Used for phase durations from the
/// monotonic-ish backend clock, guarding against clock jumps.
fn nsSince(a: i128, b: i128) u64 {
    return @intCast(@max(0, a - b));
}

/// Coordinates with `Window.waitTime` to run frames only when needed.
///
/// If on the previous frame you called `Window.waitTime` and waited with event
/// interruption, then pass true if that wait was interrupted (by an event).
///
/// Typically called right before `Window.begin`.
///
/// See usage in the example folder for the backend of you choice.
pub fn beginWait(self: *Self, interrupted: bool) i128 {
    var new_time = @max(self.frame_time_ns, self.backend.nanoTime());

    if (self.loop_wait_target) |target| {
        if (self.loop_wait_target_can_interrupt and interrupted) {
            // interrupted by event, so don't adjust slop for target
            //std.debug.print("beginWait interrupted by event\n", .{});
            return new_time;
        }

        //std.debug.print("beginWait adjusting slop\n", .{});
        // we were trying to sleep for a specific amount of time, adjust slop to
        // compensate if we didn't hit our target
        if (new_time > target) {
            // woke up later than expected
            self.loop_target_slop_frames = math.clamp(self.loop_target_slop_frames * 2, 1, 1000);
            self.loop_target_slop += self.loop_target_slop_frames;
        } else if (new_time < target) {
            // woke up sooner than expected
            self.loop_target_slop_frames = math.clamp(self.loop_target_slop_frames * 2, -1000, -1);
            self.loop_target_slop += self.loop_target_slop_frames;

            const max_behind = std.time.ns_per_ms;
            if (new_time > target - max_behind) {
                // we are early (but not too early), so spin a bit to try and hit target
                //var i: usize = 0;
                //var first_time = new_time;
                while (new_time < target) {
                    //i += 1;
                    self.backend.sleep(0);
                    new_time = @max(self.frame_time_ns, self.backend.nanoTime());
                }

                //if (i > 0) {
                //  std.debug.print("    begin {d} spun {d} {d}us\n", .{self.loop_target_slop, i, @divFloor(new_time - first_time, 1000)});
                //}
            }
        }

        // make sure this never gets too crazy -1ms to 100ms
        self.loop_target_slop = math.clamp(self.loop_target_slop, -1_000, 100_000);
    }

    //std.debug.print("beginWait {d:6} {d}\n", .{ self.loop_target_slop, self.loop_target_slop_frames });
    return new_time;
}

/// Takes output of `Window.end`.  Returns microseconds the app should wait
/// (with event interruption) before running the render loop again.
///
/// If `Window.max_fps` is not null, will sleep to keep the framerate under
/// that (usually set in the Debug window).
///
/// Pass return value to backend.waitEventTimeout().
/// Cooperates with `Window.beginWait` to estimate how much time is being spent
/// outside the render loop and account for that.
pub fn waitTime(self: *Self, end_micros: ?u32) u32 {
    // end_micros is the naive value we want to be between last begin and next begin

    // minimum time to wait to hit max fps target
    var min_micros: u32 = 0;
    if (self.max_fps) |mfps| {
        min_micros = @as(u32, @trunc(1_000_000.0 / mfps));
    }

    //std.debug.print("  end {d:6} min {d:6}", .{end_micros, min_micros});

    // wait_micros is amount on top of min_micros we will conditionally wait
    var wait_micros = (end_micros orelse 0) -| min_micros;

    // assume that we won't target a specific time to sleep but if we do
    // calculate the targets before removing so_far and slop
    self.loop_wait_target = null;
    self.loop_wait_target_can_interrupt = false;
    const target_min = min_micros;
    const target = min_micros + wait_micros;

    // how long it's taken from begin to here
    var so_far_nanos = @max(self.frame_time_ns, self.backend.nanoTime()) - self.frame_time_ns;
    so_far_nanos = @divFloor(so_far_nanos, 1000);
    so_far_nanos = @min(so_far_nanos, (1 << 32) - 1);
    var so_far_micros = @as(u32, @intCast(so_far_nanos));
    //std.debug.print("  far {d:6}", .{so_far_micros});

    // take time from min_micros first
    const min_so_far = @min(so_far_micros, min_micros);
    so_far_micros -= min_so_far;
    min_micros -= min_so_far;

    // then take time from wait_micros
    const min_so_far2 = @min(so_far_micros, wait_micros);
    so_far_micros -= min_so_far2;
    wait_micros -= min_so_far2;

    var slop = self.loop_target_slop;

    // get slop we can take out of min_micros
    const min_us_slop = @min(slop, @as(i32, @intCast(min_micros)));
    slop -= min_us_slop;
    if (min_us_slop >= 0) {
        min_micros -= @as(u32, @intCast(min_us_slop));
    } else {
        min_micros += @as(u32, @intCast(-min_us_slop));
    }

    // remaining slop we can take out of wait_micros
    const wait_us_slop = @min(slop, @as(i32, @intCast(wait_micros)));
    slop -= wait_us_slop;
    if (wait_us_slop >= 0) {
        wait_micros -= @as(u32, @intCast(wait_us_slop));
    } else {
        wait_micros += @as(u32, @intCast(-wait_us_slop));
    }

    //std.debug.print("  min {d:6}", .{min_micros});
    if (min_micros > 0) {
        // wait unconditionally for fps target
        self.backend.sleep(min_micros * 1000);
        self.loop_wait_target = self.frame_time_ns + (@as(i128, @intCast(target_min)) * 1000);
    }

    var wait_time_micros_final: u32 = blk: {
        if (end_micros == null) {
            // no target, wait indefinitely for next event
            self.loop_wait_target = null;
            //std.debug.print("  wait indef\n", .{});
            break :blk std.math.maxInt(u32);
        } else if (wait_micros > 0) {
            // wait conditionally
            // since we have a timeout we will try to hit that target but set our
            // flag so that we don't adjust for the target if we wake up to an event
            self.loop_wait_target = self.frame_time_ns + (@as(i128, @intCast(target)) * 1000);
            self.loop_wait_target_can_interrupt = true;
            //std.debug.print("  wait {d:6}\n", .{wait_micros});
            break :blk wait_micros;
        } else {
            // trying to hit the target but ran out of time
            //std.debug.print("  wait none\n", .{});
            break :blk 0;
            // if we had a wait target from min_micros leave it
        }
    };

    // Now that we have the waitTime result for this windows, collect the child's ones
    // and return the smallest to ensure the window in most pressing need gets satisfaction
    // * happens after end(), so child windows we didn't see are already gone
    var child_win_it = self.child_os_wins.iterator();
    while (child_win_it.next()) |remaining_win| {
        const w = remaining_win.value_ptr.dvui_win;
        const child_wait_event_micros = w.waitTime(remaining_win.value_ptr.end_micros);
        wait_time_micros_final = @min(wait_time_micros_final, child_wait_event_micros);
    }

    return wait_time_micros_final;
}

/// Make this window the current window.
///
/// All widgets for this window should be declared between this call and `Window.end`.
pub fn begin(
    self: *Self,
    time_ns: i128,
) dvui.Backend.GenericError!void {
    self.ft_total_start = self.backend.nanoTime();

    try self.backend.accessKitInitInBegin(&self.accesskit);

    // If time_ns jumps backward, then we will stay on the current
    // frame_time_ns.  In that case we use a dummy value (10ms) for updating
    // animations and `secondsSinceLastFrame`.
    var micros_since_last: u32 = 10_000;
    if (time_ns > self.frame_time_ns) {
        // enforce monotinicity
        var nanos_since_last = time_ns - self.frame_time_ns;

        // make sure the @intCast below doesn't panic
        const max_nanos_since_last: i128 = std.math.maxInt(u32) * std.time.ns_per_us;
        nanos_since_last = @min(nanos_since_last, max_nanos_since_last);

        micros_since_last = @as(u32, @intCast(@divFloor(nanos_since_last, std.time.ns_per_us)));
        micros_since_last = @max(1, micros_since_last);
        self.frame_time_ns = time_ns;
    }

    self.secs_since_last_frame = @as(f32, @floatFromInt(micros_since_last)) / 1_000_000;

    if (dvui.debug.logRefresh(null) or dvui.debug.logEvents(null)) {
        log.debug("Window.begin frame_time_ns {d} secs {d}", .{ self.frame_time_ns, self.secs_since_last_frame });
    }

    self.previous_window = dvui.current_window;
    dvui.current_window = self;

    if (self.previous_window) |pw| {
        if (pw == self) {
            log.err("Window.begin() window is already the current_window - ensure Window.end() is called for each Window.begin()\n", .{});
        }
    }

    self.end_rendering_done = false;
    self.render_stats = .{};
    self.cursor_requested = null;
    self.text_input_rect = null;
    self.last_focused_id_this_frame = .zero;
    self.last_focused_id_in_subwindow = .zero;

    // just in case something went wrong, start at zero
    dvui.TabIndexGroup.current = .zero;

    if (self.is_primary)
        dvui.debug.reset(self.gpa);

    self.data_store.reset(self.gpa);
    self.texture_cache.reset(self.backend);
    self.icon_mesh_cache.reset();
    self.path_mesh_cache.reset(self.gpa);
    self.fonts.reset(self.gpa, self.backend);

    for (self.frame_times, 0..) |_, i| {
        if (i == (self.frame_times.len - 1)) {
            self.frame_times[i] = 0;
        } else {
            self.frame_times[i] = self.frame_times[i + 1] +| micros_since_last;
        }
    }

    self.min_sizes.reset();
    //std.debug.print("min_sizes {d}\n", .{self.min_sizes.count()});

    {
        var it = self.tags.iterator();
        while (it.next_resetting()) |kv| {
            //std.debug.print("tag dead free {s}\n", .{kv.key});
            self.gpa.free(kv.key);
        }
        //std.debug.print("tags {d}\n", .{self.tags.count()});
    }

    // Swap current and previous tab index lists
    std.mem.swap(@TypeOf(self.tab_index), &self.tab_index, &self.tab_index_prev);
    // Retain capacity because it's likely to be small and that the same capacity will be needed again
    self.tab_index.clearRetainingCapacity();

    // call this before we call any backend functions like pixelSize or windowSize
    try self.backend.begin(self.arena());

    self.rect_pixels = .fromSize(self.backend.pixelSize());
    dvui.clipSet(self.rect_pixels);

    const sysContentScale = self.backend.contentScale();
    self.data().rect = Rect.Natural.fromSize(self.backend.windowSize()).scale(1.0 / sysContentScale / self.content_scale, Rect);
    self.natural_scale = if (self.data().rect.w == 0) 1.0 else self.rect_pixels.w / self.data().rect.w;

    // deal with floating point weirdness when content_scale is like 1.25
    // otherwise we could end up with rect.w == 753.60004 or natural_scale 1.2499999
    self.data().rect.w = @round(self.data().rect.w * 100.0) / 100.0;
    self.data().rect.h = @round(self.data().rect.h * 100.0) / 100.0;
    self.natural_scale = @round(self.natural_scale * 100.0) / 100.0;

    //dvui.log.debug("window size {d} x {d} renderer size {d} x {d} scale {d} system content scale {d} dvui content_scale {d}", .{ self.data().rect.w, self.data().rect.h, self.rect_pixels.w, self.rect_pixels.h, self.natural_scale, sysContentScale, self.content_scale });

    try self.subwindows.add(self.gpa, self.data().id, self.data().rect, self.rect_pixels, false, null, true);
    _ = self.subwindows.setCurrent(self.data().id, .cast(self.data().rect));

    self.extra_frames_needed -|= 1;

    {
        // update animations and remove dead ones
        // animations are checked in `end()` to affect waiting time
        const micros: i32 = if (micros_since_last > math.maxInt(i32)) math.maxInt(i32) else @as(i32, @intCast(micros_since_last));
        var it = self.animations.iterator();
        while (it.next_used()) |kv| {
            if (kv.value_ptr.end_time <= 0) {
                // was in the past before subtracting micros, so was "done" last frame, remove it
                @TypeOf(self.animations).setUsed(kv.value_ptr, false);
            } else {
                kv.value_ptr.start_time -|= micros;
                kv.value_ptr.end_time -|= micros;
                // was in the future last frame, so even if end_time is now
                // negative, we keep it so it's "done" this frame
            }
        }
        self.animations.reset();
    }

    for (&self.captures, &self.captured_last_frame) |*cap, *seen| {
        // widget that had capture went away
        if (!seen.*) cap.* = null;
        seen.* = false;
    }

    self.data().parent = self.widget();
    self.current_parent = self.widget();
    self.data().register();

    self.layout = .{};

    // Frame phase timing: begin() is done, the app will now pump OS events and
    // then run widget code. The first widget to register ends the event phase
    // and starts the build phase (see `WidgetData.register`). Default
    // ft_build_start to here so an empty frame (no widgets) stays sane.
    self.ft_events_start = self.backend.nanoTime();
    self.ft_build_start = self.ft_events_start;
    self.ft_awaiting_build = true;
}

fn positionMouseEventAdd(self: *Self) std.mem.Allocator.Error!void {
    const widget_id = self.captureId(self.pointer_last);

    try self.events.append(self.arena(), .{
        .num = self.event_num + 1,
        .target_widgetId = widget_id,
        .evt = .{ .mouse = .{
            .action = .position,
            .button = .none,
            .mod = self.modifiers,
            .p = self.mouse_pt,
            .floating_win = self.subwindows.windowFor(self.mouse_pt),
        } },
    });
}

fn positionMouseEventRemove(self: *Self) void {
    if (self.events.pop()) |e| {
        if (e.evt != .mouse or e.evt.mouse.action != .position) {
            log.err("positionMouseEventRemove removed a non-mouse or non-position event\n", .{});
        }
    }
}

/// Return the cursor the gui wants.  Client code should cache this if
/// switching the platform's cursor is expensive.
pub fn cursorRequested(self: *const Self) dvui.enums.Cursor {
    if (self.dragging.cursor) |cur| {
        for (self.dragging.fingers) |f| {
            if (f.state == .dragging) return cur;
        }
    }

    return self.cursor_requested orelse .arrow;
}

/// Return the cursor the gui wants or null if mouse is not in gui windows.
/// Client code should cache this if switching the platform's cursor is
/// expensive.
pub fn cursorRequestedFloating(self: *const Self) ?dvui.enums.Cursor {
    if (self.captureId(.none) != null or self.subwindows.windowFor(self.mouse_pt) != self.data().id) {
        // gui owns the cursor if we have mouse capture or if the mouse is above
        // a floating window
        return self.cursorRequested();
    } else {
        // no capture, not above a floating window, so client owns the cursor
        return null;
    }
}

/// If a widget called wantTextInput this frame, return the rect of where the
/// text input is happening.
///
/// Apps and backends should use this to show an on screen keyboard and/or
/// position an IME window.
pub fn textInputRequested(self: *const Self) ?Rect.Natural {
    return self.text_input_rect;
}

pub fn addRenderCommand(self: *Self, cmd: dvui.RenderCommand.Command, after: bool) void {
    var sw = self.subwindows.current() orelse &self.subwindows.stack.items[0];
    const render_cmd: dvui.RenderCommand = .{
        .target = self.render_target.texture,
        .clip = self.clipRect,
        .alpha = self.alpha,
        .snap = self.snap_to_pixels,
        .kerning = self.kerning,
        .cmd = cmd,
    };
    if (after) {
        (self.defer_render_cmds_after orelse &sw.render_cmds_after).append(self.arena(), render_cmd) catch |err| {
            dvui.logError(@src(), err, "Could not append to render_cmds_after", .{});
        };
    } else {
        (self.defer_render_cmds orelse &sw.render_cmds).append(self.arena(), render_cmd) catch |err| {
            dvui.logError(@src(), err, "Could not append to render_cmds", .{});
        };
    }
}

pub fn renderCommands(self: *Self, queue: []const dvui.RenderCommand, target: ?dvui.Texture.Target) !void {
    const old_snap = self.snap_to_pixels;
    defer self.snap_to_pixels = old_snap;

    const old_kern = self.kerning;
    defer self.kerning = old_kern;

    const old_alpha = self.alpha;
    defer self.alpha = old_alpha;

    const old_clip = self.clipRect;
    defer self.clipRect = old_clip;

    const old_rendering = self.render_target.rendering;
    self.render_target.rendering = true;
    defer self.render_target.rendering = old_rendering;

    for (queue) |*drc| {
        if (drc.target == null and target != null) continue;
        if (drc.target != null and target == null) continue;
        if (drc.target != null and target != null and drc.target.?.ptr != target.?.ptr) continue;

        self.snap_to_pixels = drc.snap;
        self.kerning = drc.kerning;
        self.clipRect = drc.clip;
        self.alpha = drc.alpha;
        switch (drc.cmd) {
            .text => |t| {
                try dvui.renderText(t);
            },
            .texture => |t| {
                try dvui.renderTexture(t.tex, t.rs, t.opts);
            },
            .pathFillConvex => |pf| {
                var options = pf.opts;
                options.color = options.color.opacity(self.alpha);
                var triangles = try pf.path.fillConvexTriangles(self.lifo(), options);
                defer triangles.deinit(self.lifo());
                try dvui.renderTriangles(triangles, triangles.texture);
            },
            .pathFill => |pf| {
                var options = pf.opts;
                options.color = options.color.opacity(self.alpha);
                var triangles = try dvui.Path.fillTriangles(self.lifo(), pf.contours, options);
                defer triangles.deinit(self.lifo());
                try dvui.renderTriangles(triangles, triangles.texture);
            },
            .pathStroke => |ps| {
                var options = ps.opts;
                options.color = options.color.opacity(self.alpha);
                var triangles = try dvui.Path.strokeTriangles(self.lifo(), ps.paths, options);
                defer triangles.deinit(self.lifo());
                try dvui.renderTriangles(triangles, triangles.texture);
            },
            .triangles => |t| {
                try dvui.renderTriangles(t.tri, t.tex);
            },
        }
    }
}

pub fn timer(self: *Self, id: Id, micros: i32) void {
    // when start_time is in the future, we won't spam frames, so this will
    // cause a single frame and then expire
    const a = Animation{ .start_time = micros, .end_time = micros };
    const h = id.update("_timer");
    self.animations.put(self.gpa, h, a) catch |err| {
        dvui.logError(@src(), err, "Could not add timer for {x}", .{id});
    };
}

pub fn timerRemove(self: *Self, id: Id) void {
    const h = id.update("_timer");
    _ = self.animations.remove(h);
}

/// Standard way of showing toasts.  For the main window, this is called with
/// null in Window.end().
///
/// For floating windows or other widgets, pass non-null id. Then it shows
/// toasts that were previously added with non-null subwindow_id, and they are
/// shown on top of the current subwindow.
///
/// Toasts are shown in rect centered horizontally and 70% down vertically.
pub fn toastsShow(self: *Self, subwindow_id: ?Id, rect: Rect.Natural) void {
    var it = self.toasts.iterator(subwindow_id);
    it.i = self.toasts.indexOfSubwindow(subwindow_id) orelse return;

    const rect_phys = self.rectScale().rectToPhysical(.cast(rect));
    const midPoint: dvui.Point.Physical = .{ .x = rect_phys.x + 0.5 * rect_phys.w, .y = rect_phys.y + 0.7 * rect_phys.h };
    var toast_win: dvui.FloatingWidget = undefined;
    toast_win.init(@src(), .{ .stay_above_parent = subwindow_id != null, .from = midPoint }, .{ .role = .status, .background = false, .border = .{}, .label = .{ .label_widget = .next } });
    defer toast_win.deinit();

    var vbox = dvui.box(@src(), .{}, .{});
    defer vbox.deinit();

    while (it.next()) |t| {
        t.display(t.id) catch |err| {
            dvui.logError(@src(), err, "Toast {x}", .{t.id});
        };
    }
}

pub const endOptions = struct {
    /// If true, cursor managment and actual rendering is managed for the user.
    /// Typically, "ontop" usage would set this to false since it's managed by the main application already.
    manage_backend: bool = true,
    show_toasts: bool = true,
};

/// Normally this is called for you in `end`, but you can call it separately in
/// case you want to do something after everything has been rendered.
pub fn endRendering(self: *Self, opts: endOptions) void {
    // Frame phase timing: the build phase ends here and the render phase begins.
    // Close out the event/build phases before the toasts/dialogs/debug below,
    // since those register widgets that must not be taken for the build phase.
    const render_start = self.backend.nanoTime();
    self.ft_awaiting_build = false;
    self.frame_timing_last.events_ns = nsSince(self.ft_build_start, self.ft_events_start);
    self.frame_timing_last.build_ns = nsSince(render_start, self.ft_build_start);

    // The build phase is over, so stop capturing the widget tree for
    // `Debug.dumpFrame` before the inspector/dialogs below register widgets.
    dvui.debug.capturing = false;

    if (opts.show_toasts) {
        dvui.toastsShow(null, dvui.windowRect());
    }
    var dialog_it = self.dialogs.iterator(null);
    while (dialog_it.next()) |d| {
        d.display(d.id) catch |err| {
            dvui.logError(@src(), err, "Dialog {x}", .{d.id});
        };
    }

    if (self.is_primary)
        dvui.debug.show();

    for (self.subwindows.stack.items) |*sw| {
        self.renderCommands(sw.render_cmds.items, self.render_target.texture) catch |err| {
            dvui.logError(@src(), err, "Failed to render commands for subwindow {x}", .{sw.id});
        };
        // Set to empty because it's allocated on the arena and will be freed there
        sw.render_cmds = .empty;

        self.renderCommands(sw.render_cmds_after.items, self.render_target.texture) catch |err| {
            dvui.logError(@src(), err, "Failed to render commands after for subwindow {x}", .{sw.id});
        };
        // Set to empty because it's allocated on the arena and will be freed there
        sw.render_cmds_after = .empty;
    }

    self.render_stats_last = self.render_stats;
    self.frame_timing_last.render_ns = nsSince(self.backend.nanoTime(), render_start);
    self.end_rendering_done = true;
}

/// End of this window gui's rendering.  Renders retained dialogs and all
/// deferred rendering (subwindows, focus highlights).  Returns micros we
/// want between last call to `begin` and next call to `begin` (or null
/// meaning wait for event).  If wanted, pass return value to `waitTime` to
/// get a useful time to wait between render loops.
pub fn end(self: *Self, opts: endOptions) !?u32 {
    // make sure all widgets reset the parent
    dvui.parentReset(self.data().id, self.widget());

    // endRendering does debug window, do that before cleaning up events
    if (!self.end_rendering_done) {
        self.endRendering(opts);
    }

    // events may have been tagged with a focus widget that never showed up
    const evts = dvui.events();
    var tab_dir: dvui.Point = .{};
    for (evts) |*e| {
        // this is the end of the line for all events, only eventMatch where needed
        if (e.handled) continue;

        // global - deal with unhandled mouse release to stop drag (maybe the
        // widget went away, or we had a cross-widget drag where the mouse up
        // happened not above a drop target)
        if (e.evt == .mouse and e.evt.mouse.action == .release and self.dragging.slot(e.evt.mouse.button).state == .dragging and self.dragging.slot(e.evt.mouse.button).button == e.evt.mouse.button) {
            if (dvui.debug.logEvents(null)) {
                log.debug("Clearing drag ({?s}) for unhandled mouse release {s}", .{ self.dragging.slot(e.evt.mouse.button).name, @tagName(e.evt.mouse.button) });
            }
            self.dragging.end(e.evt.mouse.button);
            self.refreshWindow(@src(), null);
        }

        if (e.evt == .mouse) {
            if (!dvui.eventMatch(e, .{ .id = self.data().id, .r = self.rect_pixels })) continue;
            if (e.evt.mouse.action == .focus) {
                // unhandled click, clear focus
                e.handle(@src(), self.data());
                self.focusWidget(null, null, null);
            }
        } else if (e.evt == .key) {
            // global - don't call eventMatch
            const ke = e.evt.key;
            if (ke.action == .down or ke.action == .repeat) {
                if (ke.matchBind("next_widget")) {
                    e.handle(@src(), self.data());
                    dvui.tabIndexNext(e.num);
                    continue;
                }

                if (ke.matchBind("prev_widget")) {
                    e.handle(@src(), self.data());
                    dvui.tabIndexPrev(e.num);
                    continue;
                }

                if (ke.matchBind("zoom_in")) {
                    e.handle(@src(), self.data());
                    self.content_scale += 0.1;
                    self.refreshWindow(@src(), null);
                    continue;
                }

                if (ke.matchBind("zoom_out")) {
                    e.handle(@src(), self.data());
                    self.content_scale -= 0.1;
                    self.refreshWindow(@src(), null);
                    continue;
                }

                if (ke.code == .up) {
                    e.handle(@src(), self.data());
                    tab_dir.y = -1;
                    continue;
                }

                if (ke.code == .down) {
                    e.handle(@src(), self.data());
                    tab_dir.y = 1;
                    continue;
                }

                if (ke.code == .left) {
                    e.handle(@src(), self.data());
                    tab_dir.x = -1;
                    continue;
                }

                if (ke.code == .right) {
                    e.handle(@src(), self.data());
                    tab_dir.x = 1;
                    continue;
                }
            }
        } else if (e.evt == .window) {
            if (!dvui.eventMatch(e, .{ .id = self.data().id, .r = self.rect_pixels })) continue;
            if (e.evt.window.action == .close) {
                e.handle(@src(), self.data());
                self.close();
                self.refreshWindow(@src(), null);
            } else if (e.evt.window.action == .leave) {
                e.handle(@src(), self.data());
                // Put off-screen to avoid things like hover to appear stuck
                self.mouse_pt = .{ .x = -1, .y = -1 };
                self.refreshWindow(@src(), null);
            }
        } else if (e.evt == .app) {
            if (!dvui.eventMatch(e, .{ .id = self.data().id, .r = self.rect_pixels })) continue;
            if (e.evt.app.action == .quit) {
                e.handle(@src(), self.data());
                self.close();
                self.refreshWindow(@src(), null);
            }
        }
    }

    if (tab_dir.nonZero()) {
        const angle = std.math.atan2(tab_dir.y, tab_dir.x);
        dvui.tabIndexDirection(angle, null);
    }

    if (dvui.debug.logEvents(null)) {
        for (evts) |*e| {
            if (e.handled) continue;
            log.debug("Unhandled {f}", .{e});
        }
    }

    const focused_sw = self.subwindows.focused();
    if (focused_sw != null and !focused_sw.?.used) {
        // our focused subwindow didn't show this frame, focus the highest one that did
        var i = self.subwindows.stack.items.len;
        while (i > 0) : (i -= 1) {
            const sw = self.subwindows.stack.items[i - 1];
            if (sw.used and sw.stay_above_parent_window == null) {
                //std.debug.print("focused subwindow lost, focusing {d}\n", .{i - 1});
                self.focusSubwindow(sw.id, null);
                break;
            }
        }

        self.refreshWindow(@src(), null);
    }

    // Call this before freeing data so backend can use data allocated during frame.
    try self.backend.end();

    self.mouse_pt_prev = self.mouse_pt;

    // Check that the final event was our synthetic mouse position event.
    // If one of the addEvent* functions forgot to add the synthetic mouse
    // event to the end this will print a debug message.
    self.positionMouseEventRemove();

    {
        const cap = self._arena.queryCapacity();
        //std.log.debug("_arena capacity {d}", .{cap});
        _ = self._arena.reset(.{ .retain_with_limit = cap - @divTrunc(cap, 10) });
    }

    {
        const cap = self._lifo_arena.queryCapacity();
        //std.log.debug("_lifo_arena capacity {d}", .{cap});
        _ = self._lifo_arena.reset(.{ .retain_with_limit = cap - @divTrunc(cap, 10) });
    }

    {
        const cap = self._widget_stack.arena.queryCapacity();
        //std.log.debug("_widget_stack capacity {d}", .{cap});
        _ = self._widget_stack.reset(.{ .retain_with_limit = cap - @divTrunc(cap, 10) });
    }

    // Do this here so subwindows that didn't show are gone for events.
    // Prevent mouse event being tagged with a menu that went away this frame.
    self.subwindows.reset();

    try self.initEvents();

    if (self.inject_motion_event) {
        self.inject_motion_event = false;
        _ = try self.addEventMouseMotion(.{ .pt = self.mouse_pt });
    }

    if (dvui.accesskit_enabled) {
        self.accesskit.pushUpdates();
    }

    defer dvui.current_window = self.previous_window;

    // Frame phase timing: all CPU work is done (event/build/render were filled
    // in by endRendering). Snapshot the total before the backend presents, so a
    // blocking/vsync renderPresent doesn't pollute this CPU timing.
    self.frame_timing_last.total_ns = nsSince(self.backend.nanoTime(), self.ft_total_start);

    if (opts.manage_backend) {
        self.backend.setCursor(self.cursorRequested());
        self.backend.textInputRect(self.textInputRequested());
        self.backend.renderPresent();
    }

    {
        // Now close the child os windows that we didn't see during this frame.
        var child_win_it = self.child_os_wins.iterator();
        while (child_win_it.next_resetting()) |missing_win| {
            missing_win.value.deinit(self.gpa);
        }
        // And reset the `has_begin` flag to spot duplicate
        child_win_it = self.child_os_wins.iterator();
        while (child_win_it.next()) |remaining_win| {
            remaining_win.value_ptr.has_begin = false;
        }
    }

    // This is what refresh affects
    if (self.extra_frames_needed > 0) {
        return 0;
    }

    // If there are current animations, return 0 so we go as fast as we can.
    // If all animations are scheduled in the future, pick the soonest start.
    var ret: ?u32 = null;
    var it = self.animations.iterator();
    while (it.next_used()) |kv| {
        if (kv.value_ptr.start_time > 0) {
            const st = @as(u32, @intCast(kv.value_ptr.start_time));
            ret = @min(ret orelse st, st);
        } else if (kv.value_ptr.end_time > 0) {
            ret = 0;
            break;
        }
    }

    return ret;
}

fn close(self: *Self) void {
    if (self.open_flag) |of| {
        of.* = false;
    } else {
        dvui.log.warn("{s}:{d} dvui.Window processed closing window event but it has no open_flag", .{ self.data().src.file, self.data().src.line });
    }
}

fn initEvents(self: *Self) std.mem.Allocator.Error!void {
    self.events = .empty;
    self.event_num = 0;

    // We want a position mouse event to do mouse cursors.  It needs to be
    // final so if there was a drag end the cursor will still be set
    // correctly.  We don't know when the client gives us the last event,
    // so make our position event now, and addEvent* functions will remove
    // and re-add to keep it as the final event.
    try self.positionMouseEventAdd();
}

pub fn widget(self: *Self) Widget {
    return Widget.init(self, data, rectFor, screenRectScale, minSizeForChild);
}

pub fn data(self: *const Self) *WidgetData {
    return self.wd.validate();
}

pub fn rectFor(self: *Self, id: Id, min_size: Size, e: Options.Expand, g: Options.Gravity) Rect {
    return self.layout.rectFor(self.data().rect, id, min_size, e, g);
}

pub fn rectScale(self: *Self) RectScale {
    return .{ .r = self.rect_pixels, .s = self.natural_scale };
}

pub fn screenRectScale(self: *Self, r: Rect) RectScale {
    return self.rectScale().rectToRectScale(r);
}

pub fn minSizeForChild(self: *Self, s: Size) void {
    // os window doesn't size itself based on children
    _ = self;
    _ = s;
}

const WidgetStack = @import("WidgetStack.zig");

const Options = dvui.Options;
const Rect = dvui.Rect;
const RectScale = dvui.RectScale;
const Size = dvui.Size;
const Point = dvui.Point;
const Event = dvui.Event;
const WidgetData = dvui.WidgetData;
const Widget = dvui.Widget;
const Id = dvui.Id;

const Animation = dvui.Animation;
const Theme = dvui.Theme;
const Dialog = dvui.Dialog;
const Toast = dvui.Toast;

const c = dvui.c;

const std = @import("std");
const math = std.math;
const builtin = @import("builtin");
const dvui = @import("dvui.zig");

test "renderStats and frameTiming are populated after a frame" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();

    const frame = struct {
        fn frame() !dvui.App.Result {
            var box = dvui.box(@src(), .{}, .{ .expand = .both, .background = true, .style = .window });
            defer box.deinit();
            dvui.label(@src(), "hello {d}", .{42}, .{});
            return .ok;
        }
    }.frame;

    try dvui.testing.settle(frame);

    const win = dvui.currentWindow();

    // Render stats (#1): a backgrounded box with a label must produce draws.
    const rs = win.renderStats();
    try std.testing.expect(rs.draw_calls > 0);
    try std.testing.expect(rs.triangles > 0);
    try std.testing.expect(rs.vertices > 0);

    // Frame timing (#3): every phase ran this frame. The testing backend's
    // nanoTime is a fake clock that strictly increments per call, so each phase
    // boundary lands on a later tick and every span is non-zero. The build and
    // render phases are nested in (and disjoint within) the frame total.
    const ft = win.frameTiming();
    try std.testing.expect(ft.events_ns > 0);
    try std.testing.expect(ft.build_ns > 0);
    try std.testing.expect(ft.render_ns > 0);
    try std.testing.expect(ft.total_ns >= ft.build_ns + ft.render_ns);
}

/// Adds a press or a release and gives the count of its click.
fn testClick(win: *Self, button: dvui.enums.Button, action: Event.Mouse.Action, clicks: ?u8) !u8 {
    _ = try win.addEventPointer(.{ .button = button, .action = action, .clicks = clicks });
    var i = win.events.items.len;
    while (i > 0) {
        i -= 1;
        const e = win.events.items[i];
        if (e.evt == .mouse and std.meta.activeTag(e.evt.mouse.action) == std.meta.activeTag(action)) {
            return e.evt.mouse.clicks;
        }
    }
    return error.TestUnexpectedResult;
}

test "a press in the place of the one before goes on with its run of clicks" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();
    const win = t.window;
    const scale = win.natural_scale;

    _ = try win.addEventMouseMotion(.{ .pt = .{ .x = 100, .y = 100 } });
    for (1..4) |n| {
        try std.testing.expectEqual(n, try testClick(win, .left, .press, null));
        try std.testing.expectEqual(n, try testClick(win, .left, .release, null));
    }

    // as far as click_distance is still the place
    _ = try win.addEventMouseMotion(.{ .pt = .{ .x = 100 + win.click_distance * scale, .y = 100 } });
    try std.testing.expectEqual(4, try testClick(win, .left, .press, null));
    // the place is the press before's
    const far = 100 + (2 * win.click_distance + 1) * scale;
    _ = try win.addEventMouseMotion(.{ .pt = .{ .x = far, .y = 100 } });
    try std.testing.expectEqual(1, try testClick(win, .left, .press, null));

    // another button begins a run of its own
    try std.testing.expectEqual(1, try testClick(win, .right, .press, null));
    try std.testing.expectEqual(1, try testClick(win, .right, .release, null));
    try std.testing.expectEqual(1, try testClick(win, .left, .press, null));

    // the other actions have no count
    _ = try win.addEventMouseMotion(.{ .pt = .{ .x = 10, .y = 10 } });
    const last = win.events.items[win.events.items.len - 1];
    try std.testing.expectEqual(0, last.evt.mouse.clicks);
}

test "a press past click_interval_ns begins a run of clicks" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();
    const win = t.window;

    switch (dvui.backend.kind) {
        .testing => {
            // the testing backend's clock goes on with each read of it
            const first = t.backend.time;
            try std.testing.expectEqual(1, try testClick(win, .left, .press, null));
            try std.testing.expectEqual(1, try testClick(win, .left, .release, null));
            t.backend.time = first + win.click_interval_ns;
            try std.testing.expectEqual(2, try testClick(win, .left, .press, null));
            try std.testing.expectEqual(2, try testClick(win, .left, .release, null));
            t.backend.time += win.click_interval_ns + 1;
            try std.testing.expectEqual(1, try testClick(win, .left, .press, null));
        },
        else => return error.SkipZigTest,
    }
}

test "the count a backend gives is the count of the click" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();
    const win = t.window;

    try std.testing.expectEqual(2, try testClick(win, .left, .press, 2));
    try std.testing.expectEqual(2, try testClick(win, .left, .release, 2));
    // a press dvui counts goes on from the system's count
    try std.testing.expectEqual(3, try testClick(win, .left, .press, null));
    try std.testing.expectEqual(3, try testClick(win, .left, .release, null));
}

test {
    @import("std").testing.refAllDecls(@This());
}
