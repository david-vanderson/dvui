//! [DVUI](https://david-vanderson.github.io/) is a general purpose Zig GUI toolkit.
//!
//! ![<Examples-demo.png>](Examples-demo.png)
//!
//! `dvui` module has everything required by client code. `const dvui = @import("dvui");` is the only required import.
//!
//! Most UI widgets can be created via high level functions like `dvui.button`, which create the underlying `dvui.ButtonWidget` for you, process events, and draw the widget.
//!
//! For more control over a widget's lifetime, event processing, or drawing, start by copying the body of the high level function.  More informations is available in the [project's readme](https://github.com/david-vanderson/dvui/blob/main/README.md).
//!
//! A complete list of available widgets can be found under `dvui.widgets`.  The demo includes examples of all widgets.
//!
//! ## Backends
//! - [sdl](#dvui.backends.sdl)
//! - [web](#dvui.backends.web)
//! - [raylib](#dvui.backends.raylib)
//! - [wio](#dvui.backends.wio)
//! - [glfw](#dvui.backends.glfw)
//! - [dx11](#dvui.backends.dx11)
//! - [testing](#dvui.backends.testing)
//!
const builtin = @import("builtin");
const std = @import("std");
const Io = std.Io;
/// Using this in application code will hinder ZLS from referencing the correct backend.
/// To avoid this import the backend directly from the applications build.zig
///
/// ```zig
/// // build.zig
/// mod.addImport("dvui", dvui_dep.module("dvui_sdl3"));
/// mod.addImport("backend", dvui_dep.module("sdl3"));
///
/// // src/main.zig
/// const dvui = @import("dvui");
/// const Backend = @import("backend");
/// ```
pub const backend = @import("backend");
pub const render_backend = @import("render_backend");
const tvg = @import("svg2tvg");

pub const math = std.math;
pub const Hasher = std.hash.Wyhash;

pub const App = @import("App.zig");
pub const Backend = @import("Backend.zig");
pub const Window = @import("Window.zig");
pub const Subwindows = @import("Subwindows.zig");
pub const BlurBackdrop = @import("BlurBackdrop.zig");
pub const Examples = @import("Examples.zig");

pub const Color = @import("Color.zig");
pub const Event = @import("Event.zig");
pub const Font = @import("Font.zig");
pub const Options = @import("Options.zig");
pub const Point = @import("Point.zig").Point;
pub const Path = @import("Path.zig");
pub const Gradient = @import("Gradient.zig").Gradient;
pub const ColorOrGradient = @import("Gradient.zig").ColorOrGradient;
pub const Rect = @import("Rect.zig").Rect;
pub const RectScale = @import("RectScale.zig");
pub const Corner = @import("Corner.zig").Corner;
pub const CornerRect = @import("Corner.zig").CornerRect;
pub const ScrollInfo = @import("ScrollInfo.zig");
pub const Size = @import("Size.zig").Size;
pub const Theme = @import("Theme.zig");
pub const Triangles = @import("Triangles.zig");
pub const Vertex = @import("Vertex.zig");
pub const Widget = @import("Widget.zig");
pub const WidgetData = @import("WidgetData.zig");
pub const Debug = @import("Debug.zig");
pub const Profiler = @import("Profiler.zig");

pub const entypo = @import("icons/entypo.zig");

// Note : Import widgets this way (i.e. importing them via `src/import_widgets.zig`
// so they are nicely referenced in docs.
// Having `pub const widgets = ` allow to refer the page with `dvui.widgets` in doccoment
pub const widgets = @import("import_widgets.zig");
pub const AnimateWidget = widgets.AnimateWidget;
pub const BoxWidget = widgets.BoxWidget;
pub const CacheWidget = widgets.CacheWidget;
pub const CacheSizeWidget = widgets.CacheSizeWidget;
pub const ColorPickerWidget = widgets.ColorPickerWidget;
pub const FlexBoxWidget = widgets.FlexBoxWidget;
pub const ReorderWidget = widgets.ReorderWidget;
pub const Reorderable = ReorderWidget.Reorderable;
pub const ButtonWidget = widgets.ButtonWidget;
pub const ContextWidget = widgets.ContextWidget;
pub const DockingWidget = widgets.DockingWidget;
pub const DropdownWidget = widgets.DropdownWidget;
pub const FloatingWindowWidget = widgets.FloatingWindowWidget;
pub const OsWindowWidget = widgets.OsWindowWidget;
pub const FloatingWidget = widgets.FloatingWidget;
pub const FloatingTooltipWidget = widgets.FloatingTooltipWidget;
pub const FloatingMenuWidget = widgets.FloatingMenuWidget;
pub const FocusGroupWidget = widgets.FocusGroupWidget;
pub const IconWidget = widgets.IconWidget;
pub const LabelWidget = widgets.LabelWidget;
pub const MenuWidget = widgets.MenuWidget;
pub const MenuItemWidget = widgets.MenuItemWidget;
pub const OverlayWidget = widgets.OverlayWidget;
pub const PanedWidget = widgets.PanedWidget;
pub const PlotWidget = widgets.PlotWidget;
pub const ScaleWidget = widgets.ScaleWidget;
pub const ScrollAreaWidget = widgets.ScrollAreaWidget;
pub const ScrollBarWidget = widgets.ScrollBarWidget;
pub const ScrollContainerWidget = widgets.ScrollContainerWidget;
pub const SuggestionWidget = widgets.SuggestionWidget;
pub const TabsWidget = widgets.TabsWidget;
pub const TextEntryWidget = widgets.TextEntryWidget;
pub const TextLayoutWidget = widgets.TextLayoutWidget;
pub const TreeWidget = widgets.TreeWidget;
pub const VirtualParentWidget = widgets.VirtualParentWidget;
pub const GridWidget = widgets.GridWidget;
pub const struct_ui = @import("struct_ui.zig");
pub const enums = @import("enums.zig");
pub const easing = @import("easing.zig");
pub const testing = @import("testing.zig");
pub const TrackingAutoHashMap = @import("tracking_hash_map.zig").TrackingAutoHashMap;
pub const PNGEncoder = @import("PNGEncoder.zig");
pub const JPGEncoder = @import("JPGEncoder.zig");

pub const Dialogs = @import("Dialogs.zig");
pub const Dialog = Dialogs.Dialog;
/// Toasts are just specialized dialogs
pub const Toast = Dialog;

/// Accessibility
pub const accesskit_enabled = @import("build_options").accesskit != .off and backend.kind != .testing and backend.kind != .web;
pub const AccessKit = @import("AccessKit.zig");

// When linking to accesskit for non-msvc builds, the _fltuser symbol is
// undefined. Zig only defines this symbol for abi = .mscv and abi = .none,
// which makes gnu and musl builds break.  Until we can build and link the
// accesskit c library with zig, we need this work-around as both the msvc and
// mingw builds of accesskit reference this symbol.
comptime {
    if (accesskit_enabled and builtin.os.tag == .windows and builtin.cpu.arch.isX86()) {
        @export(&_fltused, .{ .name = "_fltused", .linkage = .weak });
    }
}
var _fltused: c_int = 1;

pub const Texture = @import("Texture.zig");
pub const TextureTarget = Texture.Target;
/// Source data for `image()` and `imageSize()`.
pub const ImageSource = Texture.ImageSource;
pub const imageSize = Texture.ImageSource.size;
pub const textureCreate = Texture.create;
pub const textureUpdate = Texture.update;
pub const textureUpdateSubRect = Texture.updateSubRect;
pub const textureCreateTarget = Texture.Target.create;
pub const textureReadTarget = Texture.readTarget;
pub const textureFromTarget = Texture.fromTarget;
pub const textureDestroyLater = Texture.destroyLater;

/// Gets a texture from the internal texture cache. If a texture
/// isn't used for one frame it gets removed from the cache and
/// destroyed.
///
/// If you want to lazily create a texture, you could do:
/// ```zig
/// const texture = dvui.textureGetCached(key) orelse blk: {
///     const texture = ...; // Create your texture here
///     dvui.textureAddToCache(key, texture);
///     break :blk texture;
/// }
/// ```
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn textureGetCached(key: Texture.Cache.Key) ?Texture {
    if (currentWindow().texture_cache.get(key)) |t| {
        if (t.lost()) return null;

        return t;
    }

    return null;
}

/// See `Texture.Cache.add`
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn textureAddToCache(key: Texture.Cache.Key, texture: Texture) void {
    currentWindow().texture_cache.add(currentWindow().gpa, key, texture) catch |err| {
        dvui.logError(@src(), err, "Could not add texture with key {x} to cache", .{key});
        return;
    };
}

/// See `Texture.Cache.invalidate`
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn textureInvalidateCache(key: Texture.Cache.Key) void {
    currentWindow().texture_cache.invalidate(currentWindow().gpa, key) catch |err| {
        dvui.logError(@src(), err, "Could not invalidate texture with key {x}", .{key});
        return;
    };
}

/// Retain this texture key.
///
/// While retained dvui will not free its texture.  To free it you must call
/// either `textureRelease` or `retainClear`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn textureRetain(key: Texture.Cache.Key) void {
    currentWindow().texture_cache.retain(currentWindow().gpa, key, .zero) catch |err| {
        dvui.logError(@src(), err, "Could not retain texture with key {x}", .{key});
        return;
    };
}

/// Release this texture key.  dvui will free its texture normally.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn textureRelease(key: Texture.Cache.Key) void {
    currentWindow().texture_cache.retain(currentWindow().gpa, key, null) catch |err| {
        dvui.logError(@src(), err, "Could not retain texture with key {x}", .{key});
        return;
    };
}

/// Set retain token for this texture key.  null means remove retain token.
///
/// While a texture key has retain dvui will not free its texture.  To free it
/// you must call either this with null, or `retainClear`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn textureRetainToken(key: Texture.Cache.Key, retain_token: ?data.Token) void {
    currentWindow().texture_cache.retain(currentWindow().gpa, key, retain_token) catch |err| {
        dvui.logError(@src(), err, "Could not retain texture with key {x}", .{key});
        return;
    };
}

/// Clear retain for all textures and values with this retain token.
///
/// Use to clear related values/textures, maybe from a value's deinitfunction.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn releaseAllToken(token: data.Token) void {
    const w = dvui.currentWindow();
    w.texture_cache.retainClear(token);
    w.data_store.retainClear(token);
}

pub const Dragging = @import("Dragging.zig");
/// See `Dragging.preStart`
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dragPreStart(b: dvui.enums.Button, p: Point.Physical, options: Dragging.StartOptions) void {
    currentWindow().dragging.preStart(b, p, options);
}
/// See `Dragging.start`
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dragStart(b: dvui.enums.Button, p: Point.Physical, options: Dragging.StartOptions) void {
    currentWindow().dragging.start(b, p, options);
}
/// Get offset previously given to `dragPreStart` or `dragStart`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dragOffset(b: dvui.enums.Button) Point.Physical {
    return currentWindow().dragging.slot(b).offset;
}
/// Get rect from mouse position using offset and size previously given to
/// `dragPreStart` or `dragStart`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dragRect(b: dvui.enums.Button) Rect.Physical {
    return currentWindow().dragging.getRect(b);
}
/// See `Dragging.get`
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dragging(me: Event.Mouse, name: ?[]const u8) ?Point.Physical {
    return currentWindow().dragging.get(me.button, me.p, .{ .name = name, .window_natural_scale = currentWindow().natural_scale });
}
/// True if `dragging` and `dragStart` (or `dragPreStart`) was the given name.
///
/// Use to know when a cross-widget drag is in progress.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dragName(name: ?[]const u8) bool {
    return currentWindow().dragging.matchName(name);
}
/// Stop any mouse drag.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dragEnd(b: dvui.enums.Button) void {
    currentWindow().dragging.end(b);
}

pub const render = @import("render.zig");
pub const render_tvg = @import("render_tvg.zig");
pub const RenderCommand = render.RenderCommand;
pub const RenderTarget = render.Target;
pub const renderTarget = render.Target.setAsCurrent;
pub const renderTargetReset = render.Target.reset;
pub const renderTriangles = render.renderTriangles;
pub const renderTextOptions = render.TextOptions;
pub const renderText = render.renderText;
pub const RenderTextureOptions = render.TextureOptions;
pub const renderTexture = render.renderTexture;
pub const renderIcon = render.renderIcon;
pub const renderImage = render.renderImage;
pub const Ninepatch = render.Ninepatch;
pub const RenderNinepatchOptions = render.NinepatchOptions;
pub const renderNinepatch = render.renderNinepatch;

pub const layout = @import("layout.zig");
pub const BasicLayout = layout.BasicLayout;
pub const Alignment = layout.Alignment;
pub const PlaceOnScreenAvoid = layout.PlaceOnScreenAvoid;
pub const placeOnScreen = layout.placeOnScreen;

pub const Data = @import("Data.zig");

pub const native_dialogs = @import("native_dialogs.zig");
pub const dialogWasmFileOpen = native_dialogs.Wasm.open;
pub const wasmFileUploaded = native_dialogs.Wasm.uploaded;
pub const dialogWasmFileOpenMultiple = native_dialogs.Wasm.openMultiple;
pub const wasmFileUploadedMultiple = native_dialogs.Wasm.uploadedMultiple;
pub const dialogNativeFileOpen = native_dialogs.Native.open;
pub const dialogNativeFileOpenMultiple = native_dialogs.Native.openMultiple;
pub const dialogNativeFileSave = native_dialogs.Native.save;
pub const dialogNativeFolderSelect = native_dialogs.Native.folderSelect;

pub const useLibc = @import("default_options").libc;
pub const useFreeType = @import("default_options").freetype;
pub const useTinyFileDialogs = @import("default_options").tiny_file_dialogs;
pub const useTreeSitter = @import("default_options").tree_sitter;

/// The amount of logical pixels to scroll per "tick" of the scroll wheel.
/// This variable is provided in case you need a quick fix.  If you need to
/// adjust this, please file an issue.
pub var scroll_speed: f32 = if (builtin.os.tag.isDarwin()) 40 else 80;

/// When this is true, `animation` overwrites end_time so animations expire next frame.
/// Timers are not affected.
pub var reduce_motion: bool = false;

/// Used as a default maximum in various places:
/// * Options.max_size_content
/// * Font.textSizeEx max_width
///
/// This is a compromise between desires:
/// * gives a decent range
/// * is a normal number (not nan/inf) that works in normal math
/// * can still have some extra added to it (like padding)
/// * float precision in this range (0.125) is small enough so integer stuff still works
///
/// If positions/sizes are getting into this range, then likely something is going wrong.
pub const max_float_safe: f32 = 2_000_000; // 2000000 and 2e6 for searchability

pub const c = @import("dvui-c");

pub var ft2lib: if (useFreeType) c.FT_Library else void = undefined;

pub const Error = std.mem.Allocator.Error || StbImageError || TvgError || FontError;
pub const TvgError = error{tvgError};
pub const StbImageError = error{stbImageError};
pub const FontError = Font.Error;

pub const log = std.log.scoped(.dvui);
const dvui = @This();

/// A generic id created by hashing `std.builting.SourceLocation`'s (from `@src()`)
pub const Id = enum(u64) {
    zero = 0,
    // This may not work in future and is illegal behaviour / arch specific to compare to undefined.
    undef = 0xAAAAAAAAAAAAAAAA,
    _,

    /// Make a unique id from `src` and `id_extra`, possibly starting with start
    /// (usually a parent widget id).  This is how the initial parent widget id is
    /// created, and also toasts and dialogs from other threads.
    ///
    /// See `Widget.extendId` which calls this with the widget id as start.
    ///
    /// ```zig
    /// dvui.parentGet().extendId(@src(), id_extra)
    /// ```
    /// is how new widgets get their id, and can be used to make a unique id without
    /// making a widget.
    pub fn extendId(start: ?Id, src: std.builtin.SourceLocation, id_extra: usize) Id {
        var hash = Hasher.init(if (start) |s| s.asU64() else 0);
        hash.update(std.mem.asBytes(&src.module.ptr));
        hash.update(std.mem.asBytes(&src.file.ptr));
        hash.update(std.mem.asBytes(&src.line));
        hash.update(std.mem.asBytes(&src.column));
        hash.update(std.mem.asBytes(&id_extra));
        return @fromBackingInt(@intCast(hash.final()));
    }

    /// Make a new id by combining id with a name, commonly a string key like `"value"`.
    /// This is how dvui tracks things in `dataGet`/`dataSet`, `animation`, and `timer`.
    pub fn update(id: Id, name: []const u8) Id {
        var h = Hasher.init(id.asU64());
        h.update(name);
        return @fromBackingInt(@intCast(h.final()));
    }

    pub fn asU64(self: Id) u64 {
        return @backingInt(self);
    }

    /// ALWAYS prefer using `asU64` unless a `usize` is required as it could
    /// loose precision and uniqueness on non-64bit platforms (like wasm32).
    ///
    /// Using an `Id` as `Options.id_extra` would be a valid use of this function
    pub fn asUsize(self: Id) usize {
        // usize might be u32 (like on wasm32)
        return @truncate(@backingInt(self));
    }

    pub fn format(self: *const Id, writer: *std.Io.Writer) !void {
        try writer.print("{x}", .{self.asU64()});
    }
};

/// Current `Window` (i.e. the one that widgets will be added to).
/// Managed by `Window.begin` / `Window.end`
pub var current_window: ?*Window = null;

/// Global Io used by dvui functions, set by the backend when it is initialized.
pub var io: Io = undefined;

/// Global debug struct.
pub var debug: dvui.Debug = .{};

/// Get the current `dvui.Window` which corresponds to the OS window we are
/// currently adding widgets to.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn currentWindow() *Window {
    return current_window orelse @panic("current_window was null, most dvui functions must be between Window.begin/end");
}

/// Guess which type of pointing device is being used (touchpad vs. mouse).
/// Meaningful after a mouse wheel event when backends pass mouse type to
/// `Window.addEventMouseWheel`.
///
/// Some backends can detect a switch between touchpad and mouse instantly,
/// others require a 1 second gap.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn mouseType() enums.MouseType {
    return currentWindow().mouse_type;
}

/// Allocates space for a widget to the alloc stack, or the arena
/// if the stack overflows.
///
/// The caller is responsible for ensuring that the widget calls
/// `dvui.widgetFree` in it's `deinit`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn widgetAlloc(comptime T: type) *T {
    return dvui.currentWindow()._widget_stack.create(T);
}

/// Pops a widget off the alloc stack, if it was allocated there.
///
/// This should always be called in `deinit` to ensure the widget
/// is popped.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn widgetFree(ptr: anytype) void {
    dvui.currentWindow()._widget_stack.destroy(ptr);
}

/// Returns whether the widget was created with widgetAlloc.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn widgetIsAllocated(ptr: anytype) bool {
    return dvui.currentWindow()._widget_stack.created(ptr);
}

pub const FormatErrorTrace = struct {
    error_trace: ?*const std.builtin.StackTrace,
    terminal_mode: Io.Terminal.Mode = .no_color,

    pub fn format(fet: FormatErrorTrace, writer: *std.Io.Writer) std.Io.Writer.Error!void {
        if (fet.error_trace) |ert| {
            try writer.writeByte('\n');
            try std.debug.writeErrorReturnTrace(ert, .{ .writer = writer, .mode = fet.terminal_mode });
        } else {
            try writer.writeAll("null");
        }
    }
};

pub fn logError(src: std.builtin.SourceLocation, err: anyerror, comptime fmt: []const u8, args: anytype) void {
    @branchHint(.cold);
    const stack_trace_frame_count = @import("build_options").log_stack_trace orelse if (builtin.mode == .debug) 12 else 0;
    const stack_trace_enabled = if (builtin.cpu.arch.isWasm()) false else stack_trace_frame_count > 0;
    const err_trace_enabled = if (@import("build_options").log_error_trace) |enabled| enabled else stack_trace_enabled;

    const error_trace_fmt, const err_trace_arg = if (err_trace_enabled)
        .{ "\nError trace: {f}", FormatErrorTrace{ .error_trace = @errorReturnTrace(), .terminal_mode = std.log.terminalMode() } }
    else
        .{ "{s}", "" }; // Keep arg count the same

    const stack_trace_fmt, const trace_arg = blk: {
        if (stack_trace_enabled) {
            var addresses: [stack_trace_frame_count]usize = @splat(0);
            const stack_trace = std.debug.captureCurrentStackTrace(.{}, &addresses);

            break :blk .{ "\nStack trace: {f}", std.debug.FormatStackTrace{ .stack_trace = stack_trace, .terminal_mode = std.log.terminalMode() } };
        } else {
            break :blk .{ "{s}", "" }; // Needed to keep the arg count the sames
        }
    };

    const combined_args = .{ src.file, src.line, src.column, src.fn_name, @errorName(err) } ++ args ++ .{ err_trace_arg, trace_arg };
    log.err("{s}:{d}:{d}: {s} got {s}: " ++ fmt ++ error_trace_fmt ++ stack_trace_fmt, combined_args);
}

/// Get the active theme.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn themeGet() Theme {
    return currentWindow().theme;
}

/// Set the active theme.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn themeSet(theme: Theme) void {
    currentWindow().themeSet(theme);
}

/// Toggle showing the debug window (run during `Window.end`).
pub fn toggleDebugWindow() void {
    dvui.debug.open = !dvui.debug.open;
}

pub const TagData = struct {
    id: Id,
    rect: Rect.Physical,
    visible: bool,
};

pub fn tag(name: []const u8, tdata: TagData) void {
    var cw = currentWindow();

    if (cw.tags.map.getPtr(name)) |old_data| {
        if (old_data.used) {
            dvui.log.err("duplicate tag name \"{s}\" id {x} (highlighted in red); you may need to pass .{{.id_extra=<loop index>}} as widget options (see https://github.com/david-vanderson/dvui/blob/master/readme-implementation.md#widget-ids )\n", .{ name, tdata.id });
            dvui.Debug.errorOutline(tdata.rect);
        }

        old_data.*.inner = tdata;
        old_data.used = true;
        return;
    }

    //std.debug.print("tag dupe {s}\n", .{name});
    const name_copy = cw.gpa.dupe(u8, name) catch |err| {
        dvui.log.err("tag() got {any} for name {s}\n", .{ err, name });
        return;
    };

    cw.tags.put(cw.gpa, name_copy, tdata) catch |err| {
        dvui.log.err("tag() \"{s}\" got {any} for id {x}\n", .{ name, err, tdata.id });
        cw.gpa.free(name_copy);
    };
}

pub fn tagGet(name: []const u8) ?TagData {
    return currentWindow().tags.get(name);
}

/// Nanosecond timestamp for this frame.
///
/// Updated during `Window.begin`.  Will not go backwards.  Good for
/// performance timing.
///
/// If you need to time a UI thing, consider `secondsSinceLastFrame`, as that
/// will report a reasonable value even if the clock goes wrong and
/// `frameTimeNS` stops advancing.
///
/// For wall-clock time, see `realTime`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn frameTimeNS() i128 {
    return currentWindow().frame_time_ns;
}

/// Nanosecond system clock timestamp. Might go backward or jump.
///
/// Use this for stuff like displaying the time to the user, or log timestamps.
/// For UI timing use `secondsSinceLastFrame`, for performance use `frameTimeNS`.
///
/// Only valid between `Window.begin`and `Window.end`, but you can call
/// Window.realTime() directly.
pub fn realTime() i128 {
    return currentWindow().realTime();
}

/// Add font to be referenced later by name.
///
/// ttf_bytes are the bytes of the ttf file
///
/// If ttf_bytes_allocator is not null, it will be used to free `ttf_bytes` in
/// `Window.deinit`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn addFont(name: []const u8, ttf_bytes: []const u8, ttf_bytes_allocator: ?std.mem.Allocator) (std.mem.Allocator.Error || FontError)!void {
    try currentWindow().addFont(name, ttf_bytes, ttf_bytes_allocator);
}

/// Get or load the underlying font at an integer size <= font.size (guaranteed
/// to have a minimum pixel size of 1)
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn fontCacheGet(font: Font) std.mem.Allocator.Error!*Font.Cache.Entry {
    const cw = currentWindow();
    return cw.fonts.getOrCreate(cw.gpa, font);
}

/// Takes in svg bytes and returns a tvg bytes that can be used
/// with `icon` or `iconTexture`
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn svgToTvg(allocator: std.mem.Allocator, svg_bytes: []const u8) (std.mem.Allocator.Error || TvgError)![]const u8 {
    return tvg.tvg_from_svg(allocator, svg_bytes, .{}) catch |err| switch (err) {
        error.OutOfMemory => |e| return e,
        else => {
            log.debug("svgToTvg returned {any}", .{err});
            return TvgError.tvgError;
        },
    };
}

/// Get the width of an icon at a specified height.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn iconWidth(name: []const u8, tvg_bytes: []const u8, height: f32) TvgError!f32 {
    if (height == 0) return 0.0;
    var stream: std.Io.Reader = .fixed(tvg_bytes);
    var parser = tvg.tvg.parse(currentWindow().arena(), &stream) catch |err| {
        log.warn("iconWidth Tinyvg error {any} parsing icon {s}\n", .{ err, name });
        return TvgError.tvgError;
    };
    defer parser.deinit();

    return height * @as(f32, @floatFromInt(parser.header.width)) / @as(f32, @floatFromInt(parser.header.height));
}
pub const IconRenderOptions = struct {
    /// if null uses original fill colors, use .transparent to disable fill.
    /// Flat color, or a gradient drawn across the icon's bounding box.
    fill_color: ?ColorOrGradient = .white,
    /// if null uses original stroke width
    stroke_width: ?f32 = null,
    /// if null uses original stroke colors. Flat color, or a gradient drawn
    /// across the icon's bounding box.
    stroke_color: ?ColorOrGradient = .white,

    // note: IconWidget tests against default values
};

/// Id of the currently focused subwindow.  Used by `FloatingMenuWidget` to
/// detect when to stop showing.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusedSubwindowId() Id {
    return currentWindow().subwindows.focused_id;
}

/// Focus a subwindow.
///
/// If you are doing this in response to an `Event`, you can pass that `Event`'s
/// "num" to change the focus of any further `Event`s in the list.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusSubwindow(subwindow_id: ?Id, event_num: ?u16) void {
    currentWindow().focusSubwindow(subwindow_id, event_num);
}

/// Raise a subwindow to the top of the stack.
///
/// Any subwindows directly above it with "stay_above_parent_window" set will also be moved to stay above it.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn raiseSubwindow(subwindow_id: Id) void {
    const cw = currentWindow();
    cw.subwindows.raise(subwindow_id) catch |err| {
        logError(@src(), err, "subwindow id {x}", .{subwindow_id});
    };
}

/// Focus a widget in the given subwindow (if null, the current subwindow).
///
/// To focus a widget in a different subwindow (like from a menu), you must
/// have both the widget id and the subwindow id that widget is in.  See
/// `subwindowCurrentId()`.
///
/// If you are doing this in response to an `Event`, you can pass that `Event`'s
/// num to change the focus of any further `Event`s in the list.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusWidget(id: ?Id, subwindow_id: ?Id, event_num: ?u16) void {
    currentWindow().focusWidget(id, subwindow_id, event_num);
}

/// `True` if the focus was last moved by the keyboard. `False` after a click or touch.
/// Widgets only draw their focus ring while this is true. A widget that draws its own
/// focus ring should check this function.
///
/// Text entry widgets are the exception and draw their focus ring no matter
/// how they were focused.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusVisible() bool {
    return currentWindow().focus_by_keyboard;
}

/// Shows or hides the focus ring of the focused widget.
/// It stays that way until the focus moves again or a pointer is pressed.
/// Does not move the focus.
///
/// Use it when your program moves the focus in response to a key, but in a
/// later frame than the key's, where `focusWidget` is given no event.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusVisibleSet(visible: bool) void {
    currentWindow().focus_by_keyboard = visible;
}

test "the ring of the focus is drawn after a key, not after a click" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();

    const Temp = struct {
        fn frame() !dvui.App.Result {
            _ = dvui.button(@src(), "first", .{}, .{ .tag = "first" });
            _ = dvui.button(@src(), "second", .{}, .{ .tag = "second" });
            var te = dvui.textEntry(@src(), .{}, .{ .tag = "field" });
            te.deinit();
            return .ok;
        }
        /// The triangles of the last frame, with the mouse away from every widget.
        fn triangles() !u32 {
            const r = windowRectPixels();
            _ = try currentWindow().addEventMouseMotion(.{ .pt = .{ .x = r.w - 10, .y = r.h - 10 } });
            try dvui.testing.settle(frame);
            return currentWindow().renderStats().triangles;
        }
        fn clickOn(tag_name: []const u8) !void {
            try dvui.testing.moveTo(tag_name);
            try dvui.testing.click(.left);
            try dvui.testing.settle(frame);
        }
    };

    try dvui.testing.settle(Temp.frame);
    const none = try Temp.triangles();

    // a click gives the focus and no ring
    try Temp.clickOn("first");
    try dvui.testing.expectFocused("first");
    try std.testing.expect(!focusVisible());
    try std.testing.expectEqual(none, try Temp.triangles());

    // Tab moves it and shows the ring
    try dvui.testing.pressKey(.tab, .none);
    try dvui.testing.settle(Temp.frame);
    try dvui.testing.expectFocused("second");
    try std.testing.expect(focusVisible());
    const ring = try Temp.triangles();
    try std.testing.expect(ring > none);

    // a modifier alone is no key that moves the focus
    try Temp.clickOn("first");
    _ = try currentWindow().addEventKey(.{ .code = .left_shift, .mod = .lshift, .action = .down });
    focusWidget((try dvui.testing.tagGet("second")).id, null, null);
    try dvui.testing.settle(Temp.frame);
    try std.testing.expect(!focusVisible());

    // a move by the program after a key shows it, and the program can hide and show it
    try dvui.testing.pressKey(.a, .none);
    focusWidget((try dvui.testing.tagGet("first")).id, null, null);
    try std.testing.expect(focusVisible());
    focusVisibleSet(false);
    try std.testing.expectEqual(none, try Temp.triangles());
    focusVisibleSet(true);
    try std.testing.expectEqual(ring, try Temp.triangles());

    // a press of the pointer hides it
    try dvui.testing.click(.left);
    try std.testing.expect(!focusVisible());
    try dvui.testing.settle(Temp.frame);

    // a text entry shows its ring however it got the focus
    try Temp.clickOn("field");
    try dvui.testing.expectFocused("field");
    try std.testing.expect(!focusVisible());
    const field_clicked = try Temp.triangles();
    focusVisibleSet(true);
    try std.testing.expectEqual(field_clicked, try Temp.triangles());

    // and it is a ring: the field without the focus draws less
    try Temp.clickOn("first");
    try std.testing.expect(field_clicked > try Temp.triangles());
}

/// Id of the focused widget (if any) in the focused subwindow.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusedWidgetId() ?Id {
    const cw = currentWindow();
    const sw = cw.subwindows.focused() orelse return null;
    return sw.focused_widget_id;
}

/// Physical border rect of the focused widget of the focused subwindow, as it
/// was when that widget last registered: this frame where it registered
/// already, else the frame before.  Null where no widget has the focus, or
/// where the focused widget has not registered since it got it.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusedWidgetRect() ?Rect.Physical {
    const fid = focusedWidgetId() orelse return null;
    const fr = currentWindow().focused_widget_rect orelse return null;
    return if (fr.id == fid) fr.rect else null;
}

/// Id of the focused widget (if any) in the current subwindow.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusedWidgetIdInCurrentSubwindow() ?Id {
    const cw = currentWindow();
    const sw = cw.subwindows.current() orelse blk: {
        log.warn("failed to find the focused subwindow, using base window\n", .{});
        break :blk &cw.subwindows.stack.items[0];
    };
    return sw.focused_widget_id;
}

/// Last widget id we saw this frame that was the focused widget.
///
/// Pass result to `lastFocusedIdInFrameSince` to know if any widget was focused
/// between the two calls.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn lastFocusedIdInFrame() Id {
    return currentWindow().last_focused_id_this_frame;
}

/// Pass result from `lastFocusedIdInFrame`.  Returns the id of a widget that
/// was focused between the two calls, if any.
///
/// If so, this means one of:
/// * a widget had focus when it called `WidgetData.register`
/// * `focusWidget` with the id of the last widget to call `WidgetData.register`
/// * `focusWidget` with the id of a widget in the parent chain
///
/// If return is non null, can pass to `eventMatch` .focus_id to match key
/// events the focused widget got but didn't handle.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn lastFocusedIdInFrameSince(prev: Id) ?Id {
    const last_focused_id = lastFocusedIdInFrame();
    if (prev != last_focused_id) {
        return last_focused_id;
    } else {
        return null;
    }
}

/// Last widget id we saw in the current subwindow that was focused.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn lastFocusedIdInSubwindow() Id {
    return currentWindow().last_focused_id_in_subwindow;
}

/// Set cursor the app should use if not already set this frame.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn cursorSet(cursor: enums.Cursor) void {
    const cw = currentWindow();
    if (cw.cursor_requested == null) {
        cw.cursor_requested = cursor;
    }
}

/// Called by floating widgets to participate in subwindow stacking - the order
/// in which multiple subwindows are drawn and which subwindow mouse events are
/// tagged with.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn subwindowAdd(id: Id, rect: Rect, rect_pixels: Rect.Physical, modal: bool, stay_above_parent_window: ?Id, mouse_events: bool) void {
    const cw = currentWindow();
    cw.subwindows.add(cw.gpa, id, rect, rect_pixels, modal, stay_above_parent_window, mouse_events) catch |err| {
        logError(@src(), err, "Could not insert {f} {f} into subwindow list, events in this or other subwindows might not work properly", .{ id, rect_pixels });
    };
}

pub const subwindowCurrentSetReturn = struct {
    id: Id,
    rect: Rect.Natural,
};

/// Used by floating windows (subwindows) to install themselves as the current
/// subwindow (the subwindow that widgets run now will be in).
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn subwindowCurrentSet(id: Id, rect: ?Rect.Natural) subwindowCurrentSetReturn {
    const cw = currentWindow();
    const prev_id, const prev_rect = cw.subwindows.setCurrent(id, rect);
    return .{ .id = prev_id, .rect = prev_rect };
}

/// Id of current subwindow (the one widgets run now will be in).
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn subwindowCurrentId() Id {
    const cw = currentWindow();
    return cw.subwindows.current_id;
}

/// The difference between the final mouse position this frame and last frame.
/// Use `mouseTotalMotion().nonZero()` to detect if any mouse motion has occurred.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn mouseTotalMotion() Point.Physical {
    const cw = currentWindow();
    return .diff(cw.mouse_pt, cw.mouse_pt_prev);
}

/// Used to track which widget holds mouse capture.
pub const CaptureMouse = struct {
    /// widget ID
    id: Id,
    /// physical pixels (aka capture zone)
    rect: Rect.Physical,
    /// subwindow id the widget with capture is in
    subwindow_id: Id,
};

/// Capture the mouse for this widget's data.
/// (i.e. `eventMatch` return true for this widget and false for all others)
/// and capture is explicitly released when passing `null`.
///
/// Capture is per pointer: the mouse and each touch finger have their own.
/// `event_num` picks the pointer (the button of that event).  When it names no
/// mouse event, capturing uses the most recent pointer and releasing (`null`)
/// releases every pointer.
///
/// Tracks the widget's id / subwindow / rect, so that `.position` mouse events can still
/// be presented to widgets who's rect overlap with the widget holding the capture.
/// (which is what you would expect for e.g. background highlight)
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn captureMouse(wd: ?*const WidgetData, event_num: u16) void {
    const cm = if (wd) |wdata| CaptureMouse{
        .id = wdata.id,
        .rect = wdata.borderRectScale().r,
        .subwindow_id = subwindowCurrentId(),
    } else null;

    const cw = currentWindow();
    const pointer: ?enums.Button = for (cw.events.items) |e| {
        if (e.num == event_num and e.evt == .mouse) break if (e.evt.mouse.action == .position) cw.pointer_last else e.evt.mouse.button;
    } else null;
    captureMouseCustom(cm, event_num, pointer);
}

/// In most cases, use `captureMouse` but if you want to customize the
/// "capture zone" or pointer you can use this instead.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn captureMouseCustom(cm: ?CaptureMouse, event_num: u16, pointer: ?enums.Button) void {
    const cw = currentWindow();
    if (cm) |capture| {
        // log.debug("Mouse capture (event {d}): {any}", .{ event_num, cm });
        const b = pointer orelse cw.pointer_last;
        cw.captures[b.finger()] = capture;
        cw.captured_last_frame[b.finger()] = true;
        cw.captureEvents(event_num, capture.id, b);
        if (dvui.debug.logEvents(null)) log.debug("Capture {x} {s}", .{ capture.id, @tagName(b) });
    } else if (pointer) |b| {
        cw.captures[b.finger()] = null;
        cw.captureEvents(event_num, null, b);
        if (dvui.debug.logEvents(null)) log.debug("Capture null {s}", .{@tagName(b)});
    } else {
        // Unmark all following mouse events
        cw.captures = @splat(null);
        for (0..cw.captures.len) |i| {
            cw.captureEvents(event_num, null, if (i == 0) .left else @fromBackingInt(@intCast(@backingInt(dvui.enums.Button.touch0) + i - 1)));
        }
        if (dvui.debug.logEvents(null)) log.debug("Capture null all", .{});
        // log.debug("Mouse uncapture (event {d}): {?any}", .{ event_num, cw.capture });
        // for (dvui.events()) |*e| {
        //     if (e.evt == .mouse) {
        //         log.debug("{s}: widget {?x}", .{ @tagName(e.evt.mouse.action), e.target_widgetId });
        //     }
        // }
    }
}
/// If the widget ID passed has mouse capture, this maintains that capture for
/// the next frame.  This is usually called for you in `WidgetData.init`.
///
/// This can be called every frame regardless of capture.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn captureMouseMaintain(cm: CaptureMouse) void {
    const cw = currentWindow();
    for (&cw.captures, &cw.captured_last_frame, 0..) |*cap, *seen, f| {
        if (cap.* == null or cap.*.?.id != cm.id) continue;
        // to maintain capture, we must be on or above the
        // top modal window
        var i = cw.subwindows.stack.items.len;
        while (i > 0) : (i -= 1) {
            const sw = &cw.subwindows.stack.items[i - 1];
            if (sw.id == cw.subwindows.current_id) {
                // maintaining capture
                // either our floating window is above the top modal
                // or there are no floating modal windows
                cap.*.?.rect = cm.rect;
                seen.* = true;
                break;
            } else if (sw.modal) {
                // found modal before we found current
                // cancel the capture, and cancel
                // any drag being done
                //
                // mark all events as not captured, we are being interrupted by
                // a modal dialog anyway
                captureMouse(null, 0);
                dragEnd(if (f == 0) .left else @fromBackingInt(@intCast(f - 1 + @backingInt(dvui.enums.Button.touch0))));
                return;
            }
        }
    }
}

/// Test if the passed widget ID currently has mouse capture of any pointer.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn captured(id: Id) bool {
    for (currentWindow().captures) |cap| {
        if (cap != null and cap.?.id == id) return true;
    }
    return false;
}

/// Get the capture for pointer (if null, most recent pointer).
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn captureMouseGet(pointer: ?enums.Button) ?CaptureMouse {
    const cw = currentWindow();
    return cw.captures[(pointer orelse cw.pointer_last).finger()];
}

test "two fingers press two buttons" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();

    const Temp = struct {
        var clicks: [2]u32 = @splat(0);
        fn frame() !dvui.App.Result {
            var row = dvui.box(@src(), .{ .dir = .horizontal }, .{});
            defer row.deinit();
            if (dvui.button(@src(), "a", .{}, .{ .tag = "a" })) clicks[0] += 1;
            if (dvui.button(@src(), "b", .{}, .{ .tag = "b" })) clicks[1] += 1;
            return .ok;
        }
        fn touch(finger: enums.Button, name: []const u8, action: Event.Mouse.Action) !void {
            const cw = dvui.currentWindow();
            const p = dvui.tagGet(name).?.rect.center();
            _ = try cw.addEventPointer(.{ .button = finger, .action = action, .xynorm = .{ .x = p.x / cw.rect_pixels.w, .y = p.y / cw.rect_pixels.h } });
        }
    };

    try dvui.testing.settle(Temp.frame);
    try Temp.touch(.touch0, "a", .press);
    try Temp.touch(.touch1, "b", .press);
    _ = try dvui.testing.step(Temp.frame);
    try std.testing.expect(captured(dvui.tagGet("a").?.id) and captured(dvui.tagGet("b").?.id));
    try Temp.touch(.touch2, "a", .press);
    try Temp.touch(.touch2, "a", .release);
    try Temp.touch(.touch0, "a", .release);
    try Temp.touch(.touch1, "b", .release);
    _ = try dvui.testing.step(Temp.frame);
    try std.testing.expectEqual([2]u32{ 1, 1 }, Temp.clicks);
}

fn captureMouseFor(id: Id) ?CaptureMouse {
    for (currentWindow().captures) |cap| {
        if (cap != null and cap.?.id == id) return cap;
    }
    return null;
}

/// Get current screen rectangle in pixels that drawing is being clipped to.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn clipGet() Rect.Physical {
    return currentWindow().clipRect;
}

/// Intersect the given physical rect with the current clipping rect and set
/// as the new clipping rect.
///
/// Returns the previous clipping rect, use `clipSet` to restore it.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn clip(new: Rect.Physical) Rect.Physical {
    const cw = currentWindow();
    const ret = cw.clipRect;
    clipSet(cw.clipRect.intersect(new));
    return ret;
}

/// Set the current clipping rect to the given physical rect.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn clipSet(r: Rect.Physical) void {
    currentWindow().clipRect = r;
}

/// Multiplies the current alpha value with the passed in multiplier.
/// If `mult` is 0 then it will be completely transparent, 0.5 would be
/// half of the current alpha and so on.
///
/// Returns the previous alpha value, use `alphaSet` to restore it.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn alpha(mult: f32) f32 {
    const cw = currentWindow();
    const ret = cw.alpha;
    alphaSet(cw.alpha * mult);
    return ret;
}

/// Set the current alpha value [0-1] where 1 is fully opaque.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn alphaSet(a: f32) void {
    const cw = currentWindow();
    cw.alpha = std.math.clamp(a, 0, 1);
}

/// Set snap_to_pixels setting.  If true:
/// * fonts are rendered at @floor(font.size)
/// * drawing is generally rounded to the nearest pixel
///
/// Returns the previous setting.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn snapToPixelsSet(snap: bool) bool {
    const cw = currentWindow();
    const old = cw.snap_to_pixels;
    cw.snap_to_pixels = snap;
    return old;
}

/// Get current snap_to_pixels setting.  See `snapToPixelsSet`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn snapToPixels() bool {
    const cw = currentWindow();
    return cw.snap_to_pixels;
}

/// Set kerning setting.  If true:
/// * textSize includes kerning by default
/// * renderText include kerning by default
///
/// Returns the previous setting.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn kerningSet(kern: bool) bool {
    const cw = currentWindow();
    const old = cw.kerning;
    cw.kerning = kern;
    return old;
}

/// Requests another frame to be shown.
///
/// This only matters if you are using dvui to manage the framerate (by calling
/// `Window.waitTime` and using the return value to wait with event
/// interruption - for example `sdl_backend.waitEventTimeout` at the end of each
/// frame).
///
/// src and id are for debugging, which is enabled by calling
/// `Window.debug.logRefresh(true)`.  The debug window has a toggle button for this.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the Window you want to refresh.  In that case dvui will
/// go through the backend because the gui thread might be waiting.
pub fn refresh(win: ?*Window, src: std.builtin.SourceLocation, id: ?Id) void {
    if (win) |w| {
        // we are being called from non gui thread, the gui thread might be
        // sleeping, so need to trigger a wakeup via the backend
        w.refreshBackend(src, id);
    } else if (current_window) |cw| {
        cw.refreshWindow(src, id);
    } else {
        log.err("{s}:{d} refresh current_window was null, pass a *Window as first parameter if calling from other thread or outside window.begin()/end()", .{ src.file, src.line });
    }
}

/// Request clipboard contents be delivered as a text event in a later frame.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn clipboardPasteRequest() void {
    const cw = currentWindow();
    cw.backend.clipboardPasteRequest() catch |err| {
        logError(@src(), err, "clipboardPasteRequest failed", .{});
    };
}

/// Only valid between `Window.begin`and `Window.end`.
pub fn primarySelectionText() []const u8 {
    const cw = currentWindow();
    return cw.backend.primarySelectionText() catch |err| blk: {
        logError(@src(), err, "Could not get primary selection text", .{});
        break :blk "";
    };
}

/// Set the textual content of the system clipboard.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn clipboardTextSet(text: []const u8) void {
    const cw = currentWindow();
    cw.backend.clipboardTextSet(text) catch |err| {
        logError(@src(), err, "Could not set clipboard text '{s}'", .{text});
    };
}

pub const OpenURLOptions = struct {
    url: []const u8,
    new_window: bool = true,
};

/// Ask the system to open the given url.
/// http:// and https:// urls can be opened.
/// returns true if the backend reports the URL was opened.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn openURL(opts: OpenURLOptions) bool {
    const parsed = std.Uri.parse(opts.url) catch return false;
    if (!std.ascii.eqlIgnoreCase(parsed.scheme, "http") and
        !std.ascii.eqlIgnoreCase(parsed.scheme, "https"))
    {
        return false;
    }
    if (parsed.host != null and parsed.host.?.isEmpty()) {
        return false;
    }

    const cw = currentWindow();
    cw.backend.openURL(opts.url, opts.new_window) catch |err| {
        logError(@src(), err, "Could not open url '{s}'", .{opts.url});
        return false;
    };
    return true;
}

test openURL {
    try std.testing.expect(openURL(.{ .url = "notepad.exe" }) == false);
    try std.testing.expect(openURL(.{ .url = "https://" }) == false);
    try std.testing.expect(openURL(.{ .url = "file:///" }) == false);
}

/// Seconds elapsed between last frame and current.  This value can be quite
/// high after a period with no user interaction, but won't be above ~71.5
/// minutes (2^32 micros).
///
/// If the underlying clock goes backwards, this will report a reasonable
/// default value (10ms).
///
/// This is usually the right thing for UI timing.  For performance timing, see
/// `frameTimeNS`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn secondsSinceLastFrame() f32 {
    return currentWindow().secs_since_last_frame;
}

/// Average frames per second over the past 30 frames.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn FPS() f32 {
    return currentWindow().FPS();
}

/// Get the Widget that would be the parent of a new widget.
///
/// ```zig
/// dvui.parentGet().extendId(@src(), id_extra)
/// ```
/// is how new widgets get their id, and can be used to make a unique id without
/// making a widget.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn parentGet() Widget {
    return currentWindow().current_parent;
}

/// Make w the new parent widget.  See `parentGet`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn parentSet(w: Widget) void {
    const cw = currentWindow();
    cw.current_parent = w;
}

/// Make a previous parent widget the current parent.
///
/// Pass the current parent's id.  This is used to detect a coding error where
/// a widget's `.deinit()` was accidentally not called.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn parentReset(id: Id, prev_parent: Widget) void {
    const cw = currentWindow();
    const currentId = cw.current_parent.data().id;
    if (id != currentId) {
        log.err("widget is not closed within its parent. did you forget to call `.deinit()`?", .{});

        var iter = cw.current_parent.data().iterator();

        while (iter.next()) |wd| {
            log.err("  {s}:{d} {s} {x}", .{
                wd.src.file,
                wd.src.line,
                wd.options.name orelse "???",
                wd.id,
            });
            dvui.Debug.errorOutline(wd.rectScale().r);
        }
    }
    cw.current_parent = prev_parent;
}

/// Set if dvui should immediately render, and return the previous setting.
///
/// If false, the render functions defer until `Window.end`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn renderingSet(r: bool) bool {
    const cw = currentWindow();
    const ret = cw.render_target.rendering;
    cw.render_target.rendering = r;
    return ret;
}

/// Get the OS window size in natural pixels.  Physical pixels might be more on
/// a hidpi screen or if the user has content scaling.  See `windowRectPixels`.
///
/// Natural pixels is the unit for subwindow sizing and placement.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn windowRect() Rect.Natural {
    // Window.data().rect is the definition of natural
    return .cast(currentWindow().data().rect);
}

/// Get the OS window size in pixels.  See `windowRect`.
///
/// Pixels is the unit for rendering and user input.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn windowRectPixels() Rect.Physical {
    return currentWindow().rect_pixels;
}

/// Get the Rect and scale factor for the OS window.  The Rect is in pixels,
/// and the scale factor is how many pixels per natural pixel.  See
/// `windowRect`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn windowRectScale() RectScale {
    return currentWindow().rectScale();
}

/// The natural scale is how many pixels per natural pixel.  Useful for
/// converting between user input and subwindow size/position.  See
/// `windowRect`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn windowNaturalScale() f32 {
    return currentWindow().natural_scale;
}

/// True if this is the first frame we've seen this widget id, meaning we don't
/// know its min size yet.  The widget will record its min size in `.deinit()`.
///
/// If a widget is not seen for a frame, its min size will be forgotten and
/// firstFrame will return true the next frame we see it.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn firstFrame(id: Id) bool {
    return minSizeGet(id) == null;
}

/// Get the min size recorded for id from last frame or null if id was not seen
/// last frame.
///
/// Usually you want `minSize` to combine min size from last frame with a min
/// size provided by the user code.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn minSizeGet(id: Id) ?Size {
    return currentWindow().min_sizes.get(id);
}

pub const data = struct {
    pub const Key = enum(u64) {
        _,

        /// Combine a widget id and string.  This is the standard way to store
        /// data associated with a widget.  Different string values allow
        /// storing multiple pieces of data under the same widget id.
        ///
        /// * dvui itself prefixes string with underscore (_)
        /// * 3rd party librares should prefix with the name of the library (mylib_) or dns name (com.example.mylib.)
        pub fn widget(id: dvui.Id, string: []const u8) Key {
            return @fromBackingInt(@intCast(id.update(string).asU64()));
        }

        pub fn U64(int: u64) Key {
            return @fromBackingInt(@intCast(int));
        }
    };

    /// Used with `retainToken` and `textureRetain` to identify a group of
    /// related values that can be released together with `releaseAllToken`.
    pub const Token = enum(u64) {
        zero = 0,
        _,

        pub fn fromId(id: dvui.Id) Token {
            return @fromBackingInt(@intCast(@backingInt(id)));
        }
    };

    /// Keeps data under `key` alive for this frame.
    pub fn touch(win: ?*Window, key: Key) void {
        const w = currentOverrideOrPanic(win);
        _ = w.data_store.storage.getPtr(key);
    }

    pub fn get(win: ?*Window, key: Key, comptime T: type) ?T {
        const w = currentOverrideOrPanic(win);
        return if (w.data_store.getPtr(key, T)) |v| v.* else null;
    }

    pub fn getPtr(win: ?*Window, key: Key, comptime T: type) ?*T {
        const w = currentOverrideOrPanic(win);
        return w.data_store.getPtr(key, T);
    }

    pub fn getSlice(win: ?*Window, key: Key, comptime T: type) ?T {
        const w = currentOverrideOrPanic(win);
        return w.data_store.getSlice(key, T);
    }

    pub fn getDefault(win: ?*Window, key: Key, comptime T: type, default: T) T {
        const w = currentOverrideOrPanic(win);
        if (w.data_store.getPtr(key, T)) |v| return v.* else {
            w.data_store.set(w.gpa, key, default) catch |err| {
                dvui.logError(@src(), err, "data.getDefault key {x}", .{key});
            };
            return default;
        }
    }

    pub fn getPtrDefault(win: ?*Window, key: Key, comptime T: type, default: T) *T {
        const w = currentOverrideOrPanic(win);
        return w.data_store.getPtrDefault(w.gpa, key, T, default) catch |err| {
            dvui.logError(@src(), err, "data.getPtrDefault key {x}", .{key});
            @panic("data.getPtrDefault failed");
        };
    }

    pub fn getSliceDefault(win: ?*Window, key: Key, comptime T: type, default: []const @typeInfo(T).pointer.child) T {
        const w = currentOverrideOrPanic(win);
        return w.data_store.getSliceDefault(w.gpa, key, T, default) catch |err| {
            dvui.logError(@src(), err, "data.getSliceDefault key {x}", .{key});
            @panic("data.getSliceDefault failed");
        };
    }

    pub fn set(win: ?*Window, key: Key, value: anytype) void {
        const w = currentOverrideOrPanic(win);
        w.data_store.set(w.gpa, key, value) catch |err| {
            dvui.logError(@src(), err, "data.set key {x}", .{key});
        };
    }

    pub fn setSlice(win: ?*Window, key: Key, value: anytype) void {
        const w = currentOverrideOrPanic(win);
        (w.data_store.setSlice(w.gpa, key, value)) catch |err| {
            dvui.logError(@src(), err, "data.setSlice key {x}", .{key});
        };
    }

    pub fn setSliceCopies(win: ?*Window, key: Key, value: anytype, num_copies: usize) void {
        const w = currentOverrideOrPanic(win);
        (w.data_store.setSliceCopies(w.gpa, key, value, num_copies)) catch |err| {
            dvui.logError(@src(), err, "data.setSliceCopies key {x}", .{key});
        };
    }

    pub fn retain(win: ?*Window, key: Key) void {
        retainToken(win, key, .zero);
    }

    pub fn release(win: ?*Window, key: Key) void {
        retainToken(win, key, null);
    }

    pub fn retainToken(win: ?*Window, key: Key, token: ?Token) void {
        const w = currentOverrideOrPanic(win);
        w.data_store.retain(w.gpa, key, token) catch |err| {
            dvui.logError(@src(), err, "data.retain key {x}", .{key});
        };
    }

    pub fn deinitFunction(win: ?*Window, key: Key, func: Data.DeinitFunction) void {
        const w = currentOverrideOrPanic(win);
        w.data_store.setDeinitFunction(key, func);
    }

    pub fn remove(win: ?*Window, key: Key) void {
        const w = currentOverrideOrPanic(win);
        w.data_store.remove(w.gpa, key) catch |err| {
            dvui.logError(@src(), err, "data.remove key {x}", .{key});
        };
    }
};

/// DEPRECATED: See `dvui.Id.extendId`
pub const hashSrc = void;
/// DEPRECATED: See `dvui.Id.update`
pub const hashIdKey = void;

// Used for all the data functions
fn currentOverrideOrPanic(win: ?*Window) *Window {
    return win orelse current_window orelse @panic("current_window was null, pass a *Window as first parameter if calling from other thread or outside window.begin()/end()");
}

/// Store value under key (id+name).
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// Stored value with the same key will be overwritten if it has the same size,
/// otherwise the value will be freed at the next call to `Window.end`. This means
/// that if a pointer to the same key was retrieved earlier, the value behind
/// that pointer would be modified.
///
/// If you want to store the contents of a slice, use `dataSetSlice`.
pub fn dataSet(win: ?*Window, id: Id, name: []const u8, value: anytype) void {
    data.set(win, .widget(id, name), value);
}

/// Set a deinit function for value stored under key (id+name).
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// When value for this id/name is about to be freed by dvui, it will first call
/// the passed function.  This is useful for cases where value for a widget
/// allocates memory outside of your control.
pub fn dataSetDeinitFunction(win: ?*Window, id: Id, name: []const u8, func: Data.DeinitFunction) void {
    data.deinitFunction(win, .widget(id, name), func);
}

/// Set retain token for this key (id+name).  null means remove retain token.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// While a key has retain dvui will not free its value.  To free it you
/// must call either this with null, `dataRemove`, or `retainClear`.
pub fn dataRetain(win: ?*Window, id: Id, name: []const u8, token: ?data.Token) void {
    data.retainToken(win, .widget(id, name), token);
}

/// Set value for key (id+name), copying the slice contents. Can be passed a
/// slice or pointer to an array.
///
/// Can be called from any thread.
///
/// Stored value with the same key will be overwritten if it has the same size,
/// otherwise the value will be freed at the next call to `Window.end`. This means
/// that if the slice with the same key was retrieved earlier, the value behind
/// that slice would be modified.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
pub fn dataSetSlice(win: ?*Window, id: Id, name: []const u8, value: anytype) void {
    data.setSlice(win, .widget(id, name), value);
}

/// Same as `dataSetSlice`, but will copy value `num_copies` times all concatenated
/// into a single slice.  Useful to get dvui to allocate a specific number of
/// entries that you want to fill in after.
pub fn dataSetSliceCopies(win: ?*Window, id: Id, name: []const u8, value: anytype, num_copies: usize) void {
    data.setSliceCopies(win, .widget(id, name), value, num_copies);
}

/// Retrieve the value for key (id+name).
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// If you want a pointer to the stored value, use `dataGetPtr`.
///
/// If you want to get the contents of a stored slice, use `dataGetSlice`.
pub fn dataGet(win: ?*Window, id: Id, name: []const u8, comptime T: type) ?T {
    return data.get(win, .widget(id, name), T);
}

/// Retrieve the value for key (id+name).  If no value was stored, store default and then return it.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// If you want a pointer to the stored value, use `dataGetPtrDefault`.
///
/// If you want to get the contents of a stored slice, use `dataGetSlice`.
pub fn dataGetDefault(win: ?*Window, id: Id, name: []const u8, comptime T: type, default: T) T {
    return data.getDefault(win, .widget(id, name), T, default);
}

/// Retrieve a pointer to the value for key (id+name).  If no value was
/// stored, store default and then return a pointer to the stored value.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// Returns a pointer to internal storage, which will be freed after a frame
/// where there is no call to any `dataGet`/`dataSet` functions for this key.
///
/// The pointer will always be valid until the next call to `Window.end`.
///
/// If you want to get the contents of a stored slice, use `dataGetSlice`.
pub fn dataGetPtrDefault(win: ?*Window, id: Id, name: []const u8, comptime T: type, default: T) *T {
    return data.getPtrDefault(win, .widget(id, name), T, default);
}

/// Retrieve a pointer to the value for key (id+name).
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// Returns a pointer to internal storage, which will be freed after a frame
/// where there is no call to any `dataGet`/`dataSet` functions for this key.
///
/// The pointer will always be valid until the next call to `Window.end`.
///
/// If you want to get the contents of a stored slice, use `dataGetSlice`.
pub fn dataGetPtr(win: ?*Window, id: Id, name: []const u8, comptime T: type) ?*T {
    return data.getPtr(win, .widget(id, name), T);
}

/// Retrieve slice contents for key (id+name).
///
/// `dataSetSlice` strips const from the slice type, so always call
/// `dataGetSlice` with a mutable slice type ([]u8, not []const u8).
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// The returned slice points to internal storage, which will be freed after
/// a frame where there is no call to any `dataGet`/`dataSet` functions for this
/// key.
///
/// The slice will always be valid until the next call to `Window.end`.
pub fn dataGetSlice(win: ?*Window, id: Id, name: []const u8, comptime T: type) ?T {
    return data.getSlice(win, .widget(id, name), T);
}

/// Retrieve slice contents for key (id+name).
///
/// If the key doesn't exist yet, store the default slice into internal
/// storage, and then return the internal storage slice.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the value to.
///
/// The returned slice points to internal storage, which will be freed after
/// a frame where there is no call to any `dataGet`/`dataSet` functions for this
/// key.
///
/// The slice will always be valid until the next call to `Window.end`.
pub fn dataGetSliceDefault(win: ?*Window, id: Id, name: []const u8, comptime T: type, default: []const @typeInfo(T).pointer.child) T {
    return data.getSliceDefault(win, .widget(id, name), T, default);
}

/// Remove key (id+name) and associated value (if any).  The value will be freed at next
/// `Window.end`.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the `Window` you want to add the dialog to.
pub fn dataRemove(win: ?*Window, id: Id, name: []const u8) void {
    data.remove(win, .widget(id, name));
}

test "data get/set/remove basic" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();

    dataSet(null, .zero, "data", {});
    try std.testing.expectEqual({}, dataGet(null, .zero, "data", void));

    dataSetSlice(null, .zero, "dataSlice", @as([]const u8, "ab"));
    try std.testing.expectEqualSlices(u8, "ab", dataGetSlice(null, .zero, "dataSlice", []u8).?);
    dataSetSlice(null, .zero, "dataSliceSentinel", "ab");
    try std.testing.expectEqualSlices(u8, "ab", dataGetSlice(null, .zero, "dataSliceSentinel", [:0]u8).?);

    dataSetSliceCopies(null, .zero, "dataSliceCopies", @as([]const u8, "ab"), 2);
    try std.testing.expectEqualSlices(u8, "abab", dataGetSlice(null, .zero, "dataSliceCopies", []u8).?);
    dataSetSliceCopies(null, .zero, "dataSliceCopiesSentinel", &[_:1234]u16{ 1, 2 }, 2);
    try std.testing.expectEqualSlices(u16, &.{ 1, 2, 1, 2 }, dataGetSlice(null, .zero, "dataSliceCopiesSentinel", [:1234]u16).?);

    try std.testing.expectEqual('a', dataGetDefault(null, .zero, "data_default", u8, 'a'));
    try std.testing.expectEqual('a', dataGet(null, .zero, "data_default", u8));
    dataRemove(null, .zero, "data_default");
    try std.testing.expectEqual(null, dataGet(null, .zero, "data_default", u8));
}

/// Return a rect that fits inside avail given the options. avail wins over
/// `min_size`.
pub fn placeIn(avail: Rect, min_size: Size, e: Options.Expand, g: Options.Gravity) Rect {
    var size = min_size;

    // you never get larger than available
    size.w = @min(size.w, avail.w);
    size.h = @min(size.h, avail.h);

    switch (e) {
        .none => {},
        .horizontal => {
            size.w = avail.w;
        },
        .vertical => {
            size.h = avail.h;
        },
        .both => {
            size = avail.size();
        },
        .ratio => {
            if (min_size.w > 0 and min_size.h > 0 and avail.w > 0 and avail.h > 0) {
                const ratio = min_size.w / min_size.h;
                if (min_size.w > avail.w or min_size.h > avail.h) {
                    // contracting
                    const wratio = avail.w / min_size.w;
                    const hratio = avail.h / min_size.h;
                    if (wratio < hratio) {
                        // width is constraint
                        size.w = avail.w;
                        size.h = @min(avail.h, wratio * min_size.h);
                    } else {
                        // height is constraint
                        size.h = avail.h;
                        size.w = @min(avail.w, hratio * min_size.w);
                    }
                } else {
                    // expanding
                    const aratio = (avail.w - size.w) / (avail.h - size.h);
                    if (aratio > ratio) {
                        // height is constraint
                        size.w = @min(avail.w, avail.h * ratio);
                        size.h = avail.h;
                    } else {
                        // width is constraint
                        size.w = avail.w;
                        size.h = @min(avail.h, avail.w / ratio);
                    }
                }
            }
        },
    }

    var r = avail.shrinkToSize(size);
    r.x = avail.x + g.x * (avail.w - r.w);
    r.y = avail.y + g.y * (avail.h - r.h);

    return r;
}

/// Get the slice of `Event`s for this frame.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn events() []Event {
    return currentWindow().events.items;
}

/// Wrapper around `eventMatch` for normal usage.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn eventMatchSimple(e: *Event, wd: *WidgetData) bool {
    return eventMatch(e, .{ .id = wd.id, .r = wd.borderRectScale().r });
}

/// Data for matching events to widgets.  See `eventMatch`.
pub const EventMatchOptions = struct {
    /// Id of widget, used for keyboard focus and mouse capture.
    id: Id,

    /// Additional Id for keyboard focus, use to match children with
    /// `lastFocusedIdInFrame()`.
    focus_id: ?Id = null,

    /// Physical pixel rect used to match pointer events.
    r: Rect.Physical,

    /// During a drag, only match pointer events if this is the dragName.
    drag_name: ?[]const u8 = null,

    /// (Only in Debug) If true, `eventMatch` will log a reason when returning
    /// false.  Useful to understand why you aren't matching some event.
    debug: if (builtin.mode == .debug) bool else void = if (builtin.mode == .debug) false else undefined,
};

/// Should e be processed by a widget with the given id and screen rect?
///
/// This is the core event matching logic and includes keyboard focus and mouse
/// capture.  Call this on each event in `events` to know whether to process.
///
/// If asking whether an existing widget would process an event (if you are
/// wrapping a widget), that widget should have a `matchEvent` which calls this
/// internally but might extend the logic, or use that function to track state
/// (like whether a modifier key is being pressed).
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn eventMatch(e: *Event, opts: EventMatchOptions) bool {
    if (e.handled) {
        if (builtin.mode == .debug and opts.debug) {
            log.debug("eventMatch {f} already handled", .{e});
        }
        return false;
    }

    switch (e.evt) {
        .app => {}, // app events always match
        .window => {
            if (e.target_widgetId) |wid| {
                if (wid != opts.id) {
                    if (builtin.mode == .debug and opts.debug) {
                        log.debug("eventMatch {f} not to this window", .{e});
                    }
                    return false;
                }
            }
        },
        .key, .text => {
            if (e.target_widgetId != opts.id and (opts.focus_id == null or opts.focus_id.? != e.target_widgetId)) {
                // not the focused widget
                if (builtin.mode == .debug and opts.debug) {
                    log.debug("eventMatch {f} focus not to this widget", .{e});
                }
                return false;
            }
        },
        .mouse => |me| {
            var other_capture = false;
            if (e.target_widgetId) |fwid| {
                // this event is during a mouse capture
                if (fwid == opts.id) {
                    // we have capture, we get all capturable mouse events (excludes wheel)
                    return true;
                } else {
                    // someone else has capture
                    other_capture = true;
                }
            }

            const dragSlot = currentWindow().dragging.slot(me.button);
            if (dragSlot.state == .dragging and dragSlot.name != null and (opts.drag_name == null or !std.mem.eql(u8, dragSlot.name.?, opts.drag_name.?))) {
                // a cross-widget drag is happening that we don't know about
                if (builtin.mode == .debug and opts.debug) {
                    log.debug("eventMatch {f} drag_name ({?s}) given but current drag is ({?s})", .{ e, opts.drag_name, dragSlot.name });
                }
                return false;
            }

            if (me.floating_win != subwindowCurrentId()) {
                // floating window is above us
                if (builtin.mode == .debug and opts.debug) {
                    log.debug("eventMatch {f} floating window above", .{e});
                }
                return false;
            }

            if (!opts.r.contains(me.p)) {
                // mouse not in our rect
                if (builtin.mode == .debug and opts.debug) {
                    log.debug("eventMatch {f} not in rect", .{e});
                }
                return false;
            }

            if (!clipGet().contains(me.p)) {
                // mouse not in clip region

                // prevents widgets that are scrolled off a
                // scroll area from processing events
                if (builtin.mode == .debug and opts.debug) {
                    log.debug("eventMatch {f} not in clip", .{e});
                }
                return false;
            }

            if (other_capture) {
                if (captureMouseFor(e.target_widgetId.?)) |capture| {
                    // someone else has capture, but otherwise we would have gotten
                    // this mouse event
                    if (me.action == .position and capture.subwindow_id == subwindowCurrentId() and !capture.rect.intersect(opts.r).empty()) {
                        // we might be trying to highlight a background around the widget with capture:
                        // * we are in the same subwindow
                        // * our rect overlaps with the capture rect
                        return true;
                    }
                }

                if (builtin.mode == .debug and opts.debug) {
                    log.debug("eventMatch {f} captured by other widget", .{e});
                }
                return false;
            }
        },
    }

    return true;
}

pub const ClickOptions = struct {
    /// Is set to true if the cursor is hovering the click rect
    hovered: ?*bool = null,

    /// If not null, this will be set when the cursor is within the click rect
    hover_cursor: ?enums.Cursor = .hand,

    /// The rect in which clicks are checked
    ///
    /// Defaults to the border rect of the `WidgetData`
    rect: ?Rect.Physical = null,

    /// Which mouse buttons to react to.
    buttons: enum { pointer, any } = .pointer,

    /// If a touch event drags on the button, should we keep capture?
    /// - false allows touch scrolling
    /// - true allows dragging the button somewhere (like in TreeWidget)
    touch_drag: bool = false,
};

pub fn clickedEx(wd: *const WidgetData, opts: ClickOptions) ?Event.EventTypes {
    var click_event: ?Event.EventTypes = null;

    const click_rect = opts.rect orelse wd.borderRectScale().r;
    for (dvui.events()) |*e| {
        if (!dvui.eventMatch(e, .{ .id = wd.id, .r = click_rect }))
            continue;

        switch (e.evt) {
            .mouse => |me| {
                if (me.action == .focus) {
                    e.handle(@src(), wd);

                    // focus this widget for events after this one (starting with e.num)
                    dvui.focusWidget(wd.id, null, e.num);
                } else if (me.action == .press and (if (opts.buttons == .pointer) me.button.pointer() else true)) {
                    e.handle(@src(), wd);
                    dvui.captureMouse(wd, e.num);

                    // for touch events, we want to cancel our click if a drag is started
                    dvui.dragPreStart(me.button, me.p, .{});
                } else if (me.action == .release and (if (opts.buttons == .pointer) me.button.pointer() else true)) {
                    // mouse button was released, do we still have mouse capture?
                    if (dvui.captured(wd.id)) {
                        e.handle(@src(), wd);

                        // cancel our capture
                        dvui.captureMouse(null, e.num);
                        dvui.dragEnd(me.button);

                        // if the release was within our border, the click is successful
                        if (click_rect.contains(me.p)) {

                            // if the user interacts successfully with a
                            // widget, it usually means part of the GUI is
                            // changing, so the convention is to call refresh
                            // so the user doesn't have to remember
                            dvui.refresh(null, @src(), wd.id);

                            click_event = .{ .mouse = me };
                        }
                    }
                } else if (me.action == .motion and me.button.touch()) {
                    if (!opts.touch_drag and dvui.captured(wd.id)) {
                        if (dvui.dragging(me, null)) |_| {
                            // touch: if we overcame the drag threshold, then
                            // that means the person probably didn't want to
                            // touch this button, they were trying to scroll
                            dvui.captureMouse(null, e.num);
                            dvui.dragEnd(me.button);
                        }
                    }
                } else if (me.action == .position) {
                    // Usually you don't want to mark .position events as
                    // handled, so that multiple widgets can all do hover
                    // highlighting.

                    // a single .position mouse event is at the end of each
                    // frame, so this means the mouse ended above us
                    if (opts.hover_cursor) |cursor| {
                        dvui.cursorSet(cursor);
                    }
                    if (opts.hovered) |hovered| {
                        hovered.* = true;
                    }
                }
            },
            .key => |ke| {
                if (ke.action == .down and ke.matchBind("activate")) {
                    e.handle(@src(), wd);
                    click_event = .{ .key = ke };
                    dvui.refresh(null, @src(), wd.id);
                }
            },
            else => {},
        }
    }
    return click_event;
}

/// Handles all events needed for clicking behaviour, used by `ButtonWidget`.
pub fn clicked(wd: *const WidgetData, opts: ClickOptions) bool {
    if (clickedEx(wd, opts)) |_| {
        return true;
    }

    return false;
}

/// Animation state - see `animation` and `animationGet`.
///
/// start_time and `end_time` are relative to the current frame time.  At the
/// start of each frame both are reduced by the micros since the last frame.
///
/// An animation will be active thru a frame where its `end_time` is <= 0, and be
/// deleted at the beginning of the next frame.  See `spinner` for an example of
/// how to have a seamless continuous animation.
pub const Animation = struct {
    easing: *const easing.EasingFn = easing.linear,
    start_val: f32 = 0,
    end_val: f32 = 1,
    start_time: i32 = 0,
    end_time: i32,

    /// Get the interpolated value between `start_val` and `end_val`
    ///
    /// For some easing functions, this value can extend above or bellow
    /// `start_val` and `end_val`. If this is an issue, you can choose
    /// a different easing function or use `std.math.clamp`
    pub fn value(a: *const Animation) f32 {
        if (a.start_time >= 0) return a.start_val;
        if (a.done()) return a.end_val;
        const frac = @as(f32, @floatFromInt(-a.start_time)) / @as(f32, @floatFromInt(a.end_time - a.start_time));
        const t = a.easing(std.math.clamp(frac, 0, 1));
        return std.math.lerp(a.start_val, a.end_val, t);
    }

    // return true on the last frame for this animation
    pub fn done(a: *const Animation) bool {
        if (a.end_time <= 0) {
            return true;
        }

        return false;
    }
};

/// Add animation a to key associated with id.  See `Animation`.
///
/// If dvui.reduce_motion is true, overwites end_time so the animation will
/// expire next frame.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn animation(id: Id, key: []const u8, a: Animation) void {
    var cw = currentWindow();
    const h = id.update(key);
    var aa = a;
    if (reduce_motion) aa.end_time = aa.start_time + 1;
    cw.animations.put(cw.gpa, h, aa) catch |err| switch (err) {
        error.OutOfMemory => {
            log.err("animation got {any} for id {x} key {s}\n", .{ err, id, key });
        },
    };
}

/// Retrieve an animation previously added with `animation`.  See `Animation`.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn animationGet(id: Id, key: []const u8) ?Animation {
    const h = id.update(key);
    return currentWindow().animations.get(h);
}

/// Create and maintain a seamless repeating animation.  The animation
/// parameters can be changed from frame to frame but start_time only matters on
/// the first frame.
///
/// Returns the current Animation.value(), or null if the animation duration is
/// set to 0.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn animationRepeat(id: Id, key: []const u8, anim: Animation) ?f32 {
    const duration = anim.end_time - anim.start_time;
    if (animationGet(id, key)) |a| {
        if (duration <= 0) {
            animation(id, key, .{ .end_time = 0 }); // will be removed next Window.begin, and not ask for more frames
            return null;
        }

        var newa = anim; // parts may have changed
        newa.start_time = a.start_time; // keep the previous start
        newa.end_time = a.start_time + duration; // use new duration
        if (newa.done()) {
            // this animation is expired, seamlessly transition to next animation
            const times_behind = @divFloor(-newa.end_time, duration);
            newa.start_time = newa.end_time + duration * times_behind;
            newa.end_time = newa.start_time + duration;
            std.debug.assert(newa.start_time <= 0);
            std.debug.assert(newa.end_time > 0);
            animation(id, key, newa);
            return newa.value();
        }

        // parts might have changed
        animation(id, key, newa);
        return newa.value();
    }

    // first frame we are seeing the spinner
    if (duration > 0) {
        animation(id, key, anim);
    }

    return null;
}

/// How long a hover fade (see `hoverFade`) takes to reach full intensity.
/// This also affects focus ring/indication and new floatingWindow fade in.
pub var hover_fade_secs: f32 = 0.12;

/// Fades toward 1 while `on` and toward 0 while not, taking `secs` for a full
/// fade. Returns the current value in [0, 1]. `key` lets one widget run
/// several fades (e.g. hover and selection), each with its own speed.
/// Call at most once per `id` and `key` per frame.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn stateFade(id: Id, key: []const u8, on: bool, secs: f32) f32 {
    const target: f32 = if (on) 1 else 0;
    if (reduce_motion or secs <= 0.0) return target;

    // -1 means we previously hit the target at 0
    // -2 means we previously hit the target at 1
    // >= 0 means we are currently fading
    // A finished fade stops refreshing, so the frame that starts a new fade can
    // follow an idle pause and its elapsed time can be the whole pause. That
    // frame holds the start value, and only later frames step by elapsed time.
    // Default -1 (instead of target) so a widget with the first frame already on
    // (e.g. a context-menu item that pops up under the cursor) fades in rather
    // than starting fully lit.
    const cur = dataGetPtrDefault(null, id, key, f32, -1);
    std.debug.assert(cur.* == -1 or cur.* == -2 or (cur.* >= 0 and cur.* <= 1));

    if ((cur.* == -1 and target == 1) or (cur.* == -2 and target == 0)) {
        // starting a new fade
        cur.* = if (target == 1) 0 else 1;
        refresh(null, @src(), id);
        return cur.*;
    }

    // not in a fade
    if (cur.* < 0) return target;

    // in the middle of a fade
    const step = currentWindow().secs_since_last_frame / secs;
    cur.* = if (cur.* < target) @min(target, cur.* + step) else @max(target, cur.* - step);
    if (cur.* != target) {
        refresh(null, @src(), id);
        return cur.*;
    } else {
        // finished a fade
        cur.* = if (target == 0) -1 else -2; // mark as done
        return target;
    }
}

/// Lets a hover wash fade in and out (instead of snapping the frame at once).
/// Call at most once per widget per frame.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn hoverFade(id: Id, hovered: bool) f32 {
    return stateFade(id, "_hover_fade", hovered, hover_fade_secs);
}

/// Add a timer for id that will be `timerDone` on the first frame after micros
/// has passed.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn timer(id: Id, micros: i32) void {
    currentWindow().timer(id, micros);
}

/// Return the number of micros left on the timer for id if there is one.  If
/// `timerDone`, this value will be <= 0 and represents how many micros this
/// frame is past the timer expiration.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn timerGet(id: Id) ?i32 {
    if (animationGet(id, "_timer")) |a| {
        return a.end_time;
    } else {
        return null;
    }
}

/// Return true on the first frame after a timer has expired.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn timerDone(id: Id) bool {
    if (timerGet(id)) |end_time| {
        if (end_time <= 0) {
            return true;
        }
    }

    return false;
}

/// Return true if `timerDone` or if there is no timer.  Useful for periodic
/// events (see Clock example in `Examples.animations`).
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn timerDoneOrNone(id: Id) bool {
    return timerDone(id) or (timerGet(id) == null);
}

pub const ScrollToOptions = struct {
    // rect in screen coords we want to be visible (might be outside
    // scrollarea's clipping region - we want to scroll to bring it inside)
    screen_rect: dvui.Rect.Physical,

    // whether to scroll outside the current scroll bounds (useful if the
    // current action might be expanding the scroll area)
    over_scroll: bool = false,
};

/// Scroll the current containing scroll area to show the passed in screen rect
pub fn scrollTo(scroll_to: ScrollToOptions) void {
    if (ScrollContainerWidget.current()) |scroll| {
        scroll.processScrollTo(scroll_to);
    }
}

pub const ScrollDragOptions = struct {
    // mouse point from motion event
    mouse_pt: dvui.Point.Physical,

    // rect in screen coords of the widget doing the drag (scrolling will stop
    // if it wouldn't show more of this rect)
    screen_rect: dvui.Rect.Physical,
};

/// Bubbled from inside a scrollarea to ensure scrolling while dragging
/// if the mouse moves to the edge or outside the scrollarea.
///
/// During dragging, a widget should call this on each pointer motion event.
pub fn scrollDrag(scroll_drag: ScrollDragOptions) void {
    if (ScrollContainerWidget.current()) |scroll| {
        scroll.processScrollDrag(scroll_drag);
    }
}

pub const TabIndex = struct {
    windowId: Id,
    widgetId: Id,
    rect: ?Rect.Physical,
    tab_index_group: Id,
    tabIndex: u16,

    // If true, prevents tabbing to this entry.  This is used to be able to
    // look up a widget inside a focus group so we know where to start, but
    // don't want to be able to tab inside a focus group.
    in_focus_group: bool = false,

    // If true, this entry represents a tab group.  We don't focus it directly,
    // but use this to move in/out of the group.
    tab_group: bool = false,
};

/// Set the tab order for this widget.  `tab_index` values are visited starting
/// with 1 and going up.
///
/// A zero `tab_index` means this function does nothing and the widget is not
/// added to the tab order.
///
/// A null `tab_index` means it will be visited after all normal values.  All
/// null widgets are visited in order of calling `tabIndexSet`.
///
/// If inside a FocusGroupWidget, `tab_index` controls order traversed by arrow
/// keys instead of tab.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn tabIndexSet(widget_id: Id, tab_index: ?u16, rect: ?Rect.Physical) void {
    tabIndexSetEx(widget_id, tab_index, rect, false);
}

pub fn tabIndexSetEx(widget_id: Id, tab_index: ?u16, rect: ?Rect.Physical, tab_group: bool) void {
    if (tab_index != null and tab_index.? == 0)
        return;

    var cw = currentWindow();
    var ti = TabIndex{
        .windowId = cw.subwindows.current_id,
        .widgetId = widget_id,
        .rect = rect,
        .tab_index_group = TabIndexGroup.current,
        .tabIndex = (tab_index orelse math.maxInt(u16)),
        .tab_group = tab_group,
    };

    if (cw.subwindows.get(cw.subwindows.current_id)) |sw| {
        if (sw.focus_group) |fg| {
            fg.tab_index.append(cw.arena(), ti) catch |err| {
                logError(@src(), err, "Could not set focus group tab index.", .{});
            };

            // now modify the TabIndex so that we can look it up in the global order
            ti.in_focus_group = true;
            ti.tabIndex = fg.data().options.tab_index orelse math.maxInt(u16);
        }
    }

    cw.tab_index.append(cw.gpa, ti) catch |err| {
        logError(@src(), err, "Could not set tab index.", .{});
    };
}

/// Move focus to the next widget in tab index order.  Uses the tab index values from last frame.
///
/// If you are calling this due to processing an event, you can pass `Event`'s num
/// and any further events will have their focus adjusted.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn tabIndexNext(event_num: ?u16) void {
    tabIndexNextEx(event_num, currentWindow().tab_index_prev.items, .zero, false);
}

pub fn tabIndexNextEx(event_num: ?u16, tabidxs: []dvui.TabIndex, base_tig: Id, in_focus_group: bool) void {
    const cw = currentWindow();
    var widgetId = focusedWidgetId();
    var oldtab: ?u16 = null;
    var tig: Id = base_tig;
    var newId: ?Id = null;
    var ran_off: bool = false;
    var first: bool = true;
    outer: while (true) {
        if (widgetId != null) {
            for (tabidxs) |ti| {
                if (ti.windowId == cw.subwindows.focused_id and ti.widgetId == widgetId.?) {
                    oldtab = ti.tabIndex;
                    tig = ti.tab_index_group;
                    break;
                }
            }
        }

        if (first and !in_focus_group and oldtab == null) {
            if (cw.subwindows.focused()) |sw| {
                if (sw.kb_restart_widget_id) |id| {
                    newId = id;
                    sw.kb_restart_widget_id = null;
                    break :outer;
                }
            }
        }
        first = false;

        if (ran_off and oldtab == null) {
            // We ran off the tab index group, but couldn't find the entry for
            // itself, return null.  This means we are in a focus group where
            // the tab index group we searched for is outside the focus group.
            break :outer;
        }

        ran_off = false;

        // find the first widget with a tabindex greater than oldtab
        // or the first widget with lowest tabindex if oldtab is null
        var newtab: u16 = math.maxInt(u16);
        var isTig: bool = false;
        var foundFocus = false;

        for (tabidxs) |ti| {
            if (ti.windowId == cw.subwindows.focused_id and ti.tab_index_group == tig) {
                if (ti.widgetId == widgetId) {
                    foundFocus = true;
                    continue;
                }

                if (ti.in_focus_group) continue;

                if (foundFocus == true and oldtab != null and ti.tabIndex == oldtab.?) {
                    // found the first widget after current that has the same tabindex
                    newtab = ti.tabIndex;
                    newId = ti.widgetId;
                    isTig = ti.tab_group;
                    break;
                } else if (oldtab == null or ti.tabIndex > oldtab.?) {
                    // tabidxs is ordered by insertion, not tab index, so have to
                    // search all of them to find the lowest that is above oldtab
                    if (newId == null or ti.tabIndex < newtab) {
                        newtab = ti.tabIndex;
                        newId = ti.widgetId;
                        isTig = ti.tab_group;
                    }
                }
            }
        }

        if (newId == null and tig != base_tig) {
            // ran off the end of the tab index group, recur starting at the
            // tab index group itself
            widgetId = tig;
            oldtab = null;
            ran_off = true;
            tig = base_tig;

            continue :outer;
        }

        if (isTig) {
            // we are moving into this tab index group
            widgetId = null;
            oldtab = null;
            tig = newId.?;
            newId = null;

            continue :outer;
        }

        break :outer;
    }

    focusWidget(newId, cw.subwindows.focused_id, event_num);

    if (newId == null) {
        // intentionally moving to the null focus state, don't try to recover
        if (cw.subwindows.focused()) |sw| {
            sw.kb_restart_widget_id = null;
        }
    }
}

/// Move focus to the previous widget in tab index order.  Uses the tab index values from last frame.
///
/// If you are calling this due to processing an event, you can pass `Event`'s num
/// and any further events will have their focus adjusted.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn tabIndexPrev(event_num: ?u16) void {
    tabIndexPrevEx(event_num, currentWindow().tab_index_prev.items, .zero, false);
}

pub fn tabIndexPrevEx(event_num: ?u16, tabidxs: []dvui.TabIndex, base_tig: Id, in_focus_group: bool) void {
    const cw = currentWindow();
    var widgetId = focusedWidgetId();
    var oldtab: ?u16 = null;
    var oldshadow: bool = false;
    var tig: Id = base_tig;
    var newId: ?Id = null;
    var ran_off: bool = false;
    var first: bool = true;
    outer: while (true) {
        if (widgetId != null) {
            for (tabidxs) |ti| {
                if (ti.windowId == cw.subwindows.focused_id and ti.widgetId == widgetId.?) {
                    oldtab = ti.tabIndex;
                    tig = ti.tab_index_group;
                    oldshadow = ti.in_focus_group;
                    break;
                }
            }
        }

        if (first and !in_focus_group and oldtab == null) {
            if (cw.subwindows.focused()) |sw| {
                if (sw.kb_restart_widget_id) |id| {
                    newId = id;
                    sw.kb_restart_widget_id = null;
                    break :outer;
                }
            }
        }
        first = false;

        if (ran_off and oldtab == null) {
            // We ran off the tab index group, but couldn't find the entry for
            // itself, return null.  This means we are in a focus group where
            // the tab index group we searched for is outside the focus group.
            break :outer;
        }

        ran_off = false;

        // find the last widget with a tabindex less than oldtab
        // or the last widget with highest tabindex if oldtab is null
        var newtab: u16 = 1;
        var isTig: bool = false;
        var foundFocus = false;

        for (tabidxs) |ti| {
            if (ti.windowId == cw.subwindows.focused_id and ti.tab_index_group == tig) {
                if (ti.widgetId == widgetId) {
                    foundFocus = true;

                    if (oldtab != null and newtab == oldtab.?) {
                        // use last widget before that has the same tabindex
                        // might be none before so we'll go to null
                        break;
                    }
                } else if (!ti.in_focus_group) {
                    // tabidxs is ordered by insertion, not tab index, so have to
                    // search all of them to find the highest that is below oldtab
                    if (oldtab == null or ti.tabIndex < oldtab.? or (!foundFocus and ti.tabIndex == oldtab.?)) {
                        if (ti.tabIndex >= newtab) {
                            newtab = ti.tabIndex;
                            newId = ti.widgetId;
                            isTig = ti.tab_group;
                        }
                    }
                }
            }
        }

        if (newId == null and tig != base_tig) {
            // ran off the end of the tab index group, recur starting at the
            // tab index group itself
            widgetId = tig;
            oldtab = null;
            ran_off = true;
            tig = base_tig;

            continue :outer;
        }

        if (isTig) {
            // we are moving into this tab index group
            widgetId = null;
            oldtab = null;
            tig = newId.?;
            newId = null;

            continue :outer;
        }

        break :outer;
    }

    focusWidget(newId, cw.subwindows.focused_id, event_num);

    if (oldshadow) {
        // If we shift-tabbed from inside a focusGroup, we will always focus
        // the focusGroup itself, so do this again to focus the widget before
        // the focusGroup.
        tabIndexPrevEx(event_num, tabidxs, base_tig, false);
    }

    if (newId == null) {
        // intentionally moving to the null focus state, don't try to recover
        if (cw.subwindows.focused()) |sw| {
            sw.kb_restart_widget_id = null;
        }
    }
}

fn tabIndexDirScore(unit: Point.Physical, start: Point.Physical, edge: Point.Physical, r: Rect.Physical, id: dvui.Id, min: *f32, min_id: *?dvui.Id) void {

    // reject if any corners are behind us
    var p = r.topLeft().diff(start);
    if (unit.x * p.x + unit.y * p.y <= 0) return;
    p = r.topRight().diff(start);
    if (unit.x * p.x + unit.y * p.y <= 0) return;
    p = r.bottomLeft().diff(start);
    if (unit.x * p.x + unit.y * p.y <= 0) return;
    p = r.bottomRight().diff(start);
    if (unit.x * p.x + unit.y * p.y <= 0) return;

    p = r.center();
    //Path.stroke(.{ .start = p }, .{ .thickness = 10.0, .color = .green, .endcap_style = .round, .after = true });
    p = p.diff(start);

    const dot = unit.x * p.x + unit.y * p.y;
    const dot_edge = unit.x * edge.x + unit.y * edge.y;

    // center of target must be further than starting edge
    if (dot < dot_edge) return;

    const along = unit.scale(dot, Point.Physical);
    const across = p.diff(along);

    const d_along = along.length();
    const d_across = across.length();

    // Generally widgets are in logical rows.
    // When moving vertically, it's more important to land somewhere in the
    // next row, less important exactly where.  So downweight d_across.
    // When moving horizontally, stay in the row, so upweight d_across.

    // weight goes .1 -> 1.1 as direction goes from vertical to 45 deg.
    var across_weight: f32 = 0.1 + @abs(unit.x) / 0.71;
    // weight goes 1.1 -> 101.1 as direction goes from 45deg to horizontal.
    if (@abs(unit.x) > 0.71) across_weight = 1.1 + 100 * (@abs(unit.x) - 0.71) / (1.0 - 0.71);

    //Path.stroke(.{ .points = &.{ start, start.plus(along), start.plus(along).plus(across) } }, .{ .thickness = 2.0, .color = .green });

    const score = d_along + d_across * across_weight;

    if (score < min.*) {
        min.* = score;
        min_id.* = id;
    }
}

/// Move focus to the closest widget in `angle` direction (radians clockwise
/// from positive x axis).  Uses the tab index values from last frame.
///
/// If you are calling this due to processing an event, you can pass `Event`'s num
/// and any further events will have their focus adjusted.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn tabIndexDirection(angle: f32, event_num: ?u16) void {
    tabIndexDirectionEx(angle, event_num, currentWindow().tab_index_prev.items);
}

pub fn tabIndexDirectionEx(angle: f32, event_num: ?u16, tabidxs: []dvui.TabIndex) void {
    const cw = currentWindow();

    const unit: dvui.Point.Physical = .{ .x = @cos(angle), .y = @sin(angle) };

    var start_id: dvui.Id = .zero;
    var start: dvui.Point.Physical = undefined;
    var start_center: dvui.Point.Physical = undefined;
    if (focusedWidgetId()) |wid| {
        // start from focused widget
        start_id = wid;
        for (tabidxs) |ti| {
            if (ti.windowId == cw.subwindows.focused_id and ti.widgetId == wid) {
                if (ti.rect) |r| {
                    start = r.center();
                    start_center = start;

                    // approximate moving start along angle to edge of r
                    const d = @max(r.w / 2, r.h / 2);
                    start.x += d * unit.x;
                    start.y += d * unit.y;
                    start.x = std.math.clamp(start.x, r.x, r.x + r.w);
                    start.y = std.math.clamp(start.y, r.y, r.y + r.h);
                }
            }
        }
    } else {
        // start from edge of window opposite direction, as if we are entering
        // the window moving in that direction
        var r = dvui.windowRectPixels();
        if (cw.subwindows.focused()) |sw| r = sw.rect_pixels;
        start = r.center();

        const d = @max(r.w / 2, r.h / 2);
        start.x -= d * unit.x;
        start.y -= d * unit.y;
        start.x = std.math.clamp(start.x, r.x, r.x + r.w);
        start.y = std.math.clamp(start.y, r.y, r.y + r.h);

        start_center = start;
    }

    var min_score: f32 = std.math.floatMax(f32);
    var min_id: ?dvui.Id = null;

    for (tabidxs) |ti| {
        if (ti.widgetId == start_id) continue; // skip start
        if (ti.windowId != cw.subwindows.focused_id) continue; // only widgets in this subwindow

        if (ti.rect) |r| {
            tabIndexDirScore(unit, start_center, start.diff(start_center), r, ti.widgetId, &min_score, &min_id);
        }
    }

    if (min_id) |id| {
        focusWidget(id, cw.subwindows.focused_id, event_num);
    }
}

/// Creates a nested group for Options.tab_index values.  tab_index controls
/// focus order within the group. The group as a whole is ordered by its
/// tab_index.
pub const TabIndexGroup = struct {
    pub var current: Id = .zero;

    prev: Id,

    pub const Options = struct {
        id_extra: ?usize = null,
        tab_index: ?u16 = null,
    };

    pub fn init(self: *TabIndexGroup, src: std.builtin.SourceLocation, opts: TabIndexGroup.Options) void {
        self.* = .{
            .prev = TabIndexGroup.current,
        };

        const id = dvui.parentGet().extendId(src, opts.id_extra orelse 0);

        tabIndexSetEx(id, opts.tab_index, null, true);

        TabIndexGroup.current = id;
    }

    pub fn deinit(self: *TabIndexGroup) void {
        defer if (dvui.widgetIsAllocated(self)) dvui.widgetFree(self);
        defer self.* = undefined;
        TabIndexGroup.current = self.prev;
    }
};

/// Nested group for tab_index navigation.  tab_index controls focus order
/// within the group. The group as a whole is ordered by its tab_index.
///
/// TabIndexGroup is not a widget and does no layout.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn tabIndexGroup(src: std.builtin.SourceLocation, opts: TabIndexGroup.Options) *TabIndexGroup {
    var ret = widgetAlloc(TabIndexGroup);
    ret.init(src, opts);
    return ret;
}

/// Widgets that accept text input should call this on frames they have focus.
///
/// It communicates:
/// * text input should happen (maybe shows an on screen keyboard)
/// * rect on screen (position possible IME window)
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn wantTextInput(r: Rect.Natural) void {
    const cw = currentWindow();
    cw.text_input_rect = r;
}

/// Temporary menu that floats above current layer.  Usually contains multiple
/// `menuItemLabel`, `menuItemIcon`, or `menuItem`, but can contain any
/// widgets.
///
/// Clicking outside of the menu or any child menus closes it.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn floatingMenu(src: std.builtin.SourceLocation, init_opts: FloatingMenuWidget.InitOptions, opts: Options) *FloatingMenuWidget {
    var ret = widgetAlloc(FloatingMenuWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

/// Show a modal floating menu/window dismissed by escape or clicking outside.
/// See `popup`.
pub const Popup = struct {
    pub const InitOptions = struct {
        /// If true, popup will show.  Popup will set to false if:
        /// * escape is pressed
        /// * click outside the popup
        /// * code calls
        open_flag: *bool,

        /// If null, center popup on active subwindow.
        /// If not null, top left of popup is at this point.
        from: ?Point.Natural = null,
    };

    init_opts: InitOptions,
    menu: ?dvui.MenuWidget = null,
    floating: dvui.FloatingMenuWidget,

    pub fn active(self: *Popup, src: std.builtin.SourceLocation, init_opts: InitOptions, opts: Options) ?*Popup {
        self.* = .{
            .init_opts = init_opts,
            .floating = undefined,
        };

        if (!self.init_opts.open_flag.*) {
            self.deinit();
            return null;
        }

        self.menu = @as(dvui.MenuWidget, undefined);
        self.menu.?.init(src, .{ .dir = .horizontal }, .{ .rect = .{} });
        self.menu.?.submenus_activated = true;
        self.floating.init(@src(), .{
            .style = .popup,
            .from = if (init_opts.from) |f| .fromPoint(f) else null,
        }, opts);

        return self;
    }

    pub fn deinit(self: *Popup) void {
        defer if (dvui.widgetIsAllocated(self)) dvui.widgetFree(self);
        defer self.* = undefined;

        if (self.menu) |*m| {
            self.floating.deinit();
            if (m.submenus_activated == false) {
                self.init_opts.open_flag.* = false;
            }
            m.deinit();
        }
    }
};

/// Show a modal floating menu/window dismissed by escape or clicking outside.
///
/// If init_opts.open_flag.* is true, shows and returns popup.  If dismissed,
/// sets open_flag.* to false in deinit.
pub fn popup(src: std.builtin.SourceLocation, init_opts: Popup.InitOptions, opts: Options) ?*Popup {
    var ret = widgetAlloc(Popup);
    return ret.active(src, init_opts, opts);
}

/// Subwindow that the user can generally resize and move around.  Options.rect
/// will control the initial position/size.
///
/// Usually you want to add `windowHeader` as the first child.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn floatingWindow(src: std.builtin.SourceLocation, floating_opts: FloatingWindowWidget.InitOptions, opts: Options) *FloatingWindowWidget {
    var ret = widgetAlloc(FloatingWindowWidget);
    ret.init(src, floating_opts, opts);
    ret.processEventsBefore();
    ret.drawBackground();
    return ret;
}

/// Spawn a new OS Window and subsequent widgets will be drawn on it.
///
/// If the backend doesn't support multiple OS windows (or fails to spawn one),
/// it will fallback to a `dvui.floatingWindow`.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn osWindow(src: std.builtin.SourceLocation, os_win_opts: OsWindowWidget.InitOptions, dvui_win_opts: Window.InitOptions) !OsWindowWidget {
    return OsWindowWidget.init(src, os_win_opts, dvui_win_opts);
}

pub const PopWindow = struct {
    pub const InitOptions = struct {
        /// Tracks whether the win is "popped" (os window) or not.
        ///
        /// If not set, dvui will handle it internally, but we can't remember the position
        /// chosen by the user if the widget is closed.
        ///
        /// Both gives user the feeback of current state and allow to externally control it.
        pop_flag: ?*bool = null,

        /// Both control if the window is open, and feedback if the window is closed
        /// via dedicated button or shortcut.
        /// If left to null, float has no close button and the os one cannot be closed
        /// via the desktop manager.
        open_flag: ?*bool = null,
        // TODO : reflect on this, how it interacts with persist_window_geometry
        /// Used to persist the position/size of the floating window across when
        /// it's not being run or in pop state. Also defines initial position.
        rect_or_size: ?*Rect = null,

        /// Title of the window.
        title: ?[:0]const u8 = null,

        /// Displayed on the window header.
        right_str: ?[]const u8 = null,
    };

    inner: union(enum) { os: OsWindowWidget, float: *FloatingWindowWidget },
    layout: BoxWidget,

    pub fn init(self: *PopWindow, src: std.builtin.SourceLocation, init_opts: InitOptions, opts: Options) void {
        self.* = .{
            .inner = undefined,
            .layout = undefined,
        };
        const uniqueId = dvui.parentGet().extendId(src, opts.idExtra());
        const popf = if (init_opts.pop_flag) |pf| pf else dataGetPtrDefault(null, uniqueId, "_pop_flag", bool, false);
        var ok: bool = false;
        if (popf.*) {
            const osWin = osWindow(src, .{ .title = blk: {
                if (init_opts.right_str) |rs| {
                    break :blk std.fmt.allocPrintSentinel(dvui.currentWindow().arena(), "{s} - {s}", .{ init_opts.title orelse "", rs }, 0) catch "OOM";
                } else {
                    break :blk init_opts.title;
                }
            } }, .{
                .open_flag = init_opts.open_flag,
                .id_extra = opts.idExtra(),
            }) catch blk: {
                break :blk null;
            };

            if (osWin) |osw| {
                self.inner = .{ .os = osw };
                ok = true;
            }

            var defaults = dvui.FloatingWindowWidget.defaults;
            defaults.name = "OsWindow";
            defaults.margin = null;
            defaults.border = null;
            defaults.corners = .{
                .tl = .square,
                .tr = .square,
                .br = .default,
                .bl = .default,
            };

            // match FloatingWindowWidget layout
            self.layout.init(@src(), .{}, defaults.override(opts).override(.{ .rect = .cast(dvui.windowRect()) }));
            self.layout.drawBackground();

            if (init_opts.pop_flag) |pf| {
                // make sure this draws on top of everything else
                var ftb: dvui.RenderFrontToBack = undefined;
                ftb.init();
                defer ftb.deinit();

                var vbox: dvui.BoxWidget = undefined;
                // start at top right corner
                vbox.init(@src(), .{}, .{ .rect = .{ .x = self.layout.data().contentRect().w } });
                defer vbox.deinit();

                if (dvui.minSizeGet(vbox.data().id)) |ms| {
                    // move left by our min size
                    var r = vbox.data().rect;
                    r.x -= ms.w;
                    vbox.data().rectSet(r);
                }

                const icon_opts: Options = .{
                    .corners = .all(1000),
                    .padding = Rect.all(2),
                    .margin = Rect.all(2),
                };
                if (dvui.buttonIcon(@src(), "pop", entypo.popup, .{}, .{}, icon_opts)) {
                    pf.* = !pf.*;
                }
            }
        }

        if (!ok) {
            self.inner = .{ .float = dvui.floatingWindow(src, .{ .open_flag = init_opts.open_flag }, opts) };

            self.inner.float.dragAreaSet(dvui.windowHeader(.{
                .title = init_opts.title orelse "",
                .right_str = init_opts.right_str,
                .open_flag = init_opts.open_flag,
                .pop_flag = init_opts.pop_flag,
            }));
        }
    }

    pub fn deinit(self: *PopWindow) void {
        defer if (dvui.widgetIsAllocated(self)) dvui.widgetFree(self);
        switch (self.inner) {
            .os => |os| {
                self.layout.deinit();
                os.deinit();
            },
            .float => |f| f.deinit(),
        }
    }

    pub fn data(self: *PopWindow) *dvui.WidgetData {
        switch (self.inner) {
            .os => |os| return os.data(),
            .float => |f| return f.data(),
        }
    }
};

/// Both a floatingWindow and an osWindow, with a button allowing toggle by the user.
///
/// See `floatingWindow` and `osWindow` for dedicated options.
///
/// If the backend doesn't support multiple os win, always shows as a simple float.
///
/// Only valid between `Window.begin` and `Window.end`.
pub fn popWindow(src: std.builtin.SourceLocation, pop_opts: PopWindow.InitOptions, opts: dvui.Options) *PopWindow {
    var ret = widgetAlloc(PopWindow);
    ret.init(src, pop_opts, opts);
    return ret;
}

pub const WindowHeaderOptions = struct {
    title: []const u8,
    right_str: ?[]const u8 = null,
    open_flag: ?*bool = null,
    pop_flag: ?*bool = null,
};

/// Normal widgets seen at the top of `floatingWindow`.  Includes a close
/// button, title str, and right_str, depends on dvui.Window.button_order:
/// * .cancel_ok -> close button left, title centered, right_str right
/// * .ok_cancel -> close button right, title left, right_str left of close
///
/// Handles raising and focusing the subwindow on click.  To make
/// `floatingWindow` only move on a click-drag in the header, use:
///
/// floating_win.dragAreaSet(dvui.windowHeader("Title", "", show_flag));
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn windowHeader(options: WindowHeaderOptions) Rect.Physical {
    var header = dvui.box(@src(), .{ .dir = .horizontal }, .{ .expand = .horizontal, .name = "WindowHeader" });
    const bo = dvui.currentWindow().button_order;
    const font: Font = .theme(.heading);

    if (options.open_flag) |of| {
        const opts: Options = .{
            .corners = .all(1000),
            .padding = Rect.all(2),
            .margin = Rect.all(2),
            .gravity_y = 0.5,
            .expand = .ratio,
            .gravity_x = if (bo == .ok_cancel) 1.0 else 0.0,
        };
        if (dvui.buttonIcon(@src(), "close", entypo.cross, .{}, .{}, opts)) {
            of.* = false;
        }
    }

    if (Backend.support_child_os_wins) {
        if (options.pop_flag) |pf| {
            const opts: Options = .{
                .corners = .all(1000),
                .padding = Rect.all(2),
                .margin = Rect.all(2),
                .gravity_y = 0.5,
                .expand = .ratio,
                .gravity_x = 1.0,
            };
            if (dvui.buttonIcon(@src(), "pop", entypo.popup, .{}, .{}, opts)) {
                pf.* = !pf.*;
            }
        }
    }

    if (options.right_str) |rs| {
        dvui.labelNoFmt(@src(), rs, .{}, .{
            .gravity_x = 1.0,
            .padding = .{ .x = 6, .y = 6, .w = 6, .h = 4 },
        });
    }

    var lw: LabelWidget = undefined;
    lw.initNoFmt(@src(), options.title, .{}, .{
        .expand = .horizontal,
        .font = font,
        .padding = .{ .x = 6, .y = 6, .w = 6, .h = 4 },
        .label = .{ .for_id = dvui.subwindowCurrentId() },
    });

    if (bo == .cancel_ok) {
        // align the title with the window if possible
        // change label alignment now we know how big the text is
        const window_center = header.data().contentRect().w / 2 - (lw.data().rect.x + lw.data().min_size.w / 2);
        lw.init_options.align_x = std.math.clamp(window_center / (lw.data().rect.w - lw.data().min_size.w), 0, 1);
    }
    lw.draw();
    lw.deinit();

    // _ = dvui.separator(@src(), .{ .rect = .{ .x = header.data().contentRect().w / 2 }, .expand = .vertical, .color_fill = .red });

    const evts = events();
    for (evts) |*e| {
        if (!eventMatch(e, .{ .id = header.data().id, .r = header.data().contentRectScale().r }))
            continue;

        if (e.evt == .mouse and e.evt.mouse.action == .press and e.evt.mouse.button.pointer()) {
            // raise this subwindow but let the press continue so the window
            // will do the drag-move
            raiseSubwindow(subwindowCurrentId());
        } else if (e.evt == .mouse and e.evt.mouse.action == .focus) {
            // our window will already be focused, but this prevents the window
            // from clearing the focused widget
            e.handle(@src(), header.data());
        }
    }

    var ret = header.data().rectScale().r;

    header.deinit();

    const swd = dvui.separator(@src(), .{ .expand = .horizontal });
    ret.h += swd.rectScale().r.h;

    return ret;
}

pub const IdMutex = struct {
    id: Id,
    mutex: *Io.Mutex,
};

/// Add a dialog to be displayed on the GUI thread during `Window.end`.
///
/// Returns an id and locked mutex that **must** be unlocked by the caller. Caller
/// does any `Window.dataSet` calls before unlocking the mutex to ensure that
/// data is available before the dialog is displayed.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you
/// **must** pass a pointer to the Window you want to add the dialog to.
pub fn dialogAdd(win: ?*Window, src: std.builtin.SourceLocation, id_extra: usize, display: Dialog.DisplayFn) IdMutex {
    const w: *Window, const id: Id = if (win) |w|
        // we are being called from non gui thread
        .{ w, Id.extendId(null, src, id_extra) }
    else if (current_window) |cw|
        .{ cw, parentGet().extendId(src, id_extra) }
    else {
        std.debug.panic("{s}:{d} dialogAdd current_window was null, pass a *Window as first parameter if calling from other thread or outside window.begin()/end()\n", .{ src.file, src.line });
    };
    const mutex = w.dialogs.add(w.gpa, .{ .id = id, .display = display }) catch |err| {
        logError(@src(), err, "failed to add dialog", .{});
        w.dialogs.mutex.lockUncancelable(io);
        return .{ .id = .zero, .mutex = &w.dialogs.mutex };
    };
    refresh(win, @src(), id);
    return .{ .id = id, .mutex = mutex };
}

/// Only called from gui thread.
pub fn dialogRemove(id: Id) void {
    const cw = currentWindow();
    cw.dialogs.remove(id);
    cw.refreshWindow(@src(), id);
}

pub const DialogCallAfterFn = *const fn (dvui.Id, dvui.enums.DialogResponse) anyerror!void;
pub const DialogOptions = struct {
    id_extra: usize = 0,
    window: ?*Window = null,
    modal: bool = true,
    title: []const u8 = "",
    message: []const u8,
    ok_label: []const u8 = "Ok",
    cancel_label: ?[]const u8 = null,
    default: ?enums.DialogResponse = .ok,
    max_size: ?Options.MaxSize = null,
    displayFn: Dialog.DisplayFn = dialogDisplay,
    callafterFn: ?DialogCallAfterFn = null,
};

/// Add a dialog to be displayed on the GUI thread during `Window.end`.
///
/// user_struct can be anytype, each field will be stored using
/// `dataSet`/`dataSetSlice` for use in `opts.displayFn`
/// * default will `data.touch` all of these to keep them alive
/// * can be retrived in `opts.callafterFn`
///
/// Can be called from any thread, but if calling from a non-GUI thread or
/// outside `Window.begin`/`Window.end` you must set opts.window.
pub fn dialog(src: std.builtin.SourceLocation, user_struct: anytype, opts: DialogOptions) void {
    const id_mutex = dialogAdd(opts.window, src, opts.id_extra, opts.displayFn);
    const id = id_mutex.id;
    dataSet(opts.window, id, "_modal", opts.modal);
    dataSetSlice(opts.window, id, "_title", opts.title);
    dataSetSlice(opts.window, id, "_message", opts.message);
    dataSetSlice(opts.window, id, "_ok_label", opts.ok_label);
    dataSet(opts.window, id, "_center_on", (opts.window orelse currentWindow()).subwindows.current_rect);
    if (opts.cancel_label) |cl| {
        dataSetSlice(opts.window, id, "_cancel_label", cl);
    }
    if (opts.default) |d| {
        dataSet(opts.window, id, "_default", d);
    }
    if (opts.max_size) |ms| {
        dataSet(opts.window, id, "_max_size", ms);
    }
    if (opts.callafterFn) |ca| {
        dataSet(opts.window, id, "_callafter", ca);
    }

    var field_keys: std.ArrayList(dvui.data.Key) = .empty;

    // add all fields of user_struct
    inline for (@typeInfo(@TypeOf(user_struct)).@"struct".field_names, 0..) |f_name, i| {
        field_keys.append(dvui.currentWindow().arena(), .widget(id, f_name)) catch {};
        const ft = @typeInfo(@typeInfo(@TypeOf(user_struct)).@"struct".field_types[i]);
        if (ft == .pointer and (ft.pointer.size == .slice or (ft.pointer.size == .one and @typeInfo(ft.pointer.child) == .array))) {
            dataSetSlice(opts.window, id, f_name, @field(user_struct, f_name));
        } else {
            dataSet(opts.window, id, f_name, @field(user_struct, f_name));
        }
    }

    dataSetSlice(opts.window, id, "__user_struct_fields", field_keys.items);

    id_mutex.mutex.unlock(io);
}

pub fn dialogDisplay(id: Id) !void {
    const modal = dvui.dataGet(null, id, "_modal", bool) orelse {
        log.err("dialogDisplay lost data for dialog {x}\n", .{id});
        dvui.dialogRemove(id);
        return;
    };

    const title = dvui.dataGetSlice(null, id, "_title", []u8) orelse {
        log.err("dialogDisplay lost data for dialog {x}\n", .{id});
        dvui.dialogRemove(id);
        return;
    };

    const message = dvui.dataGetSlice(null, id, "_message", []u8) orelse {
        log.err("dialogDisplay lost data for dialog {x}\n", .{id});
        dvui.dialogRemove(id);
        return;
    };

    const ok_label = dvui.dataGetSlice(null, id, "_ok_label", []u8) orelse {
        log.err("dialogDisplay lost data for dialog {x}\n", .{id});
        dvui.dialogRemove(id);
        return;
    };

    const center_on = dvui.dataGet(null, id, "_center_on", Rect.Natural) orelse currentWindow().subwindows.current_rect;

    const cancel_label = dvui.dataGetSlice(null, id, "_cancel_label", []u8);
    const default = dvui.dataGet(null, id, "_default", enums.DialogResponse);

    const callafter = dvui.dataGet(null, id, "_callafter", DialogCallAfterFn);

    const maxSize = dvui.dataGet(null, id, "_max_size", Options.MaxSize);

    if (dvui.dataGetSlice(null, id, "__user_struct_fields", []dvui.data.Key)) |field_keys| {
        for (field_keys) |key| {
            dvui.data.touch(null, key);
        }
    }

    var win = floatingWindow(@src(), .{ .modal = modal, .center_on = center_on, .window_avoid = .nudge }, .{ .role = .dialog, .id_extra = id.asUsize(), .max_size_content = maxSize });
    defer win.deinit();

    var header_openflag = true;
    win.dragAreaSet(dvui.windowHeader(.{ .title = title, .open_flag = &header_openflag }));
    if (!header_openflag) {
        dvui.dialogRemove(id);
        if (callafter) |ca| {
            ca(id, .cancel) catch |err| {
                log.debug("Dialog callafter for {x} returned {any}", .{ id, err });
            };
        }
        return;
    }

    {
        // Add the buttons at the bottom first, so that they are guaranteed to be shown
        var hbox = dvui.box(@src(), .{ .dir = .horizontal }, .{ .gravity_x = 1.0, .gravity_y = 1.0, .margin = .all(4) });
        defer hbox.deinit();

        if (cancel_label) |cl| {
            var cancel_data: WidgetData = undefined;
            const gravx: f32, const tindex: u16 = switch (currentWindow().button_order) {
                .cancel_ok => .{ 0.0, 1 },
                .ok_cancel => .{ 1.0, 3 },
            };
            if (dvui.button(@src(), cl, .{}, .{ .tab_index = tindex, .data_out = &cancel_data, .gravity_x = gravx })) {
                dvui.dialogRemove(id);
                if (callafter) |ca| {
                    ca(id, .cancel) catch |err| {
                        log.debug("Dialog callafter for {x} returned {any}", .{ id, err });
                    };
                }
                return;
            }
            if (default != null and dvui.firstFrame(hbox.data().id) and default.? == .cancel) {
                dvui.focusWidget(cancel_data.id, null, null);
            }
        }

        var ok_data: WidgetData = undefined;
        if (dvui.button(@src(), ok_label, .{}, .{ .tab_index = 2, .data_out = &ok_data })) {
            dvui.dialogRemove(id);
            if (callafter) |ca| {
                ca(id, .ok) catch |err| {
                    log.debug("Dialog callafter for {x} returned {any}", .{ id, err });
                };
            }
            return;
        }
        if (default != null and dvui.firstFrame(hbox.data().id) and default.? == .ok) {
            dvui.focusWidget(ok_data.id, null, null);
        }
    }

    // Now add the scroll area which will get the remaining space
    var scroll = dvui.scrollArea(@src(), .{}, .{ .expand = .both, .style = .window });
    var tl = dvui.textLayout(@src(), .{}, .{ .background = false });
    tl.addText(message, .{});
    tl.deinit();
    scroll.deinit();
}

/// Add a toast.  Use `toast` for a simple message.
///
/// If subwindow_id is null, the toast will be shown during `Window.end`.  If
/// subwindow_id is the id of a FloatingWindowWidget, it will be shown when
/// that widget runs init().  Otherwise separate code must call `toastsShow` or
/// `toastsFor` with that subwindow_id to retrieve this toast and display it.
///
/// Returns an id and locked mutex that must be unlocked by the caller. Caller
/// does any `dataSet` calls before unlocking the mutex to ensure that data is
/// available before the toast is displayed.
///
/// Can be called from any thread.
///
/// If called from non-GUI thread or outside `Window.begin`/`Window.end`, you must
/// pass a pointer to the Window you want to add the toast to.
pub fn toastAdd(win: ?*Window, src: std.builtin.SourceLocation, id_extra: usize, subwindow_id: ?Id, display: Dialog.DisplayFn, timeout: ?i32) IdMutex {
    const w: *Window, const id: Id = if (win) |w|
        // we are being called from non gui thread
        .{ w, Id.extendId(null, src, id_extra) }
    else if (current_window) |cw|
        .{ cw, parentGet().extendId(src, id_extra) }
    else {
        std.debug.panic("{s}:{d} toastAdd current_window was null, pass a *Window as first parameter if calling from other thread or outside window.begin()/end()", .{ src.file, src.line });
    };
    const mutex = w.toasts.add(w.gpa, .{ .id = id, .subwindow_id = subwindow_id, .display = display }) catch |err| {
        logError(@src(), err, "failed to add toast", .{});
        w.toasts.mutex.lockUncancelable(io);
        return .{ .id = .zero, .mutex = &w.toasts.mutex };
    };
    refresh(win, @src(), id);
    if (timeout) |tt| {
        w.timer(id, tt);
    } else {
        w.timerRemove(id);
    }
    return .{ .id = id, .mutex = mutex };
}

/// Remove a previously added toast.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn toastRemove(id: Id) void {
    const cw = currentWindow();
    cw.toasts.remove(id);
    refresh(null, @src(), id);
}

/// Returns toasts that were previously added with non-null subwindow_id.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn toastsFor(subwindow_id: ?Id) ?ToastIterator {
    const cw = dvui.currentWindow();
    var it = cw.toasts.iterator(subwindow_id);
    it.i = cw.toasts.indexOfSubwindow(subwindow_id) orelse return null;
    return it;
}

pub const ToastIterator = Dialogs.Iterator;

pub const ToastOptions = struct {
    id_extra: usize = 0,
    window: ?*Window = null,
    subwindow_id: ?Id = null,
    timeout: ?i32 = 5_000_000,
    message: []const u8,
    displayFn: Dialog.DisplayFn = toastDisplay,
};

/// Add a simple toast.  Use `toastAdd` for more complex toasts.
///
/// If `opts.subwindow_id` is null, the toast will be shown during
/// `Window.end`.  If `opts.subwindow_id` is the id of a FloatingWindowWidget,
/// it will be shown when that widget runs init().  Otherwise separate code
/// must call `toastsShow` or `toastsFor` with that subwindow_id to retrieve
/// this toast and display it.
///
/// Can be called from any thread, but if called from a non-GUI thread or
/// outside `Window.begin`/`Window.end`, you must set `opts.window`.
pub fn toast(src: std.builtin.SourceLocation, opts: ToastOptions) void {
    const id_mutex = dvui.toastAdd(opts.window, src, opts.id_extra, opts.subwindow_id, opts.displayFn, opts.timeout);
    const id = id_mutex.id;
    dvui.dataSetSlice(opts.window, id, "_message", opts.message);
    id_mutex.mutex.unlock(io);
}

pub fn toastDisplay(id: Id) !void {
    const message = dvui.dataGetSlice(null, id, "_message", []u8) orelse {
        log.err("toastDisplay lost data for toast {x}\n", .{id});
        dvui.toastRemove(id);
        return;
    };

    var animator = dvui.animate(@src(), .{ .kind = .alpha, .duration = 500_000 }, .{ .id_extra = id.asUsize(), .gravity_x = 0.5 });
    defer animator.deinit();
    var label_wd: WidgetData = undefined;

    dvui.labelNoFmt(@src(), message, .{}, .{ .background = true, .corners = .all(1000), .padding = .{ .x = 16, .y = 8, .w = 16, .h = 8 }, .data_out = &label_wd });
    if (label_wd.accesskit_node()) |ak_node| {
        AccessKit.nodeSetLive(ak_node, AccessKit.Live.polite);
    }
    if (dvui.timerDone(id)) {
        animator.startEnd();
    }

    if (animator.end()) {
        dvui.toastRemove(id);

        // this informs our parent that we don't need any space next frame
        animator.data().min_size = .{};
    }
}

/// Standard way of showing toasts.  For the main window, this is called with
/// null in Window.end().
///
/// For floating windows or other widgets, pass non-null id. Then it shows
/// toasts that were previously added with non-null subwindow_id, and they are
/// shown on top of the current subwindow.
///
/// Toasts are shown in rect centered horizontally and 70% down vertically.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn toastsShow(id: ?Id, rect: Rect.Natural) void {
    currentWindow().toastsShow(id, rect);
}

/// Wrapper widget that takes a single child and animates it.
///
/// `AnimateWidget.start` is called for you on the first frame.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn animate(src: std.builtin.SourceLocation, init_opts: AnimateWidget.InitOptions, opts: Options) *AnimateWidget {
    var ret = widgetAlloc(AnimateWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

pub const DropdownInitOptions = struct {
    // Text to be shown when there is no selection (for nullable choices only)
    placeholder: ?[]const u8 = null,
    // Can the user select a null value? (for nullable choices only)
    null_selectable: bool = true,
};

pub fn DropdownChoice(T: type) type {
    return union(enum) {
        choice: *T,
        // Will display placeholder text when null.
        choice_nullable: *?T,
    };
}
const dropdown_placeholder_default = "Select ...";

/// Show chosen entry, and click to display all entries in a floating menu.
///
/// Returns true if any entry was selected (even the already chosen one).
///
/// See `DropdownWidget` for more advanced usage.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dropdown(src: std.builtin.SourceLocation, entries: []const []const u8, choice: DropdownChoice(usize), init_opts: DropdownInitOptions, opts: Options) bool {
    // Adjust selected index by 1 if the placeholder is showing
    const selected_index: ?usize = switch (choice) {
        .choice => |ch| ch.*,
        .choice_nullable => |ch| if (ch.*) |_|
            if (init_opts.null_selectable) ch.*.? + 1 else ch.*.?
        else
            null,
    };

    var dd: dvui.DropdownWidget = undefined;
    dd.init(
        src,
        switch (choice) {
            .choice => |ch| .{ .selected_index = ch.*, .label = entries[ch.*] },
            .choice_nullable => |ch| if (ch.* == null)
                .{ .placeholder = init_opts.placeholder orelse dropdown_placeholder_default }
            else
                .{ .selected_index = selected_index, .label = entries[ch.*.?] },
        },
        opts,
    );

    var ret = false;
    if (dd.dropped()) {
        if (choice == .choice_nullable and init_opts.null_selectable) {
            var mi = dd.addChoice();
            defer mi.deinit();
            dvui.labelNoFmt(@src(), init_opts.placeholder orelse dropdown_placeholder_default, .{}, opts.strip().override(.{
                .gravity_y = 0.5,
                .color_text = opts.color(.text).opacity(0.65),
            }));
            if (mi.activeRect()) |_| {
                dd.close();
                choice.choice_nullable.* = null;
                ret = true;
            }
        }
        for (entries, 0..) |e, i| {
            if (dd.addChoiceLabel(e)) {
                switch (choice) {
                    inline else => |ch| ch.* = i,
                }
                ret = true;
            }
        }
    }

    dd.deinit();
    return ret;
}

/// Show @tagName of choice, and click to display all tags in that enum in a floating menu.
///
/// Returns true if any enum value was selected (even the already chosen one).
///
/// See `DropdownWidget` for more advanced usage.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dropdownEnum(src: std.builtin.SourceLocation, T: type, choice: DropdownChoice(T), init_opts: DropdownInitOptions, opts: Options) bool {
    if (@typeInfo(T) != .@"enum") @compileError("Expected enum, found '" ++ @typeName(T) ++ "'");

    // Adjust selected index by 1 if the placeholder is showing
    const selected_index: ?usize = switch (choice) {
        .choice => |ch| @backingInt(ch.*),
        .choice_nullable => |ch| if (ch.*) |_|
            if (init_opts.null_selectable) @as(usize, @backingInt(ch.*.?)) + 1 else @backingInt(ch.*.?)
        else
            null,
    };

    var dd: dvui.DropdownWidget = undefined;
    dd.init(
        src,
        switch (choice) {
            .choice => |ch| .{ .selected_index = @backingInt(ch.*), .label = @tagName(ch.*) },
            .choice_nullable => |ch| if (ch.* == null)
                .{ .placeholder = init_opts.placeholder orelse dropdown_placeholder_default }
            else
                .{ .selected_index = selected_index, .label = @tagName(ch.*.?) },
        },
        opts,
    );
    defer dd.deinit();

    var ret = false;
    if (dd.dropped()) {
        if (choice == .choice_nullable and init_opts.null_selectable) {
            var mi = dd.addChoice();
            defer mi.deinit();
            dvui.labelNoFmt(@src(), init_opts.placeholder orelse dropdown_placeholder_default, .{}, opts.strip().override(.{
                .gravity_y = 0.5,
                .color_text = opts.color(.text).opacity(0.65),
            }));
            if (mi.activeRect()) |_| {
                dd.close();
                choice.choice_nullable.* = null;
                ret = true;
            }
        }
        inline for (comptime std.meta.fieldNames(T)) |f_name| {
            if (dd.addChoiceLabel(f_name)) {
                switch (choice) {
                    inline else => |ch| {
                        ch.* = @field(T, f_name);
                        ret = true;
                    },
                }
            }
        }
    }

    return ret;
}

pub const SuggestionInitOptions = struct {
    button: bool = false,
    open_on_text_change: bool = true,
    open_on_focus: bool = true,
    label: ?Options.LabelOpts = null,
};

/// Wraps a textEntry to provide an attached menu (dropdown) of choices.
///
/// Use after TextEntryWidget handles events, so don't call
/// TextEntryWidget.processEvents().
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn suggestion(te: *TextEntryWidget, init_opts: SuggestionInitOptions) *SuggestionWidget {
    var button_clicked = false;

    const src = @src();
    const button_id = dvui.parentGet().extendId(src, 0);

    if (init_opts.button) {
        if (dvui.buttonIcon(
            src,
            "combobox_triangle",
            entypo.chevron_small_down,
            .{},
            .{},
            .{ .expand = .ratio, .margin = dvui.Rect.all(2), .gravity_x = 1.0, .tab_index = 0 },
        )) {
            button_clicked = true;
        }

        if (button_id == dvui.focusedWidgetIdInCurrentSubwindow()) {
            dvui.focusWidget(te.data().id, null, null);
        }
    }

    const min_width = te.textLayout.data().backgroundRect().w;

    var sug = widgetAlloc(SuggestionWidget);
    sug.init(@src(), .{
        .rs = te.data().borderRectScale(),
        .text_entry_id = te.data().id,
    }, .{ .label = .{ .text = te.getText() }, .min_size_content = .{ .w = min_width }, .padding = .{}, .border = te.data().options.borderGet() });
    if (button_clicked) {
        if (sug.willOpen()) sug.close() else sug.open();
    }

    // process events from textEntry
    const evts = dvui.events();
    for (evts) |*e| {
        if (!te.matchEvent(e)) {
            continue;
        }

        if (e.evt == .key and (e.evt.key.action == .down or e.evt.key.action == .repeat)) {
            switch (e.evt.key.code) {
                .up => {
                    e.handle(@src(), sug.menu.data());
                    if (sug.willOpen()) {
                        sug.selected_index -|= 1;
                    } else {
                        sug.open();
                    }
                },
                .down => {
                    e.handle(@src(), sug.menu.data());
                    if (sug.willOpen()) {
                        sug.selected_index += 1;
                    } else {
                        sug.open();
                    }
                },
                .escape => {
                    e.handle(@src(), sug.menu.data());
                    sug.close();
                },
                .enter => {
                    if (sug.willOpen()) {
                        e.handle(@src(), sug.menu.data());
                        sug.activate_selected = true;
                    }
                },
                else => {
                    if (sug.willOpen() and e.evt.key.action == .down) {
                        if (e.evt.key.matchBind("next_widget")) {
                            e.handle(@src(), sug.menu.data());
                            sug.close();
                        } else if (e.evt.key.matchBind("prev_widget")) {
                            e.handle(@src(), sug.menu.data());
                            sug.close();
                        }
                    }
                },
            }
        }

        if (!e.handled) {
            te.processEvent(e);
        }
    }

    if (init_opts.open_on_text_change and te.text_changed) {
        sug.open();
    }

    const focused_now = dvui.focusedWidgetIdInCurrentSubwindow() == te.data().id;
    if (init_opts.open_on_focus) {
        const focused_last_frame = dvui.dataGet(null, te.data().id, "_focused_last_frame", bool) orelse false;

        if (!focused_last_frame and focused_now) {
            sug.open();
        }

        dvui.dataSet(null, te.data().id, "_focused_last_frame", focused_now);
    }
    if (sug.willOpen() and !focused_now) {
        // if we called sug.close() it would focus the opening subwindow, but
        // we lost focus, assume the user clicked something else
        sug.menu.submenus_activated = false;
    }

    return sug;
}

pub const ComboBox = struct {
    te: *TextEntryWidget = undefined,
    sug: *SuggestionWidget = undefined,

    /// Returns index of entry if one was selected
    pub fn entries(self: *ComboBox, items: []const []const u8) ?usize {
        if (self.sug.dropped()) {
            for (items, 0..) |entry, i| {
                if (self.sug.addChoiceLabel(entry)) {
                    self.te.textSet(entry, false);
                    return i;
                }
            }
        }
        return null;
    }

    pub fn deinit(self: *ComboBox) void {
        defer if (dvui.widgetIsAllocated(self)) dvui.widgetFree(self);
        defer self.* = undefined;
        self.sug.deinit();
        self.te.deinit();
    }
};

/// Text entry widget with dropdown choices.
///
/// Call `ComboBox.entries` after this with the choices.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn comboBox(src: std.builtin.SourceLocation, init_opts: TextEntryWidget.InitOptions, opts: Options) *ComboBox {
    const combo = widgetAlloc(ComboBox);
    combo.te = widgetAlloc(TextEntryWidget);
    combo.te.init(src, init_opts, opts);

    if (combo.te.data().accesskit_node()) |ak_node| {
        AccessKit.nodeSetRole(ak_node, AccessKit.Role.editable_combo_box.asU8());
        // Accessibility TODO: Expand and collapse
    }

    combo.sug = dvui.suggestion(combo.te, .{ .button = true, .open_on_focus = false, .open_on_text_change = false, .label = .{ .text = combo.te.getText() } });
    // suggestion forwards events to textEntry, so don't call te.processEvents()
    combo.te.draw();

    return combo;
}

pub var expander_defaults: Options = .{
    .name = "Expander",
    .role = .group,
    .padding = Rect.all(4),
};

pub const ExpanderOptions = struct {
    /// true if the expander should start out expanded.
    default_expanded: bool = false,

    /// Allows storing/changing the expanded state externally.
    expanded: ?*bool = null,
};

/// Arrow icon and label that remembers if it has been clicked (expanded).
///
/// Use to divide lots of content into expandable sections.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn expander(src: std.builtin.SourceLocation, label_str: []const u8, init_opts: ExpanderOptions, opts: Options) bool {
    const options = expander_defaults.override(.{ .font = opts.themeGet().font_heading }).override(opts);

    var b = box(src, .{ .dir = .horizontal }, options);
    defer b.deinit();

    dvui.tabIndexSet(b.data().id, b.data().options.tab_index, b.data().rectScale().r);

    var expanded_storage: bool = dvui.dataGet(null, b.data().id, "__expand", bool) orelse init_opts.default_expanded;
    const expanded = init_opts.expanded orelse &expanded_storage;

    var hovered: bool = false;
    if (dvui.clicked(b.data(), .{ .hovered = &hovered })) {
        expanded.* = !expanded.*;
    }

    if (b.data().accesskit_node()) |ak_node| {
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.focus);
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.click);
    }

    b.drawBackground();
    if (b.data().visible() and b.data().id == dvui.focusedWidgetId()) {
        b.data().focusBorder();
    }

    if (expanded.*) {
        icon(@src(), "down_arrow", entypo.triangle_down, .{}, .{ .gravity_y = 0.5, .role = .none });
    } else {
        icon(
            @src(),
            "right_arrow",
            entypo.triangle_right,
            .{},
            .{ .gravity_y = 0.5, .role = .none },
        );
    }
    labelNoFmt(@src(), label_str, .{}, options.strip().override(.{ .label = .{ .for_id = b.data().id } }));

    dvui.dataSet(null, b.data().id, "__expand", expanded.*);
    // Accessibility TODO: Support expand and collapse actions, but can;t find a way to get it to work.

    return expanded.*;
}

var group_box_defaults: dvui.Options = .{
    .name = "GroupBox",
    .border = Rect.all(1),
    .padding = Rect.all(6),
    .margin = Rect.all(6),
    .corners = .all(3),
    .role = .group,
};

/// A bordered box with a heading, used to group related widgets,
/// also known as a fieldset.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn groupBox(src: std.builtin.SourceLocation, label_str: []const u8, opts: Options) *BoxWidget {
    var options = group_box_defaults.override(.{
        .label = .{ .text = label_str },
    }).override(opts);

    const text_size = options.fontGet().textSize(label_str).size;

    // Offset top margin and padding to account for label
    options.margin.?.y += @max(text_size.h / 2 - options.borderGet().y / 2, 0);
    options.padding.?.y += @max(text_size.h / 2 - options.borderGet().y / 2, 0);

    const b = widgetAlloc(BoxWidget);
    b.init(src, .{}, options);

    {
        const border = options.borderGet();
        if (border.x != border.y or border.y != border.w or border.w != border.h) {
            options.border = Rect.all(@max(border.x, border.y, border.w, border.h));
            b.data().options.border = options.border;
            dvui.log.err("groupBox {x} requires uniform borders, border width set to {d}", .{ b.data().id, options.border.?.x });
            dvui.Debug.errorOutline(b.data().rectScale().r);
        }
    }

    if (options.backgroundGet()) {
        b.drawBackground();
    }
    const label_padding: Rect = .{ .x = LabelWidget.defaults.paddingGet().x, .w = LabelWidget.defaults.paddingGet().w, .y = 0, .h = 0 };
    const label_rect: Rect = .{
        .x = 0, // Starts at padding.
        .y = -options.paddingGet().y - options.borderGet().y / 2 - text_size.h / 2,
        .w = @min(text_size.w + label_padding.x + label_padding.w, b.data().contentRect().w),
        .h = text_size.h,
    };

    if (!label_rect.empty()) {
        labelNoFmt(@src(), label_str, .{ .align_x = 0.5, .align_y = 0.5 }, options.strip().override(.{
            .rect = label_rect,
            .background = options.background,
            .corners = options.corners,
            .padding = label_padding,
        }));
    }

    // draw the border
    if (b.data().visible() and options.borderGet().nonZero()) {
        const wd = b.data();
        const rs = wd.rectScale().s;
        var path: dvui.Path.Builder = .init(dvui.currentWindow().lifo());
        defer path.deinit();

        const r = wd.borderRectScale().r.insetAll(options.borderGet().x / 2 * rs);
        const cr = options.cornersGet().scale(rs, CornerRect.Physical);
        const left_x = r.x + (options.paddingGet().x + options.borderGet().x / 2) * rs;
        const right_x = @min(
            left_x + text_size.scale(rs, Rect.Physical).w + (label_padding.x + label_padding.w) * rs,
            wd.contentRectScale().r.x + wd.contentRectScale().r.w,
        );
        path.addPoint(.{ .x = left_x, .y = r.y }); // left edge of label

        const tl = dvui.Point.Physical{ .x = r.x + cr.tl.radius(), .y = r.y + cr.tl.radius() };
        path.addArc(tl, cr.tl.radius(), std.math.pi * 1.5, std.math.pi);

        const bl = dvui.Point.Physical{ .x = r.x + cr.tl.radius(), .y = r.y + r.h - cr.tl.radius() };
        path.addArc(bl, cr.tl.radius(), std.math.pi, std.math.pi * 0.5);

        const br = dvui.Point.Physical{ .x = r.x + r.w - cr.tl.radius(), .y = r.y + r.h - cr.tl.radius() };
        path.addArc(br, cr.tl.radius(), std.math.pi * 0.5, 0);

        const tr = dvui.Point.Physical{ .x = r.x + r.w - cr.tl.radius(), .y = r.y + cr.tl.radius() };
        path.addArc(tr, cr.tl.radius(), std.math.pi * 2, std.math.pi * 1.5);

        path.addPoint(.{ .x = right_x, .y = r.y }); // right edge of label

        dvui.Path.stroke(&.{path.build()}, .{ .thickness = options.borderGet().x * rs, .color = .{ .color = dvui.themeGet().border } });
    }
    return b;
}

/// Splits area in two with a user-moveable sash between.
///
/// Automatically collapses (only shows one of the two sides) when it has less
/// than init_opts.collapsed_size space.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn paned(src: std.builtin.SourceLocation, init_opts: PanedWidget.InitOptions, opts: Options) *PanedWidget {
    var ret = widgetAlloc(PanedWidget);
    ret.init(src, init_opts, opts);
    ret.processEvents();
    return ret;
}

/// A layout tree of splits and tabbed leaves that panels can be dragged
/// between. See `DockingWidget` for usage.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn dockspace(src: std.builtin.SourceLocation, init_opts: DockingWidget.InitOptions, opts: Options) *DockingWidget {
    var ret = widgetAlloc(DockingWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

/// Show text with wrapping (optional).  Supports mouse and touch selection.
///
/// Text is added incrementally with `TextLayoutWidget.addText` or
/// `TextLayoutWidget.format`.  Each call can have different styling.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn textLayout(src: std.builtin.SourceLocation, init_opts: TextLayoutWidget.InitOptions, opts: Options) *TextLayoutWidget {
    var ret = widgetAlloc(TextLayoutWidget);
    ret.init(src, init_opts, opts);

    // can install corner widgets here
    //_ = dvui.button(@src(), "upright", .{}, .{ .gravity_x = 1.0 });

    if (ret.touchEditing()) |floating_widget| {
        defer floating_widget.deinit();
        ret.touchEditingMenu();
    }

    ret.processEvents();

    // call addText() any number of times

    // can call addTextDone() (will be called automatically if you don't)
    return ret;
}

/// Context menu activated by mouse right click and touch "long press" (0.5s),
/// at the pointer, and by the keys of the keybind "context_menu" (the Menu key
/// and Shift+F10) where the focused widget lies within the rect, under that
/// widget.  As the menu closes, the focus goes back to the widget that had it
/// as the menu opened.
///
/// Pass a screen space pixel rect in `init_opts`, then `.activePoint()` says
/// whether to show a menu.
///
/// The menu code should happen before `.deinit()`, but don't put regular widgets
/// directly inside Context.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn context(src: std.builtin.SourceLocation, init_opts: ContextWidget.InitOptions, opts: Options) *ContextWidget {
    var ret = widgetAlloc(ContextWidget);
    ret.init(src, init_opts, opts);
    ret.processEvents();
    return ret;
}

/// Show a floating text tooltip as long as the mouse is inside init_opts.active_rect.
///
/// Use init_opts.interactive = true to allow mouse interaction with the
/// tooltip contents.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn tooltip(src: std.builtin.SourceLocation, init_opts: FloatingTooltipWidget.InitOptions, comptime fmt: []const u8, fmt_args: anytype, opts: Options) void {
    var tt: dvui.FloatingTooltipWidget = undefined;
    const defaults: Options = .{
        .role = .tooltip,
        .padding = Rect.all(6),
    };
    const options = defaults.override(opts);
    tt.init(src, init_opts, options);
    if (tt.shown()) {
        var tl2 = dvui.textLayout(@src(), .{}, options.strip());
        tl2.format(fmt, fmt_args, .{});
        tl2.deinit();
        if (tt.data().accesskit_node()) |ak_node| {
            var str_builder: std.Io.Writer.Allocating = .init(currentWindow().arena());
            str_builder.writer.print(fmt, fmt_args) catch {};
            AccessKit.nodeSetLabel(ak_node, str_builder.toOwnedSliceSentinel(0) catch "");
        }
    }
    tt.deinit();
}

/// Turns off normal tab navigation.  Use for things where tab should go to the
/// group as a whole, but within the group focus moves via key up/left/down/right.
///
/// See `radioGroup`.
///
/// Widgets inside the group are ordered by their Options.tab_index.
///
/// FocusGroupWidget does no layout.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn focusGroup(src: std.builtin.SourceLocation, init_opts: FocusGroupWidget.InitOptions, opts: Options) *FocusGroupWidget {
    const defaults: Options = .{ .role = .group };
    var ret = widgetAlloc(FocusGroupWidget);
    ret.init(src, init_opts, defaults.override(opts));
    return ret;
}

/// `focusGroup` where the default role is "radio_group".
pub fn radioGroup(src: std.builtin.SourceLocation, init_opts: FocusGroupWidget.InitOptions, opts: Options) *FocusGroupWidget {
    const defaults: Options = .{ .role = .radio_group };
    return focusGroup(src, init_opts, defaults.override(opts));
}

/// Shim to make widget ids unique.
///
/// Useful when you wrap some widgets into a function, but that function does
/// not have a parent widget.  See makeLabels() in src/Examples.zig
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn virtualParent(src: std.builtin.SourceLocation, opts: Options) *VirtualParentWidget {
    var ret = widgetAlloc(VirtualParentWidget);
    ret.init(src, opts);
    return ret;
}

/// Lays out children according to gravity anywhere inside.  Useful to overlap
/// children.
///
/// See `box`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn overlay(src: std.builtin.SourceLocation, opts: Options) *OverlayWidget {
    var ret = widgetAlloc(OverlayWidget);
    ret.init(src, opts);
    ret.drawBackground();
    return ret;
}

/// Box that packs children with gravity 0 or 1, or anywhere with gravity
/// between (0,1).
///
/// A child with gravity between (0,1) in dir direction is not packed, and
/// instead positioned in the whole box area, like `overlay`.
///
/// A child with gravity 0 or 1 in dir direction is packed either at the start
/// (gravity 0) or end (gravity 1).
///
/// Extra space is allocated evenly to all packed children expanded in dir
/// direction.
///
/// If init_opts.equal_space is true, all packed children get equal space.
///
/// See `flexbox`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn box(src: std.builtin.SourceLocation, init_opts: BoxWidget.InitOptions, opts: Options) *BoxWidget {
    var ret = widgetAlloc(BoxWidget);
    ret.init(src, init_opts, opts);
    ret.drawBackground();
    return ret;
}

/// Box laying out children horizontally, making new rows as needed.
///
/// See `box`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn flexbox(src: std.builtin.SourceLocation, init_opts: FlexBoxWidget.InitOptions, opts: Options) *FlexBoxWidget {
    var ret = widgetAlloc(FlexBoxWidget);
    ret.init(src, init_opts, opts);
    ret.drawBackground();
    return ret;
}

pub fn cache(src: std.builtin.SourceLocation, init_opts: CacheWidget.InitOptions, opts: Options) *CacheWidget {
    var ret = widgetAlloc(CacheWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

pub fn cacheSize(src: std.builtin.SourceLocation, init_opts: CacheSizeWidget.InitOptions, opts: Options) *CacheSizeWidget {
    var ret = widgetAlloc(CacheSizeWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

pub fn reorder(src: std.builtin.SourceLocation, init_opts: ReorderWidget.InitOptions, opts: Options) *ReorderWidget {
    var ret = widgetAlloc(ReorderWidget);
    ret.init(src, init_opts, opts);
    ret.processEvents();
    return ret;
}

pub fn scrollArea(src: std.builtin.SourceLocation, init_opts: ScrollAreaWidget.InitOpts, opts: Options) *ScrollAreaWidget {
    var ret = widgetAlloc(ScrollAreaWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

pub fn grid(src: std.builtin.SourceLocation, init_opts: GridWidget.InitOptions, opts: Options) *GridWidget {
    const ret = widgetAlloc(GridWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

/// Widget for making thin lines to visually separate other widgets.  Use
/// .min_size_content to control size.  Good for horizontal rule (or vertical).
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn separator(src: std.builtin.SourceLocation, opts: Options) WidgetData {
    const defaults: Options = .{
        .name = "Separator",
        .background = true,
        .color_fill = .{ .color = dvui.themeGet().border },
        .min_size_content = .{ .w = 1, .h = 1 },
    };

    var wd = WidgetData.init(src, .{}, defaults.override(opts));
    wd.register();
    wd.borderAndBackground(.{});
    wd.minSizeSetAndRefresh();
    wd.minSizeReportToParent();
    return wd;
}

/// Empty widget used to take up space with .min_size_content.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn spacer(src: std.builtin.SourceLocation, opts: Options) WidgetData {
    const defaults: Options = .{ .name = "Spacer" };
    var wd = WidgetData.init(src, .{}, defaults.override(opts));
    wd.register();
    wd.borderAndBackground(.{});
    wd.minSizeSetAndRefresh();
    wd.minSizeReportToParent();
    return wd;
}

pub const SpinnerOptions = struct {
    /// Length of spinner animation in seconds.
    duration: f32 = 3.0,
};

/// Spinner that animates to show activity.  Pushes framerate to maximum.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn spinner(src: std.builtin.SourceLocation, init_opts: SpinnerOptions, opts: Options) void {
    var defaults: Options = .{
        .name = "Spinner",
        .min_size_content = .{ .w = 50, .h = 50 },
    };
    const options = defaults.override(opts);
    var wd = WidgetData.init(src, .{}, options);
    wd.register();
    wd.minSizeSetAndRefresh();
    wd.minSizeReportToParent();

    if (wd.rect.empty()) {
        return;
    }

    const rs = wd.contentRectScale();
    const r = rs.r;

    const t = animationRepeat(wd.id, "_spinner", .{ .end_time = @intFromFloat(init_opts.duration * std.time.us_per_s) }) orelse return;

    var path: Path.Builder = .init(dvui.currentWindow().lifo());
    defer path.deinit();

    const full_circle = 2 * std.math.pi;
    // start begins fast, speeding away from end
    const start = full_circle * easing.outSine(t);
    // end begins slow, catching up to start
    const end = full_circle * easing.inSine(t);

    path.addArc(r.center(), @min(r.w, r.h) / 3, start, end);
    dvui.Path.stroke(&.{path.build()}, .{ .thickness = 3.0 * rs.s, .color = .{ .color = options.color(.text).toColor() } });
}

pub fn scale(src: std.builtin.SourceLocation, init_opts: ScaleWidget.InitOptions, opts: Options) *ScaleWidget {
    var ret = widgetAlloc(ScaleWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

pub fn tabs(src: std.builtin.SourceLocation, init_opts: TabsWidget.InitOptions, opts: Options) *TabsWidget {
    var ret = widgetAlloc(TabsWidget);
    ret.init(src, init_opts, opts);
    return ret;
}

pub fn menu(src: std.builtin.SourceLocation, dir: enums.Direction, opts: Options) *MenuWidget {
    var ret = widgetAlloc(MenuWidget);
    ret.init(src, .{ .dir = dir }, opts);
    return ret;
}

pub fn menuItemLabel(src: std.builtin.SourceLocation, label_str: []const u8, init_opts: MenuItemWidget.InitOptions, opts: Options) ?Rect.Natural {
    var mi = menuItem(src, init_opts, opts);

    const labelopts = mi.style().strip().override(.{ .label = .{ .for_id = mi.data().id } });

    var ret: ?Rect.Natural = null;
    if (mi.activeRect()) |r| {
        ret = r;
    }

    labelNoFmt(@src(), label_str, .{}, labelopts);

    mi.deinit();

    return ret;
}

pub fn menuItemIcon(src: std.builtin.SourceLocation, name: []const u8, tvg_bytes: []const u8, init_opts: MenuItemWidget.InitOptions, opts: Options) ?Rect.Natural {
    var mi = menuItem(src, init_opts, opts);

    // pass min_size_content through to the icon so that it will figure out the
    // min width based on the height
    var iconopts = opts.strip().override(.{ .gravity_x = 0.5, .gravity_y = 0.5, .min_size_content = opts.min_size_content, .expand = .ratio, .color_text = opts.color_text });

    var ret: ?Rect.Natural = null;
    if (mi.activeRect()) |r| {
        ret = r;
    }

    if (mi.show_active) {
        iconopts.style = .highlight;
    }

    icon(@src(), name, tvg_bytes, .{}, iconopts);

    mi.deinit();

    return ret;
}

pub fn menuItem(src: std.builtin.SourceLocation, init_opts: MenuItemWidget.InitOptions, opts: Options) *MenuItemWidget {
    var ret = widgetAlloc(MenuItemWidget);
    ret.init(src, init_opts, opts);
    ret.processEvents();
    ret.drawBackground();
    return ret;
}

pub const LinkOptions = struct {
    /// url navigated to when clicked
    url: []const u8,

    /// label shown to user - if null, uses url
    label: ?[]const u8 = null,
};

/// A label that calls `openURL` when clicked.
pub fn link(src: std.builtin.SourceLocation, init_opts: LinkOptions, opts: Options) void {
    const defaults: Options = .{ .color_text = .{ .color = dvui.themeGet().focus }, .font = dvui.Font.theme(.body).withUnderline(.{}) };
    var click_event: dvui.Event.EventTypes = undefined;
    if (dvui.labelClick(src, "{s}", .{init_opts.label orelse init_opts.url}, .{ .click_event = &click_event }, defaults.override(opts))) {
        const new_window = (click_event == .mouse and (click_event.mouse.button == .middle or click_event.mouse.mod.matchBind("ctrl/cmd")));
        _ = dvui.openURL(.{ .url = init_opts.url, .new_window = new_window });
    }
}

pub const LabelClickOptions = struct {
    label_opts: LabelWidget.InitOptions = .{},
    click_event: ?*Event.EventTypes = null,
};

/// A clickable label.  See `link`.
/// Returns true if it's been clicked.
pub fn labelClick(src: std.builtin.SourceLocation, comptime fmt: []const u8, args: anytype, init_opts: LabelClickOptions, opts: Options) bool {
    const defaults: Options = .{ .name = "LabelClick", .role = .link };
    var lw: LabelWidget = undefined;
    lw.init(src, fmt, args, init_opts.label_opts, defaults.override(opts));
    // draw border and background

    dvui.tabIndexSet(lw.data().id, lw.data().options.tab_index, lw.data().rectScale().r);

    var ret = false;
    if (dvui.clickedEx(lw.data(), .{ .buttons = .any })) |click_event| {
        ret = true;
        if (init_opts.click_event) |ce| ce.* = click_event;
    }

    // draw text
    lw.draw();

    // draw an accent border if we are focused
    if (lw.data().id == dvui.focusedWidgetId()) {
        lw.data().focusBorder();
    }

    if (lw.data().accesskit_node()) |ak_node| {
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.click);
    }

    // done with lw, have it report min size to parent
    lw.deinit();

    return ret;
}

/// Format and display a label.
///
/// See `labelEx` and `labelNoFmt`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn label(src: std.builtin.SourceLocation, comptime fmt: []const u8, args: anytype, opts: Options) void {
    var lw: LabelWidget = undefined;
    lw.init(src, fmt, args, .{}, opts);
    lw.draw();
    lw.deinit();
}

/// Format and display a label with extra label options.
///
/// See `label` and `labelNoFmt`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn labelEx(src: std.builtin.SourceLocation, comptime fmt: []const u8, args: anytype, init_opts: LabelWidget.InitOptions, opts: Options) void {
    var lw: LabelWidget = undefined;
    lw.init(src, fmt, args, init_opts, opts);
    lw.draw();
    lw.deinit();
}

/// Display a label (no formatting) with extra label options.
///
/// See `label` and `labelEx`.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn labelNoFmt(src: std.builtin.SourceLocation, str: []const u8, init_opts: LabelWidget.InitOptions, opts: Options) void {
    var lw: LabelWidget = undefined;
    lw.initNoFmt(src, str, init_opts, opts);
    lw.draw();
    lw.deinit();
}

/// Display an icon rasterized lazily from tvg_bytes.
///
/// See `buttonIcon` and `buttonLabelAndIcon`.
///
/// icon_opts controls the rasterization, and opts.color_text is multiplied in
/// the shader.  If icon_opts is the default, then the text color is multiplied
/// in the shader even if not passed in opts.
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn icon(src: std.builtin.SourceLocation, name: []const u8, tvg_bytes: []const u8, icon_opts: IconRenderOptions, opts: Options) void {
    var iw: IconWidget = undefined;
    iw.init(src, name, tvg_bytes, icon_opts, opts);
    iw.draw();
    iw.deinit();
}

pub const ImageInitOptions = struct {
    /// Copies Options.Expand and adds cover
    pub const Shrink = enum {
        none,
        horizontal,
        vertical,
        both,
        ratio,
        cover,
    };

    /// Data to create the texture.
    source: ImageSource,

    /// If min size is larger than the rect we got, how to shrink it:
    /// - null => use expand setting
    /// - none => crop
    /// - horizontal => crop height, fit width
    /// - vertical => crop width, fit height
    /// - both => fit in rect ignoring aspect ratio
    /// - ratio => fit in rect maintaining aspect ratio
    shrink: ?Shrink = null,

    /// What portion of the underlying image to show [0-1].  Note the w/h is a
    /// distance from x/y, so to flip horizontally use:
    /// .{ .x = 1, .y = 0, .w = -1, .h = 1 }
    uv: Rect = .{ .w = 1, .h = 1 },
};

/// Show raster image.  dvui will handle texture creation/destruction for you,
/// unless the source is .texture.  See ImageSource.InvalidationStrategy.
/// Please pass the .label option to add accessibility text to the image.
///
/// See `imageSize`.
///
/// Pass .expand = .both and .shrink = .cover to get the effect of css "object-fit: cover"
///
/// Only valid between `Window.begin`and `Window.end`.
pub fn image(src: std.builtin.SourceLocation, init_opts: ImageInitOptions, opts: Options) WidgetData {
    const options = (Options{ .name = "image", .role = .image }).override(opts);

    var size = Size{};
    if (options.min_size_content) |msc| {
        // user gave us a min size, use it
        size = msc;
    } else {
        // user didn't give us one, use natural size
        size = dvui.imageSize(init_opts.source) catch .{ .w = 10, .h = 10 };
    }

    var e = options.expandGet();

    // We will handle expand .ratio below
    var wd = WidgetData.init(src, .{}, options.override(.{ .min_size_content = size, .expand = if (e == .ratio) .both else null }));
    wd.register();

    const cr = wd.contentRect();
    const ms = wd.options.min_size_contentGet();

    const s: ImageInitOptions.Shrink = init_opts.shrink orelse switch (e) {
        .none => .none,
        .horizontal => .horizontal,
        .vertical => .vertical,
        .both => .both,
        .ratio => .ratio,
    };

    if (e == .ratio and (ms.w > cr.w or ms.h > cr.h)) {
        // expand .ratio causes placeIn to expand OR contract, so limit here to only expansion
        e = .none;
    }

    const g = wd.options.gravityGet();
    var rect = dvui.placeIn(cr, ms, e, g);

    if (s == .cover and (e == .both or (ms.w > cr.w and ms.h > cr.h))) {
        // expand .both and shrink .cover is special case that means enlarge or shrink to cover
        if (ms.w > 0 and ms.h > 0 and cr.w > 0 and cr.h > 0) {
            const max_mult = @max(cr.w / ms.w, cr.h / ms.h);

            rect.w = ms.w * max_mult;
            rect.x -= g.x * (rect.w - cr.w);
            rect.h = ms.h * max_mult;
            rect.y -= g.y * (rect.h - cr.h);
        }
    } else if (s == .ratio and (ms.w > cr.w or ms.h > cr.h)) {
        rect = dvui.placeIn(cr, ms, .ratio, g);
    } else {
        if (ms.w > cr.w and s != .horizontal and s != .both) {
            rect.w = ms.w;
            rect.x -= g.x * (ms.w - cr.w);
        }

        if (ms.h > cr.h and s != .vertical and s != .both) {
            rect.h = ms.h;
            rect.y -= g.y * (ms.h - cr.h);
        }
    }

    var old_clip: ?dvui.Rect.Physical = null;
    if (rect.w > cr.w or rect.h > cr.h) old_clip = dvui.clip(wd.backgroundRectScale().r);
    defer if (old_clip) |oc| dvui.clipSet(oc);

    // rect is the content rect, so expand to the whole rect
    wd.rectSet(rect.outset(wd.options.paddingGet()).outset(wd.options.borderGet()).outset(wd.options.marginGet()));

    var renderBackground: ?Color = if (wd.options.backgroundGet()) wd.options.color(.fill).toColor() else null;

    if (wd.options.rotationGet() == 0.0) {
        wd.borderAndBackground(.{});
        renderBackground = null;
    } else {
        if (wd.options.borderGet().nonZero()) {
            dvui.log.debug("image {x} can't render border while rotated\n", .{wd.id});
        }
    }
    const render_tex_opts = RenderTextureOptions{
        .rotation = wd.options.rotationGet(),
        .corners = wd.options.cornersGet(),
        .uv = init_opts.uv,
        .background_color = renderBackground,
    };
    const content_rs = wd.contentRectScale();
    renderImage(init_opts.source, content_rs, render_tex_opts) catch |err| logError(@src(), err, "Could not render image {?s} at {}", .{ opts.name, content_rs });
    wd.minSizeSetAndRefresh();
    wd.minSizeReportToParent();

    // debugging help
    //const oc = dvui.clipGet();
    //defer dvui.clipSet(oc);
    //dvui.clipSet(dvui.windowRectPixels());
    //wd.rectScale().r.stroke(.{}, .{ .after = true, .thickness = 2.0, .color = if (old_clip != null) .red else .green });

    return wd;
}

pub fn debugFontAtlases(src: std.builtin.SourceLocation, opts: Options) void {
    const cw = currentWindow();

    var width: u32 = 0;
    var height: u32 = 0;
    var it = cw.fonts.cache.iterator();
    while (it.next()) |kv| {
        const texture_atlas = kv.value_ptr.getTextureAtlas(cw.gpa, cw.backend) catch |err| {
            dvui.logError(@src(), err, "Could not get texture atlast for '{s}' at height {d}", .{ kv.value_ptr.name, kv.value_ptr.height });
            continue;
        };
        width = @max(width, texture_atlas.width);
        height += texture_atlas.height;
    }

    const sizePhys: Size.Physical = .{ .w = @floatFromInt(width), .h = @floatFromInt(height) };

    const ss = parentGet().screenRectScale(Rect{}).s;
    const size = sizePhys.scale(1.0 / ss, Size);

    var wd = WidgetData.init(src, .{}, opts.override(.{ .name = "debugFontAtlases", .min_size_content = size }));
    wd.register();

    wd.borderAndBackground(.{});

    var rs = wd.parent.screenRectScale(placeIn(wd.contentRect(), size, .none, opts.gravityGet()));
    const color = opts.color(.text).toColor();

    it = cw.fonts.cache.iterator();
    while (it.next()) |kv| {
        const texture_atlas = kv.value_ptr.getTextureAtlas(cw.gpa, cw.backend) catch continue;
        rs.r = rs.r.toSize(.{
            .w = @floatFromInt(texture_atlas.width),
            .h = @floatFromInt(texture_atlas.height),
        });
        renderTexture(texture_atlas, rs, .{ .colormod = color }) catch |err| {
            logError(@src(), err, "Could not render font atlast for '{s}'", .{kv.value_ptr.name});
        };
        rs.r.y += rs.r.h;
    }

    wd.minSizeSetAndRefresh();
    wd.minSizeReportToParent();
}

pub fn button(src: std.builtin.SourceLocation, label_str: []const u8, init_opts: ButtonWidget.InitOptions, opts: Options) bool {
    // initialize widget and get rectangle from parent and make ourselves the new parent
    var bw: ButtonWidget = undefined;
    bw.init(src, init_opts, opts);

    // process events (mouse and keyboard)
    bw.processEvents();

    // draw background/border
    bw.drawBackground();

    // use pressed text color if desired
    const click = bw.clicked();

    // this child widget:
    // - has bw as parent
    // - gets a rectangle from bw
    // - draws itself
    // - reports its min size to bw
    labelNoFmt(@src(), label_str, .{ .align_x = 0.5, .align_y = 0.5 }, opts.strip().override(bw.style()).override(.{ .gravity_x = 0.5, .gravity_y = 0.5 }));

    // draw focus
    bw.drawFocus();

    // restore previous parent
    // send our min size to parent
    bw.deinit();

    return click;
}

pub fn buttonIcon(src: std.builtin.SourceLocation, name: []const u8, tvg_bytes: []const u8, init_opts: ButtonWidget.InitOptions, icon_opts: IconRenderOptions, opts: Options) bool {
    // set label on the button and clear role on icon so they don't duplicate
    const defaults = Options{ .padding = Rect.all(4), .label = .{ .text = name } };
    var bw: ButtonWidget = undefined;
    bw.init(src, init_opts, defaults.override(opts));
    bw.processEvents();
    bw.drawBackground();

    // When someone passes min_size_content to buttonIcon, they want the icon
    // to be that size, so we pass it through.
    icon(
        @src(),
        name,
        tvg_bytes,
        icon_opts,
        opts.strip().override(bw.style()).override(.{ .gravity_x = 0.5, .gravity_y = 0.5, .min_size_content = opts.min_size_content, .expand = .ratio, .color_text = opts.color_text, .role = .none }),
    );

    const click = bw.clicked();
    bw.drawFocus();
    bw.deinit();
    return click;
}

pub const ButtonLabelAndIconOptions = struct {
    button_opts: ButtonWidget.InitOptions = .{},
    label: []const u8,
    tvg_bytes: []const u8,
    icon_first: bool = false,
    // Best practice is to supply an icon label for accessibility.
    icon_label: ?[]const u8 = null,
};

pub fn buttonLabelAndIcon(src: std.builtin.SourceLocation, combined_opts: ButtonLabelAndIconOptions, opts: Options) bool {
    // initialize widget and get rectangle from parent and make ourselves the new parent
    var bw: ButtonWidget = undefined;
    bw.init(src, combined_opts.button_opts, opts);

    // process events (mouse and keyboard)
    bw.processEvents();
    const options = opts.strip().override(bw.style()).override(.{ .gravity_y = 0.5 });

    // draw background/border
    bw.drawBackground();
    {
        var outer_hbox = box(src, .{ .dir = .horizontal }, .{ .expand = .horizontal, .gravity_y = 0.5 });
        defer outer_hbox.deinit();
        icon(@src(), combined_opts.icon_label orelse combined_opts.label, combined_opts.tvg_bytes, .{}, options.strip().override(.{ .gravity_x = if (combined_opts.icon_first) 0.0 else 1.0, .color_text = opts.color_text }));
        labelEx(@src(), "{s}", .{combined_opts.label}, .{ .align_x = 0.5 }, options.strip().override(.{ .expand = .both }));
    }

    const click = bw.clicked();

    bw.drawFocus();

    bw.deinit();
    return click;
}

pub var slider_defaults: Options = .{
    .name = "Slider",
    .role = .slider,
    .padding = Rect.all(2),
    .min_size_content = .{ .w = 20, .h = 20 },
    .style = .control,
};

pub const SliderInitOptions = struct {
    fraction: *f32,

    dir: enums.Direction = .horizontal,

    /// Color of the left/top side of the slider.  If null, uses Theme.highlight.fill
    color_bar: ?Color = null,
};

/// returns true if fraction (0-1) was changed
pub fn slider(src: std.builtin.SourceLocation, init_opts: SliderInitOptions, opts: Options) bool {
    std.debug.assert(init_opts.fraction.* >= 0);
    std.debug.assert(init_opts.fraction.* <= 1);

    const options = slider_defaults.override(opts);

    var b = box(src, .{ .dir = init_opts.dir }, options);
    defer b.deinit();

    if (b.data().accesskit_node()) |ak_node| {
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.focus);
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.set_value);
        AccessKit.nodeSetOrientation(ak_node, switch (init_opts.dir) {
            .vertical => AccessKit.Orientation.vertical,
            .horizontal => AccessKit.Orientation.horizontal,
        });
        AccessKit.nodeSetNumericValue(ak_node, init_opts.fraction.*);
        AccessKit.nodeSetMinNumericValue(ak_node, 0);
        AccessKit.nodeSetMaxNumericValue(ak_node, 1);
        AccessKit.nodeSetNumericValueStep(ak_node, 0.01);
        AccessKit.nodeSetNumericValueJump(ak_node, 0.10);
    }

    tabIndexSet(b.data().id, options.tab_index, b.data().rectScale().r);

    var hovered: bool = false;
    var ret = false;

    const br = b.data().contentRect();
    const knobsize = @min(br.w, br.h);
    const track = switch (init_opts.dir) {
        .horizontal => Rect{ .x = knobsize / 2, .y = br.h / 2 - 2, .w = br.w - knobsize, .h = 4 },
        .vertical => Rect{ .x = br.w / 2 - 2, .y = knobsize / 2, .w = 4, .h = br.h - knobsize },
    };

    const trackrs = b.widget().screenRectScale(track);

    const rs = b.data().contentRectScale();
    const evts = events();
    for (evts) |*e| {
        if (!eventMatch(e, .{ .id = b.data().id, .r = rs.r }))
            continue;

        switch (e.evt) {
            .mouse => |me| {
                var p: ?Point.Physical = null;
                if (me.action == .focus) {
                    e.handle(@src(), b.data());
                    focusWidget(b.data().id, null, e.num);
                } else if (me.action == .press and me.button.pointer()) {
                    // capture
                    captureMouse(b.data(), e.num);
                    e.handle(@src(), b.data());
                    p = me.p;
                } else if (me.action == .release and me.button.pointer() and captured(b.data().id)) {
                    // stop capture
                    captureMouse(null, e.num);
                    dragEnd(me.button);
                    e.handle(@src(), b.data());
                } else if (me.action == .motion and captured(b.data().id)) {
                    // handle only if we have capture
                    e.handle(@src(), b.data());
                    p = me.p;
                } else if (me.action == .position) {
                    dvui.cursorSet(.arrow);
                    hovered = true;
                }

                if (p) |pp| {
                    var min: f32 = undefined;
                    var max: f32 = undefined;
                    switch (init_opts.dir) {
                        .horizontal => {
                            min = trackrs.r.x;
                            max = trackrs.r.x + trackrs.r.w;
                        },
                        .vertical => {
                            min = 0;
                            max = trackrs.r.h;
                        },
                    }

                    if (max > min) {
                        const v = if (init_opts.dir == .horizontal) pp.x else (trackrs.r.y + trackrs.r.h - pp.y);
                        init_opts.fraction.* = (v - min) / (max - min);
                        init_opts.fraction.* = @max(0, @min(1, init_opts.fraction.*));
                        ret = true;
                    }
                }
            },
            .key => |ke| {
                if (ke.action == .down or ke.action == .repeat) {
                    switch (ke.code) {
                        .left, .down => |ld| {
                            if ((ld == .left and init_opts.dir == .horizontal) or
                                (ld == .down and init_opts.dir == .vertical))
                            {
                                e.handle(@src(), b.data());
                                init_opts.fraction.* = @max(0, @min(1, init_opts.fraction.* - 0.05));
                                ret = true;
                            }
                        },
                        .right, .up => |ru| {
                            if ((ru == .right and init_opts.dir == .horizontal) or
                                (ru == .up and init_opts.dir == .vertical))
                            {
                                e.handle(@src(), b.data());
                                init_opts.fraction.* = @max(0, @min(1, init_opts.fraction.* + 0.05));
                                ret = true;
                            }
                        },
                        else => {},
                    }
                }
            },
            .text => |te| {
                switch (te.action) {
                    .value => |set| blk: {
                        e.handle(@src(), b.data());
                        const value: f32 = std.fmt.parseFloat(f32, set.txt) catch break :blk;
                        init_opts.fraction.* = std.math.clamp(value, 0.0, 1.0);
                    },
                    else => {},
                }
            },
            else => {},
        }
    }

    const perc = @max(0, @min(1, init_opts.fraction.*));

    var part = trackrs.r;
    switch (init_opts.dir) {
        .horizontal => part.w *= perc,
        .vertical => {
            const h = part.h * (1 - perc);
            part.y += h;
            part.h = trackrs.r.h - h;
        },
    }
    if (b.data().visible()) {
        part.fill(options.cornersGet().scale(trackrs.s, CornerRect.Physical), .{ .color = .{ .color = init_opts.color_bar orelse dvui.themeGet().color(.highlight, .fill) }, .fade = 1.0 });
    }

    switch (init_opts.dir) {
        .horizontal => {
            part.x = part.x + part.w;
            part.w = trackrs.r.w - part.w;
        },
        .vertical => {
            part = trackrs.r;
            part.h *= (1 - perc);
        },
    }
    if (b.data().visible()) {
        part.fill(options.cornersGet().scale(trackrs.s, CornerRect.Physical), .{ .color = options.color(.fill), .fade = 1.0 });
    }

    const knobRect = switch (init_opts.dir) {
        .horizontal => Rect{ .x = (br.w - knobsize) * perc, .w = knobsize, .h = knobsize },
        .vertical => Rect{ .y = (br.h - knobsize) * (1 - perc), .w = knobsize, .h = knobsize },
    };

    const hover_t = hoverFade(b.data().id, hovered);
    const fill_color: ColorOrGradient = if (captured(b.data().id))
        options.color(.fill_press)
    else
        options.color(.fill).lerp(options.color(.fill_hover), hover_t);

    var knob: BoxWidget = undefined;
    knob.init(@src(), .{ .dir = .horizontal }, .{ .rect = knobRect, .padding = .{}, .margin = .{}, .background = true, .border = Rect.all(1), .corners = .all(100), .color_fill = fill_color });

    knob.drawBackground();
    if (b.data().id == focusedWidgetId()) {
        knob.data().focusBorder();
    }
    knob.deinit();

    if (ret) {
        refresh(null, @src(), b.data().id);
    }

    return ret;
}

pub var slider_entry_defaults: Options = .{
    .name = "SliderEntry",
    .role = .slider,
    .margin = Rect.all(4),
    .corners = .all(2),
    .padding = Rect.all(2),
    .background = true,
    // min size calculated from font
    .style = .control,
};

pub const SliderEntryInitOptions = struct {
    value: *f32,
    min: ?f32 = null,
    max: ?f32 = null,
    interval: ?f32 = null,
    label: ?[]const u8 = null,
};

/// Combines a slider and a text entry box on key press.  Displays value on top of slider.
///
/// Returns true if value was changed.
pub fn sliderEntry(src: std.builtin.SourceLocation, comptime label_fmt: ?[]const u8, init_opts: SliderEntryInitOptions, opts: Options) bool {

    // This widget swaps between either a slider with a label or a text entry.
    // The tricky part of this is maintaining focus.  Strategy is a containing
    // box that will keep focus, and forward events to the text entry.
    //
    // We are keeping this simple by only swapping between slider and textEntry
    // on a frame boundary.

    const exp_min_change = 0.1;
    const exp_stretch = 0.02;
    const key_percentage = 0.05;

    var options = slider_entry_defaults.min_sizeM(10, 1).override(opts);

    var ret = false;
    var hover = false;
    var b: BoxWidget = undefined;
    b.init(src, .{ .dir = .horizontal }, options);
    defer b.deinit();

    if (b.data().accesskit_node()) |ak_node| {
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.focus);
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.set_value);
        AccessKit.nodeSetNumericValue(ak_node, init_opts.value.*);
        AccessKit.nodeSetOrientation(ak_node, AccessKit.Orientation.horizontal);
        if (init_opts.min) |min| AccessKit.nodeSetMinNumericValue(ak_node, min);
        if (init_opts.max) |max| AccessKit.nodeSetMaxNumericValue(ak_node, max);

        if (init_opts.min != null and init_opts.max != null) {
            const delta = init_opts.max.? - init_opts.min.?;
            AccessKit.nodeSetNumericValueStep(ak_node, delta / 100);
            AccessKit.nodeSetNumericValueJump(ak_node, delta / 10);
        } else {
            AccessKit.nodeSetNumericValueStep(ak_node, 1);
            AccessKit.nodeSetNumericValueJump(ak_node, 10);
        }
    }

    tabIndexSet(b.data().id, options.tab_index, b.data().rectScale().r);

    const br = b.data().contentRect();
    const knobsize = @min(br.w, br.h);
    const rs = b.data().contentRectScale();

    var text_mode = dataGet(null, b.data().id, "_text_mode", bool) orelse false;

    // must call dataGet/dataSet on these every frame to prevent them from
    // getting purged
    _ = dataGet(null, b.data().id, "_start_x", f32);
    _ = dataGet(null, b.data().id, "_start_v", f32);

    if (text_mode) {
        var te_buf = dataGetSlice(null, b.data().id, "_buf", []u8) orelse blk: {
            var buf: [20]u8 = @splat(0);
            _ = std.fmt.bufPrintSentinel(&buf, "{d:0.3}", .{init_opts.value.*}, 0) catch {};
            dataSetSlice(null, b.data().id, "_buf", &buf);
            break :blk dataGetSlice(null, b.data().id, "_buf", []u8).?;
        };

        // pass 0 for tab_index so you can't tab to TextEntry
        var te: TextEntryWidget = undefined;
        te.init(@src(), .{ .text = .{ .buffer = te_buf } }, options.strip().override(.{ .min_size_content = .{}, .expand = .both, .tab_index = 0 }));

        if (firstFrame(te.data().id)) {
            var sel = te.textLayout.selection;
            sel.start = 0;
            sel.cursor = 0;
            sel.end = std.math.maxInt(usize);
        }

        var new_val: ?f32 = null;

        const evts = events();
        for (evts) |*e| {
            if (!text_mode) {
                // if we are switching out of text mode, skip processing any
                // remaining events
                continue;
            }

            // te.matchEvent could be passively listening to events, so don't
            // short-circuit it
            const match1 = eventMatch(e, .{ .id = b.data().id, .r = rs.r });
            const match2 = te.matchEvent(e);

            if (!match1 and !match2)
                continue;

            if (e.evt == .key and e.evt.key.action == .down and e.evt.key.code == .enter) {
                e.handle(@src(), b.data());
                text_mode = false;
                new_val = std.fmt.parseFloat(f32, te_buf[0..te.len]) catch null;
            }

            if (e.evt == .key and e.evt.key.action == .down and e.evt.key.code == .escape) {
                e.handle(@src(), b.data());
                text_mode = false;
                // don't set new_val, we are escaping
            }

            // don't want TextEntry to get focus
            if (e.evt == .mouse and e.evt.mouse.action == .focus) {
                e.handle(@src(), b.data());
                focusWidget(b.data().id, null, e.num);
            }

            if (!e.handled) {
                te.processEvent(e);
            }
        }

        if (b.data().id == focusedWidgetId()) {
            dvui.wantTextInput(b.data().borderRectScale().r.toNatural());
        } else {

            // we lost focus
            text_mode = false;
            new_val = std.fmt.parseFloat(f32, te_buf[0..te.len]) catch null;
        }

        if (!text_mode) {
            refresh(null, @src(), b.data().id);

            if (new_val) |*nv| {
                if (init_opts.min) |min| nv.* = @max(min, nv.*);
                if (init_opts.max) |max| nv.* = @min(max, nv.*);

                init_opts.value.* = nv.*;
                ret = true;
            }
        }

        te.draw();
        te.drawCursor();
        te.deinit();
    } else {

        // show slider and label
        const trackrs = b.widget().screenRectScale(.{ .x = knobsize / 2, .w = br.w - knobsize });
        const min_x = trackrs.r.x;
        const max_x = trackrs.r.x + trackrs.r.w;
        const px_scale = trackrs.s;

        const evts = events();
        for (evts) |*e| {
            if (!eventMatch(e, .{ .id = b.data().id, .r = rs.r }))
                continue;

            switch (e.evt) {
                .mouse => |me| {
                    var p: ?Point.Physical = null;
                    if (me.action == .focus) {
                        e.handle(@src(), b.data());
                        focusWidget(b.data().id, null, e.num);
                    } else if (me.action == .press and me.button.pointer()) {
                        e.handle(@src(), b.data());
                        if (me.mod.matchBind("ctrl/cmd")) {
                            text_mode = true;
                            refresh(null, @src(), b.data().id);
                        } else {
                            captureMouse(b.data(), e.num);
                            dataSet(null, b.data().id, "_start_x", me.p.x);
                            dataSet(null, b.data().id, "_start_v", init_opts.value.*);

                            if (me.button.touch()) {
                                dvui.dragPreStart(me.button, me.p, .{});
                            } else {
                                // Only start tracking the position on press if this
                                // is not a touch to prevent the value from
                                // "jumping" when entering text mode on a
                                // touch-tap event
                                p = me.p;
                            }
                        }
                    } else if (me.action == .release and me.button.pointer() and captured(b.data().id)) {
                        if (me.button.touch() and dvui.dragging(me, null) == null) {
                            text_mode = true;
                            refresh(null, @src(), b.data().id);
                        }
                        e.handle(@src(), b.data());
                        captureMouse(null, e.num);
                        dragEnd(me.button);
                        dataRemove(null, b.data().id, "_start_x");
                        dataRemove(null, b.data().id, "_start_v");
                    } else if (me.action == .motion and captured(b.data().id)) {
                        e.handle(@src(), b.data());
                        // If this is a touch motion we need to make sure to
                        // only update the value if we are exceeding the
                        // drag threshold to prevent the value from jumping while
                        // entering text mode via a non-drag touch-tap
                        if (!me.button.touch() or dvui.dragging(me, null) != null) {
                            p = me.p;
                        }
                    } else if (me.action == .position) {
                        dvui.cursorSet(.arrow);
                        hover = true;
                    }

                    if (p) |pp| {
                        if (max_x > min_x) {
                            ret = true;
                            if (init_opts.min != null and init_opts.max != null) {
                                // lerp but make sure we can hit the max
                                if (pp.x > max_x) {
                                    init_opts.value.* = init_opts.max.?;
                                } else {
                                    const px_lerp = @max(0, @min(1, (pp.x - min_x) / (max_x - min_x)));
                                    init_opts.value.* = init_opts.min.? + px_lerp * (init_opts.max.? - init_opts.min.?);
                                    if (init_opts.interval) |ival| {
                                        init_opts.value.* = init_opts.min.? + ival * @round((init_opts.value.* - init_opts.min.?) / ival);
                                    }
                                }
                            } else if (init_opts.min != null) {
                                // only have min, go exponentially to the right
                                if (pp.x < min_x) {
                                    init_opts.value.* = init_opts.min.?;
                                } else {
                                    const base = if (init_opts.min.? == 0) exp_min_change else @exp(math.ln10 * @floor(@log10(@abs(init_opts.min.?)))) * exp_min_change;
                                    const how_far = @max(0, (pp.x - min_x)) / px_scale;
                                    const how_much = (@exp(how_far * exp_stretch) - 1) * base;
                                    init_opts.value.* = init_opts.min.? + how_much;
                                    if (init_opts.interval) |ival| {
                                        init_opts.value.* = init_opts.min.? + ival * @round((init_opts.value.* - init_opts.min.?) / ival);
                                    }
                                }
                            } else if (init_opts.max != null) {
                                // only have max, go exponentially to the left
                                if (pp.x > max_x) {
                                    init_opts.value.* = init_opts.max.?;
                                } else {
                                    const base = if (init_opts.max.? == 0) exp_min_change else @exp(math.ln10 * @floor(@log10(@abs(init_opts.max.?)))) * exp_min_change;
                                    const how_far = @max(0, (max_x - pp.x)) / px_scale;
                                    const how_much = (@exp(how_far * exp_stretch) - 1) * base;
                                    init_opts.value.* = init_opts.max.? - how_much;
                                    if (init_opts.interval) |ival| {
                                        init_opts.value.* = init_opts.max.? - ival * @round((init_opts.max.? - init_opts.value.*) / ival);
                                    }
                                }
                            } else {
                                // neither min nor max, go exponentially away from starting value
                                if (dataGet(null, b.data().id, "_start_x", f32)) |start_x| {
                                    if (dataGet(null, b.data().id, "_start_v", f32)) |start_v| {
                                        const base = if (start_v == 0) exp_min_change else @exp(math.ln10 * @floor(@log10(@abs(start_v)))) * exp_min_change;
                                        const how_far = (pp.x - start_x) / px_scale;
                                        const how_much = (@exp(@abs(how_far) * exp_stretch) - 1) * base;
                                        init_opts.value.* = if (how_far < 0) start_v - how_much else start_v + how_much;
                                        if (init_opts.interval) |ival| {
                                            init_opts.value.* = start_v + ival * @round((init_opts.value.* - start_v) / ival);
                                        }
                                    }
                                }
                            }
                        }
                    }
                },
                .key => |ke| {
                    if (ke.code == .enter and ke.action == .down) {
                        text_mode = true;
                    } else if (ke.action == .down or ke.action == .repeat) {
                        switch (ke.code) {
                            .left, .right => {
                                e.handle(@src(), b.data());
                                ret = true;
                                if (init_opts.interval) |ival| {
                                    init_opts.value.* = init_opts.value.* + (if (ke.code == .left) -ival else ival);
                                } else {
                                    const how_much = @abs(init_opts.value.*) * key_percentage;
                                    init_opts.value.* = if (ke.code == .left) init_opts.value.* - how_much else init_opts.value.* + how_much;
                                }

                                if (init_opts.min) |min| {
                                    init_opts.value.* = @max(min, init_opts.value.*);
                                }

                                if (init_opts.max) |max| {
                                    init_opts.value.* = @min(max, init_opts.value.*);
                                }
                            },
                            else => {},
                        }
                    }
                },
                .text => |te| {
                    switch (te.action) {
                        .value => |set| {
                            e.handle(@src(), b.data());
                            var value = std.fmt.parseFloat(f32, set.txt) catch init_opts.min orelse 0;
                            if (init_opts.min) |min| value = @max(min, value);
                            if (init_opts.max) |max| value = @min(max, value);
                            init_opts.value.* = value;
                        },
                        else => {},
                    }
                },
                else => {},
            }
        }

        const hover_t = hoverFade(b.data().id, hover);
        b.data().borderAndBackground(.{ .fill_color = b.data().options.color(.fill).lerp(b.data().options.color(.fill_hover), hover_t) });

        // only draw handle if we have a min and max
        if (b.data().visible() and init_opts.min != null and init_opts.max != null) {
            const how_far = (init_opts.value.* - init_opts.min.?) / (init_opts.max.? - init_opts.min.?);
            const knobRect = Rect{ .x = (br.w - knobsize) * math.clamp(how_far, 0, 1), .w = knobsize, .h = knobsize };
            const knobrs = b.widget().screenRectScale(knobRect);

            knobrs.r.fill(options.cornersGet().scale(knobrs.s, CornerRect.Physical), .{ .color = options.color(.fill_press), .fade = 1.0 });
        }

        const label_opts = options.strip().override(.{ .gravity_x = 0.5, .gravity_y = 0.5 });
        if (init_opts.label) |l| {
            label(@src(), "{s}", .{l}, label_opts);
        } else {
            label(@src(), label_fmt orelse "{d:.3}", .{init_opts.value.*}, label_opts);
        }
    }

    if (b.data().id == focusedWidgetId()) {
        b.data().focusBorder();
    }

    dataSet(null, b.data().id, "_text_mode", text_mode);

    if (ret) {
        refresh(null, @src(), b.data().id);
    }

    return ret;
}

fn isF32Slice(comptime ptr: std.builtin.Type.Pointer, comptime child_info: std.builtin.Type) bool {
    const is_slice = ptr.size == .slice;
    const holds_f32 = switch (child_info) {
        .float => |f| f.bits == 32,
        else => false,
    };

    // If f32 slice, cast. Otherwise, throw an error.
    if (is_slice) {
        if (!holds_f32) {
            @compileError("Only f32 slices are supported!");
        }
        return true;
    }

    return false;
}

fn checkAndCastDataPtr(comptime num_components: u32, value: anytype) *[num_components]f32 {
    switch (@typeInfo(@TypeOf(value))) {
        .pointer => |ptr| {
            const child_info = @typeInfo(ptr.child);
            const is_f32_slice = comptime isF32Slice(ptr, child_info);

            if (is_f32_slice) {
                return @as(*[num_components]f32, @ptrCast(value.ptr));
            }

            // If not slice, need to check for arrays and vectors.
            // Need to also check the length.
            const data_len = switch (child_info) {
                .vector => |vec| vec.len,
                .array => |arr| arr.len,
                else => @compileError("Must supply a pointer to a vector or array!"),
            };

            if (data_len != num_components) {
                @compileError("Data and options have different lengths!");
            }

            return @ptrCast(value);
        },
        else => @compileError("Must supply a pointer to a vector or array!"),
    }
}

pub const SliderVectorInitOptions = struct {
    min: ?f32 = null,
    max: ?f32 = null,
    interval: ?f32 = null,
};

// Options are forwarded to the individual sliderEntries, including
// min_size_content
pub fn sliderVector(line: std.builtin.SourceLocation, comptime fmt: []const u8, comptime num_components: u32, value: anytype, init_opts: SliderVectorInitOptions, opts: Options) bool {
    var data_arr = checkAndCastDataPtr(num_components, value);

    var any_changed = false;
    inline for (0..num_components) |i| {
        const component_opts = dvui.SliderEntryInitOptions{
            .value = &data_arr[i],
            .min = init_opts.min,
            .max = init_opts.max,
            .interval = init_opts.interval,
        };

        const component_changed = dvui.sliderEntry(line, fmt, component_opts, opts.override(.{ .id_extra = i, .expand = .both }));
        any_changed = any_changed or component_changed;
    }

    return any_changed;
}

pub var progress_defaults: Options = .{
    .role = .progress_indicator,
    .padding = Rect.all(2),
    .min_size_content = .{ .w = 10, .h = 10 },
    .style = .control,
};

pub const Progress_InitOptions = struct {
    dir: enums.Direction = .horizontal,
    percent: f32,

    /// If null, uses Theme.highlight.fill
    color: ?Color = null,
};

pub fn progress(src: std.builtin.SourceLocation, init_opts: Progress_InitOptions, opts: Options) void {
    const options = progress_defaults.override(opts);

    var b = box(src, .{ .dir = init_opts.dir }, options);
    defer b.deinit();

    const rs = b.data().contentRectScale();
    const corner = options.cornersGet().finalize(opts.theme).scale(rs.s, CornerRect.Physical);
    rs.r.fill(corner, .{ .color = options.color(.fill), .fade = 1.0 });

    const perc = @max(0, @min(1, init_opts.percent));
    if (perc == 0) return;

    var part = rs.r;
    switch (init_opts.dir) {
        .horizontal => {
            part.w *= perc;
        },
        .vertical => {
            const h = part.h * (1 - perc);
            part.y += h;
            part.h = rs.r.h - h;
        },
    }
    part.fill(corner, .{ .color = .{ .color = init_opts.color orelse dvui.themeGet().color(.highlight, .fill) }, .fade = 1.0 });

    if (b.data().accesskit_node()) |ak_node| {
        AccessKit.nodeSetMinNumericValue(ak_node, 0);
        AccessKit.nodeSetMaxNumericValue(ak_node, 100);
        AccessKit.nodeSetNumericValue(ak_node, perc * 100);
    }
}

pub var checkbox_defaults: Options = .{
    .name = "Checkbox",
    .role = .check_box,
    .corners = .all(2),
    .padding = Rect.all(6),
};

/// The state of a checkbox. `mixed` is for a checkbox that stands for several
/// others whose states differ, as one that selects all of a list where some are
/// selected.
pub const CheckState = enum {
    off,
    on,
    mixed,

    pub fn fromBool(checked: bool) CheckState {
        return if (checked) .on else .off;
    }

    /// The state a click leaves: `off` and `mixed` become `on`, `on` becomes
    /// `off`. A click never leaves `mixed`; the caller sets it.
    pub fn clicked(self: CheckState) CheckState {
        return switch (self) {
            .off, .mixed => .on,
            .on => .off,
        };
    }
};

/// A checkbox of two states, on and off. Returns true if it was clicked.
pub fn checkbox(src: std.builtin.SourceLocation, target: *bool, label_str: ?[]const u8, opts: Options) bool {
    var state: CheckState = .fromBool(target.*);
    const ret = checkboxState(src, &state, label_str, opts);
    target.* = state == .on;
    return ret;
}

/// A checkbox of three states: on, off and mixed. A click sets `target` to
/// `target.clicked()` and returns true; the caller may then set it otherwise.
pub fn checkboxState(src: std.builtin.SourceLocation, target: *CheckState, label_str: ?[]const u8, opts: Options) bool {
    const options = checkbox_defaults.override(opts);
    var ret = false;

    var b = box(src, .{ .dir = .horizontal }, options);
    defer b.deinit();

    dvui.tabIndexSet(b.data().id, b.data().options.tab_index, b.data().rectScale().r);

    var hovered: bool = false;
    if (dvui.clicked(b.data(), .{ .hovered = &hovered })) {
        target.* = target.clicked();
        ret = true;
    }

    if (b.data().accesskit_node()) |ak_node| {
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.focus);
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.click);
        AccessKit.nodeSetToggled(ak_node, switch (target.*) {
            .off => AccessKit.Toggled.ak_false,
            .on => AccessKit.Toggled.ak_true,
            .mixed => AccessKit.Toggled.mixed,
        });
    }

    const check_size = options.fontGet().textHeight();
    const s = spacer(@src(), .{ .min_size_content = Size.all(check_size), .gravity_y = 0.5 });

    const rs = s.borderRectScale();
    const hover_t = dvui.hoverFade(b.data().id, hovered);

    if (b.data().visible()) {
        var focused: f32 = 0.0;
        if (b.data().id == dvui.focusedWidgetId()) {
            focused = dvui.stateFade(b.data().id, "_focus_fade", true, dvui.hover_fade_secs);
        }
        const pressed = dvui.captured(b.data().id);
        checkmarkState(target.*, focused, rs, pressed, hover_t, options);
    }

    if (label_str) |str| {
        _ = spacer(@src(), .{ .min_size_content = .width(checkbox_defaults.paddingGet().w) });
        labelNoFmt(@src(), str, .{}, options.strip().override(.{ .gravity_y = 0.5 }));
    }

    return ret;
}

pub fn checkmark(checked: bool, focused_alpha: f32, rs: RectScale, pressed: bool, hover_t: f32, opts: Options) void {
    checkmarkState(.fromBool(checked), focused_alpha, rs, pressed, hover_t, opts);
}

/// Draws the box of a checkbox: empty for `off`, a check for `on`, and a dash
/// for `mixed`, both of the latter in the highlight style.
pub fn checkmarkState(
    state: CheckState,
    focused_alpha: f32,
    rs: RectScale,
    pressed: bool,
    hover_t: f32,
    opts: Options,
) void {
    const cornerRad = opts.cornersGet().finalize(opts.theme).scale(rs.s, CornerRect.Physical);
    const outer = rs.r.snapToPixels();
    outer.fill(cornerRad, .{ .color = opts.color(.border), .fade = 1.0 });

    if (focused_alpha > 0.0) {
        outer.stroke(cornerRad, .{ .thickness = 2 * rs.s, .color = .{ .color = dvui.themeGet().focus.opacity(focused_alpha) } });
    }

    const marked = state != .off;
    var options = opts;
    if (marked) options.style = .highlight;
    const fill = if (pressed) options.color(.fill_press) else options.color(.fill).lerp(options.color(.fill_hover), hover_t);
    if (marked) {
        outer.insetAll(0.5 * rs.s).fill(cornerRad, .{ .color = fill, .fade = 1.0 });
    } else {
        outer.insetAll(rs.s).fill(cornerRad, .{ .color = fill, .fade = 1.0 });
    }

    if (!marked) return;

    const r = outer.insetAll(0.5 * rs.s);
    const pad = @max(1.0, r.w / 6);

    var thick = @max(1.0, r.w / 5);
    const size = r.w - (thick / 2) - pad * 2;

    thick /= 1.5;
    // Keeps the look from before Path.stroke centered its fade and capped squares at half the width.
    const width = thick + 0.5;

    var path: Path.Builder = .init(dvui.currentWindow().lifo());
    defer path.deinit();
    switch (state) {
        .off => unreachable,
        .on => {
            const third = size / 3.0;
            const x = r.x + pad + (0.25 * thick * 1.5) + third;
            const y = r.y + pad + (0.25 * thick * 1.5) + size - (third * 0.5);
            const cap = width / 2 / std.math.sqrt2;
            path.addPoint(.{ .x = x - third - cap, .y = y - third - cap });
            path.addPoint(.{ .x = x, .y = y });
            path.addPoint(.{ .x = x + third * 2 + cap, .y = y - third * 2 - cap });
        },
        .mixed => {
            // A dash across the middle, as wide as the check, its square caps within it.
            const y = r.y + r.h / 2;
            const half = r.w / 2 - pad - width / 2;
            path.addPoint(.{ .x = r.x + r.w / 2 - half, .y = y });
            path.addPoint(.{ .x = r.x + r.w / 2 + half, .y = y });
        },
    }
    dvui.Path.stroke(&.{path.build()}, .{ .thickness = width, .color = options.color(.text), .endcap_style = .square });
}

test "a click on a checkbox turns off and mixed on, and on off" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();

    const Temp = struct {
        var state: CheckState = .mixed;
        var checked: bool = false;
        var clicks: u32 = 0;
        fn frame() !dvui.App.Result {
            var col = dvui.box(@src(), .{}, .{});
            defer col.deinit();
            if (dvui.checkboxState(@src(), &state, "three", .{ .tag = "three" })) clicks += 1;
            if (dvui.checkbox(@src(), &checked, "two", .{ .tag = "two" })) clicks += 1;
            return .ok;
        }
        fn clickOn(name: []const u8) !void {
            try dvui.testing.moveTo(name);
            try dvui.testing.click(.left);
            _ = try dvui.testing.step(frame);
        }
    };

    try dvui.testing.settle(Temp.frame);
    try Temp.clickOn("three");
    try std.testing.expectEqual(CheckState.on, Temp.state);
    try Temp.clickOn("three");
    try std.testing.expectEqual(CheckState.off, Temp.state);
    try Temp.clickOn("three");
    try std.testing.expectEqual(CheckState.on, Temp.state);
    try Temp.clickOn("two");
    try std.testing.expect(Temp.checked);
    try Temp.clickOn("two");
    try std.testing.expect(!Temp.checked);
    try std.testing.expectEqual(5, Temp.clicks);
}

pub var radio_defaults: Options = .{
    .name = "Radio",
    .role = .radio_button,
    .corners = .all(2),
    .padding = Rect.all(6),
};

pub fn radio(src: std.builtin.SourceLocation, active: bool, label_str: ?[]const u8, opts: Options) bool {
    const options = radio_defaults.override(opts);
    var ret = false;

    var b = box(src, .{ .dir = .horizontal }, options);
    defer b.deinit();

    dvui.tabIndexSet(b.data().id, b.data().options.tab_index, b.data().rectScale().r);

    var hovered: bool = false;
    if (dvui.clicked(b.data(), .{ .hovered = &hovered })) {
        ret = true;
    }

    if (b.data().accesskit_node()) |ak_node| {
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.focus);
        AccessKit.nodeAddAction(ak_node, AccessKit.Action.click);
        AccessKit.nodeSetToggled(ak_node, if (active) AccessKit.Toggled.ak_true else AccessKit.Toggled.ak_false);
    }

    const radio_size = options.fontGet().textHeight();
    const s = spacer(@src(), .{ .min_size_content = Size.all(radio_size), .gravity_y = 0.5 });

    const rs = s.borderRectScale();
    const hover_t = dvui.hoverFade(b.data().id, hovered);

    if (b.data().visible()) {
        var focused: f32 = 0.0;
        if (b.data().id == dvui.focusedWidgetId()) {
            focused = dvui.stateFade(b.data().id, "_focus_fade", true, dvui.hover_fade_secs);
        }
        const pressed = dvui.captured(b.data().id);
        radioCircle(active or ret, focused, rs, pressed, hover_t, options);
    }

    if (label_str) |str| {
        _ = spacer(@src(), .{ .min_size_content = .width(radio_defaults.paddingGet().w) });
        labelNoFmt(@src(), str, .{}, options.strip().override(.{ .gravity_y = 0.5 }));
    }

    return ret;
}

pub fn radioCircle(active: bool, focused_alpha: f32, rs: RectScale, pressed: bool, hover_t: f32, opts: Options) void {
    const cornerRad = CornerRect.Physical.round(1000);
    const r = rs.r.snapToPixels();
    r.fill(cornerRad, .{ .color = opts.color(.border), .fade = 1.0 });

    if (focused_alpha > 0.0) {
        r.stroke(cornerRad, .{ .thickness = 2 * rs.s, .color = .{ .color = dvui.themeGet().focus.opacity(focused_alpha) } });
    }

    var options = opts;
    if (active) options.style = .highlight;
    const fill = if (pressed) options.color(.fill_press) else options.color(.fill).lerp(options.color(.fill_hover), hover_t);
    if (active) {
        r.insetAll(0.5 * rs.s).fill(cornerRad, .{ .color = fill, .fade = 1.0 });
    } else {
        r.insetAll(rs.s).fill(cornerRad, .{ .color = fill, .fade = 1.0 });
    }

    if (active) {
        const thick = @max(1.0, r.w / 6);

        dvui.Path.stroke(&.{.{ .start = r.center() }}, .{ .thickness = 2 * thick, .color = options.color(.text), .endcap_style = .round });
    }
}

/// The returned slice is guaranteed to be valid utf8. If the passed in slice
/// already was valid, the same slice will be returned. Otherwise, a new slice
/// will be allocated.
///
/// ```zig
/// const some_text = "This is some maybe utf8 text";
/// const utf8_text = try toUtf8(alloc, some_text);
/// // Detect if the text needs to be freed by checking the
/// defer if (utf8_text.ptr != some_text.ptr) alloc.free(utf8_text);
/// ```
pub fn toUtf8(allocator: std.mem.Allocator, text: []const u8) std.mem.Allocator.Error![]const u8 {
    if (std.unicode.utf8ValidateSlice(text)) return text;
    return std.fmt.allocPrint(allocator, "{f}", .{std.unicode.fmtUtf8(text)});
}

test toUtf8 {
    const alloc = std.testing.allocator;
    const some_text = "This is some maybe utf8 text";
    try std.testing.expect(std.unicode.utf8ValidateSlice(some_text));

    const utf8_text = try toUtf8(alloc, some_text);
    // Detect if the text needs to be freed by checking the
    defer if (utf8_text.ptr != some_text.ptr) alloc.free(utf8_text);

    try std.testing.expect(some_text.ptr == utf8_text.ptr);
    try std.testing.expect(std.unicode.utf8ValidateSlice(utf8_text));

    // And with some invalid utf8:
    const invalid_utf8 = "This \xFF is some\xFF invalid utf8\xFF";
    try std.testing.expect(!std.unicode.utf8ValidateSlice(invalid_utf8));

    const corrected_text = try toUtf8(alloc, invalid_utf8);
    // Detect if the text needs to be freed by checking the
    defer if (corrected_text.ptr != invalid_utf8.ptr) alloc.free(corrected_text);

    try std.testing.expect(invalid_utf8.ptr != corrected_text.ptr);
    try std.testing.expect(std.unicode.utf8ValidateSlice(corrected_text));
}

// pos is clamped to [0, text.len] then if it is in the middle of a multibyte
// utf8 char, we move it back to the beginning
pub fn findUtf8Start(text: []const u8, pos: usize) usize {
    var p = pos;
    p = @min(p, text.len);

    // find start of previous utf8 char
    var start = p -| 1;
    while (start > 0 and start < p and text[start] & 0xc0 == 0x80) {
        start -|= 1;
    }

    if (start < p) {
        const utf8_size = std.unicode.utf8ByteSequenceLength(text[start]) catch 0;
        if (utf8_size != (p - start)) {
            p = start;
        }
    }

    return p;
}

pub fn textEntry(src: std.builtin.SourceLocation, init_opts: TextEntryWidget.InitOptions, opts: Options) *TextEntryWidget {
    var ret = widgetAlloc(TextEntryWidget);
    ret.init(src, init_opts, opts);
    // can install corner widgets here
    //_ = dvui.button(@src(), "upright", .{}, .{ .gravity_x = 1.0 });
    ret.processEvents();
    ret.draw();
    return ret;
}

pub fn TextEntryNumberInitOptions(comptime T: type) type {
    return struct {
        min: ?T = null,
        max: ?T = null,
        value: ?*T = null,
        show_min_max: bool = false,
        text: ?[]const u8 = null,
        text_limit: ?u8 = null,
        placeholder: ?[]const u8 = null,
    };
}

pub fn TextEntryNumberResult(comptime T: type) type {
    return struct {
        value: union(enum) {
            Valid: T,
            Invalid: void,
            TooBig: void,
            TooSmall: void,
            Empty: void,
        } = .Invalid,

        /// True if given a value pointer and wrote a valid value back to it.
        changed: bool = false,
        enter_pressed: bool = false,
    };
}

pub fn textEntryNumber(src: std.builtin.SourceLocation, comptime T: type, init_opts: TextEntryNumberInitOptions(T), opts: Options) TextEntryNumberResult(T) {
    const default_opts: Options = .{
        .role = .number_input,
    };
    const base_filter = "1234567890";
    const filter = switch (@typeInfo(T)) {
        .int => |int| switch (int.signedness) {
            .signed => base_filter ++ "+-",
            .unsigned => base_filter ++ "+",
        },
        .float => base_filter ++ "+-.e",
        else => unreachable,
    };

    // @typeName is needed so that the id changes with the type for `data...` functions
    // https://github.com/david-vanderson/dvui/issues/502
    const id = dvui.parentGet().extendId(src, opts.idExtra()).update(@typeName(T));
    const backing_buffer: [30]u8 = @splat(0);
    const text_limit = init_opts.text_limit orelse 30;

    const buffer = dataGetSliceDefault(null, id, "_buffer", []u8, &backing_buffer)[0..@min(text_limit, backing_buffer.len)];

    // always initialize with value so we do the dataGet
    if (init_opts.value) |num| {
        const old_value = dataGet(null, id, "value", T);
        if (old_value == null or old_value.? != num.*) {
            dataSet(null, id, "value", num.*);
            @memset(buffer, 0); // clear out anything that was there before
            _ = std.fmt.bufPrint(buffer, "{d}", .{num.*}) catch {
                @memset(buffer, 0); // clear out anything that was there before
                switch (@typeInfo(T)) {
                    .float, .comptime_float => _ = std.fmt.bufPrint(buffer, "{e}", .{num.*}) catch unreachable,
                    else => unreachable,
                }
            };
        }
    }

    // display min/max
    var minmax_buffer: [64]u8 = undefined;
    var minmax_text: []const u8 = "";
    if (init_opts.show_min_max) {
        if (init_opts.min != null and init_opts.max != null) {
            minmax_text = std.fmt.bufPrint(&minmax_buffer, "(min: {d}, max: {d})", .{ init_opts.min.?, init_opts.max.? }) catch unreachable;
        } else if (init_opts.min != null) {
            minmax_text = std.fmt.bufPrint(&minmax_buffer, "(min: {d})", .{init_opts.min.?}) catch unreachable;
        } else if (init_opts.max != null) {
            minmax_text = std.fmt.bufPrint(&minmax_buffer, "(max: {d})", .{init_opts.max.?}) catch unreachable;
        }
    }

    const font = default_opts.override(opts).fontGet();
    var limit_size: ?Size = null;
    if (init_opts.text_limit) |limit| {
        limit_size = font.sizeM(limit, 1);
    }
    const options = default_opts.override(.{ .min_size_content = limit_size }).override(opts);

    var te: TextEntryWidget = undefined;
    te.init(src, .{
        .text = .{ .buffer = buffer },
        .placeholder = init_opts.placeholder orelse if (init_opts.show_min_max) minmax_text else null,
    }, options);

    // if text was given, act like the user deleted everything and typed this
    if (init_opts.text) |text| {
        te.textSet(text, false);
    }

    te.processEvents();

    // filter before drawing
    te.filterIn(filter);

    var result: TextEntryNumberResult(T) = .{ .enter_pressed = te.enter_pressed };

    // validation
    const text = te.getText();
    const num = switch (@typeInfo(T)) {
        .int => std.fmt.parseInt(T, text, 10) catch null,
        .float => std.fmt.parseFloat(T, text) catch null,
        else => unreachable,
    };

    //determine error if any
    if (text.len == 0 and num == null) {
        result.value = .Empty;
    } else if (num == null) {
        result.value = .Invalid;
    } else if (num != null and init_opts.min != null and num.? < init_opts.min.?) {
        result.value = .TooSmall;
    } else if (num != null and init_opts.max != null and num.? > init_opts.max.?) {
        result.value = .TooBig;
    } else {
        result.value = .{ .Valid = num.? };
        if (init_opts.value) |value_ptr| {
            if ((te.enter_pressed or te.text_changed) and value_ptr.* != num.?) {
                dataSet(null, id, "value", num.?);
                value_ptr.* = num.?;
                result.changed = true;
            }
        }
    }

    te.draw();

    if (result.value != .Valid and (init_opts.value != null or result.value != .Empty)) {
        const rs = te.data().borderRectScale();
        rs.r.outsetAll(1).stroke(te.data().options.cornersGet().scale(rs.s, CornerRect.Physical), .{ .thickness = 3 * rs.s, .color = .{ .color = dvui.themeGet().err.fill orelse .red }, .after = true });
    }

    if (te.data().accesskit_node()) |ak_node| {
        AccessKit.nodeClearValue(ak_node); // Only set a numberic value
        if (@typeInfo(T) == .float) {
            if (init_opts.min) |min| AccessKit.nodeSetMinNumericValue(ak_node, @floatCast(min));
            if (init_opts.max) |max| AccessKit.nodeSetMinNumericValue(ak_node, @floatCast(max));
            if (num) |value|
                AccessKit.nodeSetNumericValue(ak_node, @floatCast(value));
        } else {
            if (init_opts.min) |min| AccessKit.nodeSetMinNumericValue(ak_node, @floatFromInt(min));
            if (init_opts.max) |max| AccessKit.nodeSetMinNumericValue(ak_node, @floatFromInt(max));
            if (num) |value|
                AccessKit.nodeSetNumericValue(ak_node, @floatFromInt(value));
        }
        if (result.value == .Valid) {
            AccessKit.nodeClearInvalid(ak_node);
        } else {
            AccessKit.nodeSetInvalid(ak_node, AccessKit.Invalid.ak_true);
            AccessKit.nodeSetNumericValue(ak_node, 0);
        }
    }

    te.deinit();

    return result;
}

test "textEntryNumber type swap issue #502" {
    var t = try dvui.testing.init(.{ .window_size = .{ .w = 800, .h = 600 } });
    defer t.deinit();

    const Temp = struct {
        const Types = enum { u8, u16, i16, f32, f16 };
        var cur_type: Types = .u8;
        fn frame() !dvui.App.Result {
            switch (cur_type) {
                inline else => |comp_t| {
                    const T = switch (comp_t) {
                        .u8 => u8,
                        .u16 => u16,
                        .i16 => i16,
                        .f32 => f32,
                        .f16 => f16,
                    };
                    var val: T = 0;
                    _ = dvui.textEntryNumber(@src(), T, .{ .value = &val }, .{});
                },
            }
            return .ok;
        }
    };

    try dvui.testing.settle(Temp.frame);
    for (std.meta.tags(Temp.Types)) |type_tag| {
        Temp.cur_type = type_tag;
        _ = try dvui.testing.step(Temp.frame);
    }
}

pub const TextEntryColorInitOptions = struct {
    value: ?*Color = null,
    placeholder: []const u8 = "#ff00ff",
    /// If this is true, the alpha with be taken from the last hex value,
    /// if it is included in the input
    allow_alpha: bool = true,
};

pub const TextEntryColorResult = struct {
    value: union(enum) {
        Valid: Color,
        Invalid: enum {
            non_hex_value,
            alpha_passed_when_not_allowed,
        },
        Empty: void,
    } = .{ .Invalid = .non_hex_value },

    /// True if given a value pointer and wrote a valid value back to it.
    changed: bool = false,
    enter_pressed: bool = false,
};

/// A text entry for hex color codes. Supports the same formats as `Color.fromHex`
pub fn textEntryColor(src: std.builtin.SourceLocation, init_opts: TextEntryColorInitOptions, opts: Options) TextEntryColorResult {
    const defaults = Options{ .name = "textEntryColor" };

    var options = defaults.override(opts);
    if (options.min_size_content == null) {
        options = options.override(.{ .min_size_content = opts.fontGet().textSize(if (init_opts.allow_alpha) "#DDDDDDDD" else "#DDDDDD").size });
    }

    const id = dvui.parentGet().extendId(src, opts.idExtra());

    const default_bytes: [9]u8 = @splat(0);
    const buffer = dataGetSliceDefault(null, id, "buffer", []u8, &default_bytes);

    var te: TextEntryWidget = undefined;
    te.init(src, .{ .text = .{ .buffer = buffer }, .placeholder = init_opts.placeholder }, options);

    //initialize with input number
    if (init_opts.value) |v| {
        const old_value = dataGet(null, id, "value", Color);
        if (old_value == null or
            old_value.?.r != v.r or
            old_value.?.g != v.g or
            old_value.?.b != v.b or
            old_value.?.a != v.a)
        {
            dataSet(null, id, "value", v.*);
            @memset(buffer, 0); // clear out anything that was there before
            if (init_opts.allow_alpha and v.a != 0xff) {
                _ = std.fmt.bufPrint(buffer, "#{x:0>2}{x:0>2}{x:0>2}{x:0>2}", .{ v.r, v.g, v.b, v.a }) catch unreachable;
                te.len = 9;
            } else {
                te.textSet(&(v.toHexString()), false);
            }
        }
    }

    te.processEvents();
    // filter before drawing
    te.filterIn(std.fmt.hex_charset ++ "ABCDEF" ++ "#");

    var result: TextEntryColorResult = .{ .enter_pressed = te.enter_pressed };

    // validation
    const text = te.getText();
    const color: ?Color = Color.tryFromHex(text) catch null;

    //determine error if any
    if (text.len == 0 and color == null) {
        result.value = .Empty;
    } else if (color == null) {
        result.value = .{ .Invalid = .non_hex_value };
    } else if (!init_opts.allow_alpha and color.?.a != 0xFF) {
        result.value = .{ .Invalid = .alpha_passed_when_not_allowed };
    } else {
        result.value = .{ .Valid = color.? };
        if (init_opts.value) |v| {
            if ((te.enter_pressed or te.text_changed) and
                (color.?.r != v.r or
                    color.?.g != v.g or
                    color.?.b != v.b or
                    color.?.a != v.a))
            {
                dataSet(null, id, "value", color.?);
                v.* = color.?;
                result.changed = true;
            }
        }
    }

    if (init_opts.value != null and result.value == .Empty and focusedWidgetId() != te.data().id) {
        // If the text entry is empty and we loose focus,
        // reset the hex value by invalidating the stored previous value
        dataRemove(null, id, "value");
        refresh(null, @src(), id);
    }

    te.draw();

    if (result.value != .Valid and (init_opts.value != null or result.value != .Empty)) {
        const rs = te.data().borderRectScale();
        rs.r.outsetAll(1).stroke(te.data().options.cornersGet().scale(rs.s, CornerRect.Physical), .{ .thickness = 3 * rs.s, .color = .{ .color = dvui.themeGet().err.fill orelse .red }, .after = true });
    }

    te.deinit();

    return result;
}

pub const ColorPickerInitOptions = struct {
    hsv: *Color.HSV,
    dir: enums.Direction = .horizontal,
    sliders: enum { rgb, hsv } = .rgb,
    alpha: bool = false,
    /// Shows a `textEntryColor`
    hex_text_entry: bool = true,
};

/// A photoshop style color picker
///
/// Returns true of the color was changed
pub fn colorPicker(src: std.builtin.SourceLocation, init_opts: ColorPickerInitOptions, opts: Options) bool {
    var picker: ColorPickerWidget = undefined;
    picker.init(src, .{ .dir = init_opts.dir, .hsv = init_opts.hsv }, opts);
    defer picker.deinit();

    var changed = picker.color_changed;
    var rgb = init_opts.hsv.toColor();

    var side_box = dvui.box(@src(), .{}, .{});
    defer side_box.deinit();

    const slider_expand = Options.Expand.fromDirection(.horizontal);
    switch (init_opts.sliders) {
        .rgb => {
            var r: f32 = rgb.r;
            var g: f32 = rgb.g;
            var b: f32 = rgb.b;
            var a: f32 = rgb.a;

            var slider_changed = false;
            if (dvui.sliderEntry(@src(), "R: {d:0.0}", .{ .value = &r, .min = 0, .max = 255, .interval = 1 }, .{ .expand = slider_expand })) {
                slider_changed = true;
            }
            if (dvui.sliderEntry(@src(), "G: {d:0.0}", .{ .value = &g, .min = 0, .max = 255, .interval = 1 }, .{ .expand = slider_expand })) {
                slider_changed = true;
            }
            if (dvui.sliderEntry(@src(), "B: {d:0.0}", .{ .value = &b, .min = 0, .max = 255, .interval = 1 }, .{ .expand = slider_expand })) {
                slider_changed = true;
            }
            if (init_opts.alpha and dvui.sliderEntry(@src(), "A: {d:0.0}", .{ .value = &a, .min = 0, .max = 255, .interval = 1 }, .{ .expand = slider_expand })) {
                slider_changed = true;
            }
            if (slider_changed) {
                init_opts.hsv.* = .fromColor(.{ .r = @trunc(r), .g = @trunc(g), .b = @trunc(b), .a = @trunc(a) });
                changed = true;
            }
        },
        .hsv => {
            if (dvui.sliderEntry(@src(), "H: {d:0.0}", .{ .value = &init_opts.hsv.h, .min = 0, .max = 359.99, .interval = 1 }, .{ .expand = slider_expand })) {
                changed = true;
            }
            if (dvui.sliderEntry(@src(), "S: {d:0.2}", .{ .value = &init_opts.hsv.s, .min = 0, .max = 1, .interval = 0.01 }, .{ .expand = slider_expand })) {
                changed = true;
            }
            if (dvui.sliderEntry(@src(), "V: {d:0.2}", .{ .value = &init_opts.hsv.v, .min = 0, .max = 1, .interval = 0.01 }, .{ .expand = slider_expand })) {
                changed = true;
            }
            if (init_opts.alpha and dvui.sliderEntry(@src(), "A: {d:0.2}", .{ .value = &init_opts.hsv.a, .min = 0, .max = 1, .interval = 0.01 }, .{ .expand = slider_expand })) {
                changed = true;
            }
        },
    }

    if (init_opts.hex_text_entry) {
        const res = textEntryColor(@src(), .{ .allow_alpha = init_opts.alpha, .value = &rgb }, .{ .expand = slider_expand });
        if (res.changed) {
            init_opts.hsv.* = .fromColor(rgb);
            changed = true;
        }
    }

    return changed;
}

/// Captures dvui drawing to part of the screen in a `Texture`.
pub const Picture = struct {
    r: Rect.Physical, // pixels captured
    texture: dvui.TextureTarget,
    prev_target: dvui.RenderTarget,

    /// Uses `arena` allocator
    render_cmds: *std.ArrayList(dvui.RenderCommand),
    /// Uses `arena` allocator
    render_cmds_after: *std.ArrayList(dvui.RenderCommand),

    prev_dr_cmds: ?*std.ArrayList(dvui.RenderCommand),
    prev_dr_cmds_after: ?*std.ArrayList(dvui.RenderCommand),

    /// Begin recording drawing to the physical pixels in rect (enlarged to pixel boundaries).
    ///
    /// Returns null in case of failure:
    /// * backend does not support texture targets
    /// * passed rect is empty
    /// * out of memory
    ///
    /// Only valid between `Window.begin`and `Window.end`.
    pub fn start(rect: Rect.Physical) ?Picture {
        if (rect.empty()) {
            //log.err("Picture.start() was called with an empty rect", .{});
            return null;
        }

        // insert queues to catch stuff like stroke after renders
        const cw = dvui.currentWindow();
        const prev_dr_cmds = cw.defer_render_cmds;
        const prev_dr_cmds_after = cw.defer_render_cmds_after;
        // allocate here to return null before we create a target texture
        const render_cmds = cw.arena().create(std.ArrayList(dvui.RenderCommand)) catch return null;
        const render_cmds_after = cw.arena().create(std.ArrayList(dvui.RenderCommand)) catch return null;
        render_cmds.* = .empty;
        render_cmds_after.* = .empty;

        var r = rect;
        // enlarge texture to pixels boundaries
        const x_start = @floor(r.x);
        const x_end = @ceil(r.x + r.w);
        r.x = x_start;
        r.w = @round(x_end - x_start);

        const y_start = @floor(r.y);
        const y_end = @ceil(r.y + r.h);
        r.y = y_start;
        r.h = @round(y_end - y_start);

        const texture = dvui.textureCreateTarget(.{ .width = @trunc(r.w), .height = @trunc(r.h) }) catch return null;

        const target = dvui.renderTarget(.{ .texture = texture, .offset = r.topLeft() });

        // everything looks good, install our render queues
        cw.defer_render_cmds = render_cmds;
        cw.defer_render_cmds_after = render_cmds_after;

        return .{
            .r = r,
            .texture = texture,
            .prev_target = target,
            .prev_dr_cmds = prev_dr_cmds,
            .prev_dr_cmds_after = prev_dr_cmds_after,
            .render_cmds = render_cmds,
            .render_cmds_after = render_cmds_after,
        };
    }

    /// Stop recording.
    pub fn stop(self: *Picture) void {
        // restore previous queues
        const cw = dvui.currentWindow();
        cw.defer_render_cmds = self.prev_dr_cmds;
        cw.defer_render_cmds_after = self.prev_dr_cmds_after;

        // force all deferred rendering now
        cw.renderCommands(self.render_cmds.items, self.texture) catch {};
        cw.renderCommands(self.render_cmds_after.items, self.texture) catch {};

        dvui.renderTargetReset(self.texture, self.prev_target);
    }

    /// Encode texture as png.  Call after `stop` before `deinit`.
    pub fn png(self: *Picture, writer: *std.Io.Writer) !void {
        const pma_pixels = try dvui.textureReadTarget(currentWindow().lifo(), self.texture);
        const pixels = Color.PMA.sliceToRGBA(pma_pixels);
        defer currentWindow().lifo().free(pixels);

        try PNGEncoder.write(writer, pixels, self.texture.width, self.texture.height);
    }

    /// Encode texture as jpg.  Call after `stop` before `deinit`.
    pub fn jpg(self: *Picture, writer: *std.Io.Writer) !void {
        const pma_pixels = try dvui.textureReadTarget(currentWindow().lifo(), self.texture);
        const pixels = Color.PMA.sliceToRGBA(pma_pixels);
        defer currentWindow().lifo().free(pixels);

        try JPGEncoder.write(writer, pixels, self.texture.width, self.texture.height);
    }

    /// Draw recorded texture and destroy it.
    pub fn deinit(self: *Picture) void {
        defer self.* = undefined;
        // Ignore errors as drawing is not critical to Pictures function
        const texture = dvui.textureFromTarget(self.texture) catch return; // destroys self.texture
        dvui.textureDestroyLater(texture);
        dvui.renderTexture(texture, .{ .r = self.r }, .{}) catch {};
    }
};

pub fn plot(src: std.builtin.SourceLocation, plot_opts: PlotWidget.InitOptions, opts: Options) *PlotWidget {
    var ret = widgetAlloc(PlotWidget);
    ret.init(src, plot_opts, opts);
    return ret;
}

pub const PlotXYOptions = struct {
    plot_opts: PlotWidget.InitOptions = .{},

    // Logical pixels
    thick: f32 = 1.0,

    // If null, uses Theme.highlight.fill
    color: ?Color = null,

    xs: []const f64,
    ys: []const f64,
};

pub fn plotXY(src: std.builtin.SourceLocation, init_opts: PlotXYOptions, opts: Options) void {
    const defaults: Options = .{ .padding = .{} };
    var p = dvui.plot(src, init_opts.plot_opts, defaults.override(opts));

    var s1 = p.line();
    for (init_opts.xs, init_opts.ys) |x, y| {
        s1.point(x, y);
    }

    s1.stroke(init_opts.thick, init_opts.color orelse dvui.themeGet().color(.highlight, .fill));

    s1.deinit();
    p.deinit();
}

/// Reverse the normal back-to-front rendering order.  Rendering inside is
/// deferred until after normal rendering.  Multiple RenderFrontToBack blocks are
/// ordered in reverse, so the first one is rendered last.
///
/// Use with overlapping widgets to have event handling match the visual
/// order (click is handled by the first to run, which will be rendered last
/// (visually on top).
pub const RenderFrontToBack = struct {
    /// Uses `arena` allocator
    render_cmds: std.ArrayList(dvui.RenderCommand) = .empty,
    /// Uses `arena` allocator
    render_cmds_after: std.ArrayList(dvui.RenderCommand) = .empty,

    prev_rendering: bool,
    prev_dr_cmds: ?*std.ArrayList(dvui.RenderCommand),
    prev_dr_cmds_after: ?*std.ArrayList(dvui.RenderCommand),

    pub fn init(self: *RenderFrontToBack) void {
        const cw = dvui.currentWindow();
        self.* = .{
            .prev_rendering = renderingSet(false),
            .prev_dr_cmds = cw.defer_render_cmds,
            .prev_dr_cmds_after = cw.defer_render_cmds_after,
        };
        cw.defer_render_cmds = &self.render_cmds;
        cw.defer_render_cmds_after = &self.render_cmds_after;
    }

    pub fn initReset(self: *RenderFrontToBack) void {
        const cw = dvui.currentWindow();
        self.* = .{
            .prev_rendering = renderingSet(false),
            .prev_dr_cmds = cw.defer_render_cmds,
            .prev_dr_cmds_after = cw.defer_render_cmds_after,
        };
        cw.defer_render_cmds = null;
        cw.defer_render_cmds_after = null;
    }

    pub fn deinit(self: *RenderFrontToBack) void {
        const cw = dvui.currentWindow();

        // restore previous queues
        _ = renderingSet(self.prev_rendering);
        cw.defer_render_cmds = self.prev_dr_cmds;
        cw.defer_render_cmds_after = self.prev_dr_cmds_after;

        // everything goes into the after queue
        var sw = cw.subwindows.current() orelse &cw.subwindows.stack.items[0];
        (cw.defer_render_cmds_after orelse &sw.render_cmds_after).insertSlice(cw.arena(), 0, self.render_cmds_after.items) catch |err| {
            dvui.logError(@src(), err, "RenderFrontToBack could not insert after to render_cmds_after", .{});
        };
        (cw.defer_render_cmds_after orelse &sw.render_cmds_after).insertSlice(cw.arena(), 0, self.render_cmds.items) catch |err| {
            dvui.logError(@src(), err, "RenderFrontToBack could not insert normal to render_cmds_after", .{});
        };

        self.render_cmds.clearAndFree(cw.arena());
        self.render_cmds_after.clearAndFree(cw.arena());
    }
};

/// Display a struct and allow the user to edit values
///
/// Refer to struct_ui.zig for full API.
/// Call StructOptions(T) to to create display options for the struct or use .{} for defaults.
/// See struct_ui.displayStruct for more details.
///
/// NOTE:
/// Any modifyable string slice fields are assigned to a duplicate copy of the the TextWidget's text.
/// These allocations are automatically cleaned up when Window.deinit() is called.
/// `struct_ui.string_map` can be used to check which strings have been modified and had memory allocated
/// or to remove strings that should not be automatically deallocated by struct_ui.
pub fn structUI(src: std.builtin.SourceLocation, comptime field_name: ?[]const u8, struct_ptr: anytype, comptime depth: usize, struct_options: anytype, opts: dvui.Options) void {
    const default_options: dvui.Options = .{ .expand = .horizontal };
    var vbox = dvui.box(src, .{ .dir = .vertical }, default_options.override(opts));
    defer vbox.deinit();
    const struct_box = struct_ui.displayStruct(@src(), field_name, struct_ptr, depth, .default, struct_options, null);
    if (struct_box) |b| b.deinit();
}

/// Used with TreeSitter
pub const SyntaxHighlight = struct {
    /// Should match the "@" name in the tree sitter queries.
    name: []const u8,
    /// This is returned by ParseIterator.next if name matches the query.
    opts: dvui.Options,
};

pub const TreeSitter = if (dvui.useTreeSitter) struct {
    language: *dvui.c.TSLanguage,
    queries: []const u8,
    highlights: []const SyntaxHighlight,
    /// If true dump all captures to dvui.log.debug
    log_captures: bool = false,

    pub const ParseIterator = struct {
        const Match = struct {
            iter: *const ParseIterator,
            node: dvui.c.TSNode,
            capture_index: u32,

            pub fn captureName(self: *const Match) []const u8 {
                var len: u32 = undefined;
                const name = dvui.c.ts_query_capture_name_for_id(self.iter.parser.query, self.capture_index, &len);
                return name[0..len];
            }

            pub fn debugLog(self: *const Match, comptime kind: []const u8) void {
                const start = dvui.c.ts_node_start_byte(self.node);
                const end = dvui.c.ts_node_end_byte(self.node);
                dvui.log.debug(kind ++ " capture @{s} : {s}", .{ self.captureName(), self.iter.text[start..end] });
            }
        };

        ts: *const TreeSitter,
        parser: *Parser,
        text: []const u8,
        query_cursor: *dvui.c.TSQueryCursor,
        first: bool = true,
        // used to output text that's not highlighted
        start: usize = 0,
        debug: bool = false,
        cur_match: ?Match = null,
        prev_match: ?Match = null,
        end_byte: usize = std.math.maxInt(usize),

        pub fn deinit(self: *ParseIterator) void {
            dvui.c.ts_query_cursor_delete(self.query_cursor);
        }

        /// Needed if the text has changed.  Call before calling `next`.  If edit is not null do a partial reparse.
        pub fn reparse(self: *ParseIterator, edit: ?dvui.c.TSInputEdit) void {
            if (edit) |e| {
                dvui.c.ts_tree_edit(self.parser.tree, &e);

                const tree = dvui.c.ts_parser_parse_string(self.parser.parser, self.parser.tree, self.text.ptr, @intCast(self.text.len));
                dvui.c.ts_tree_delete(self.parser.tree);
                self.parser.tree = tree.?;
            } else {
                const tree = dvui.c.ts_parser_parse_string(self.parser.parser, null, self.text.ptr, @intCast(self.text.len));
                dvui.c.ts_tree_delete(self.parser.tree);
                self.parser.tree = tree.?;
            }
        }

        /// Call before `next` if known.  Usually from TextLayoutWidget.cacheLayoutNext.
        pub fn setByteRange(self: *ParseIterator, start: usize, end: usize) void {
            const s = @min(std.math.maxInt(u32), start);
            const e = @min(std.math.maxInt(u32), end);
            _ = dvui.c.ts_query_cursor_set_byte_range(self.query_cursor, @intCast(s), @intCast(e));
            self.end_byte = end;

            // if we are moving to a new byte range, make sure we don't remember anything from before
            self.first = true;
            self.cur_match = null;
            self.prev_match = null;
        }

        pub fn nextInner(self: *ParseIterator) ?Match {
            if (self.cur_match) |cm| {
                self.cur_match = null;
                return cm;
            }

            var match: dvui.c.TSQueryMatch = undefined;
            var captureIdx: u32 = undefined;
            loop: while (dvui.c.ts_query_cursor_next_capture(self.query_cursor, &match, &captureIdx)) {
                const capture = match.captures[captureIdx];
                if (self.prev_match) |pm| {
                    if (dvui.c.ts_node_eq(pm.node, capture.node)) {
                        // same node as previous
                        self.prev_match = .{ .iter = self, .node = capture.node, .capture_index = capture.index };
                        if (self.debug) self.prev_match.?.debugLog("ts same ");
                        continue :loop;
                    }

                    // not the same
                    const ret = self.prev_match;
                    self.prev_match = .{ .iter = self, .node = capture.node, .capture_index = capture.index };
                    if (self.debug) self.prev_match.?.debugLog("ts new  ");
                    return ret;
                } else {
                    // first time
                    self.prev_match = .{ .iter = self, .node = capture.node, .capture_index = capture.index };
                    if (self.debug) self.prev_match.?.debugLog("ts first");
                    continue :loop;
                }
            }

            const ret = self.prev_match;
            if (ret) |r| {
                if (self.debug) r.debugLog("ts last ");
            }
            self.prev_match = null;
            return ret;
        }

        pub const TextHighlight = struct {
            text: []const u8,
            opts: ?dvui.Options = null,
        };

        /// Return next match, or null if finished.
        pub fn next(self: *ParseIterator) ?TextHighlight {
            if (self.first) {
                self.first = false;
                dvui.c.ts_query_cursor_exec(self.query_cursor, self.parser.query, dvui.c.ts_tree_root_node(self.parser.tree));
            }

            while (true) {
                const m = self.nextInner();
                if (m == null) {
                    if (self.start < self.text.len) {
                        // any leftover non highlighted text up to end from setByteRange
                        const end = @min(self.end_byte, self.text.len);
                        defer self.start = end;
                        return .{ .text = self.text[self.start..end] };
                    }

                    return null;
                }

                const match = m.?;
                const nstart = dvui.c.ts_node_start_byte(match.node);
                const nend = dvui.c.ts_node_end_byte(match.node);
                if (self.start < nstart) {
                    // render non highlighted text up to this node
                    defer self.start = nstart;
                    defer self.cur_match = match;
                    return .{ .text = self.text[self.start..nstart] };
                } else if (nstart < self.start) {
                    // this match is inside (or overlapping) the previous match
                    // maybe we could be smarter here, but for now drop it
                    continue;
                }

                const capture_name = match.captureName();
                for (0..self.ts.highlights.len) |i| {
                    const sh = self.ts.highlights[self.ts.highlights.len - i - 1];
                    if (std.mem.startsWith(u8, capture_name, sh.name)) {
                        defer self.start = nend;
                        return .{ .text = self.text[nstart..nend], .opts = sh.opts };
                    }
                }
            }
        }
    };

    /// Parse text and cache it data under id/name.
    /// * Call `reparse` after this if the text has changed.
    /// * Call `setByteRange` after this to limit the scope of matches.
    pub fn parse(self: *const TreeSitter, id: dvui.Id, name: []const u8, text: []const u8) ParseIterator {
        const parser = dvui.dataGetPtr(null, id, name, Parser) orelse blk: {
            const p = dvui.c.ts_parser_new();
            _ = dvui.c.ts_parser_set_language(p, self.language);
            const tree = dvui.c.ts_parser_parse_string(p, null, text.ptr, @intCast(text.len));

            var errorOffset: u32 = undefined;
            var errorType: dvui.c.TSQueryError = undefined;
            const query = dvui.c.ts_query_new(self.language, self.queries.ptr, @intCast(self.queries.len), &errorOffset, &errorType);

            const parser: Parser = .{ .parser = p.?, .tree = tree.?, .query = query.? };
            dvui.dataSet(null, id, name, parser);
            dvui.dataSetDeinitFunction(null, id, name, &Parser.deinit);
            break :blk dvui.dataGetPtr(null, id, name, Parser).?;
        };

        return .{
            .ts = self,
            .parser = parser,
            .text = text,
            .query_cursor = dvui.c.ts_query_cursor_new().?,
        };
    }

    pub const Parser = struct {
        parser: *dvui.c.TSParser,
        tree: *dvui.c.TSTree,
        query: *dvui.c.TSQuery,

        pub fn deinit(ptr: *anyopaque) void {
            const self: *@This() = @ptrCast(@alignCast(ptr));

            dvui.c.ts_query_delete(self.query);
            dvui.c.ts_tree_delete(self.tree);
            dvui.c.ts_parser_delete(self.parser);
        }
    };
} else void;

test {
    //std.debug.print("DVUI test\n", .{});
    std.testing.refAllDecls(@This());
}
