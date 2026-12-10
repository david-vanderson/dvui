//! Provides a consistent API for interacting with the backend

const std = @import("std");
const builtin = @import("builtin");
const dvui = @import("dvui.zig");

const Implementation = @import("backend");
const Backend = @This();

pub const Common = @import("backends/common.zig");

pub const GenericError = std.mem.Allocator.Error || error{BackendError};
pub const TextureError = GenericError || error{ TextureCreate, TextureRead, TextureUpdate, NotImplemented };

/// The current implementation used
pub const kind = Implementation.kind;

impl: *Implementation,
render_impl: if (dvui.render_backend.kind == .default) void else *dvui.render_backend,

pub const init = if (dvui.render_backend.kind == .default) initDefault else initRenderer;

fn initDefault(impl: *Implementation) Backend {
    return .{ .impl = impl, .render_impl = {} };
}

fn initRenderer(impl: *Implementation, render_impl: *dvui.render_backend) Backend {
    return .{ .impl = impl, .render_impl = render_impl };
}

/// Get monotonic nanosecond timestamp. Doesn't have to be system time.
pub fn nanoTime(self: Backend) i128 {
    return self.impl.nanoTime();
}

/// Get wall-clock timestamp. Might go backwards if user adjusts system time.
pub fn realTime(self: Backend) i128 {
    return self.impl.realTime();
}

/// Sleep for nanoseconds.
pub fn sleep(self: Backend, ns: u64) void {
    return self.impl.sleep(ns);
}

/// Called by dvui during `dvui.Window.begin`, so prior to any dvui
/// rendering.  Use to setup anything needed for this frame.  The arena
/// arg is cleared before `dvui.Window.begin` is called next, useful for any
/// temporary allocations needed only for this frame.
pub fn begin(self: Backend, arena: std.mem.Allocator) GenericError!void {
    try self.impl.begin(arena);
    if (dvui.render_backend.kind != .default) {
        if (@hasDecl(dvui.render_backend, "beginWithSize")) {
            try self.render_impl.beginWithSize(arena, self.impl.pixelSize());
        } else {
            try self.render_impl.begin(arena);
        }
    }
}

/// Called during `dvui.Window.end` before freeing any memory for the current frame.
pub fn end(self: Backend) GenericError!void {
    if (dvui.render_backend.kind != .default) try self.render_impl.end();
    try self.impl.end();
}

/// Return size of the window in physical pixels.  For a 300x200 retina
/// window (so actually 600x400), this should return 600x400.
pub fn pixelSize(self: Backend) dvui.Size.Physical {
    return self.impl.pixelSize();
}

/// Return size of the window in logical pixels.  For a 300x200 retina
/// window (so actually 600x400), this should return 300x200.
pub fn windowSize(self: Backend) dvui.Size.Natural {
    return self.impl.windowSize();
}

/// Return current system content scaling.  This is separate from pixel scaling
/// (like retina screens), which dvui gets from pixelSize()/windowSize().
///
/// This is usually set by the user in their window system settings.  It can
/// change if the user changes it (rare), or if a window moves from one monitor
/// to another.
pub fn contentScale(self: Backend) f32 {
    return self.impl.contentScale();
}

/// Render a triangle list using the idx indexes into the vtx vertexes
/// clipped to to `clipr` (if given).  Vertex positions and `clipr` are in
/// physical pixels.  If `texture` is given, the vertexes uv coords are
/// normalized (0-1). `clipr` (if given) has whole pixel values.
pub fn drawClippedTriangles(self: Backend, texture: ?dvui.Texture, vtx: []const dvui.Vertex, idx: []const dvui.Vertex.Index, clipr: ?dvui.Rect.Physical) GenericError!void {
    if (dvui.render_backend.kind == .default) {
        try self.impl.drawClippedTriangles(texture, vtx, idx, clipr);
    } else {
        try self.renderer().drawClippedTriangles(self.impl.pixelSize(), texture, vtx, idx, clipr);
    }
}

/// Create a `dvui.Texture` from premultiplied alpha `pixels` in RGBA.  The
/// returned pointer is what will later be passed to `drawClippedTriangles`.
pub fn textureCreate(self: Backend, maybe_pixels: ?[*]const u8, options: dvui.Texture.CreateOptions) TextureError!dvui.Texture {
    return self.renderer().textureCreate(maybe_pixels, options);
}

/// Update a `dvui.Texture` from premultiplied alpha `pixels` in RGBA.  The
/// passed in texture must be created  with textureCreate
pub fn textureUpdate(self: Backend, texture: dvui.Texture, pixels: [*]const u8) TextureError!void {
    // we can handle backends that dont support textureUpdate by using destroy and create again!
    if (comptime !@hasDecl(@TypeOf(self.renderer().*), "textureUpdate")) return TextureError.NotImplemented else {
        return self.renderer().textureUpdate(texture, pixels);
    }
}

/// Update a sub-rectangle of a `dvui.Texture` from premultiplied alpha
/// `pixels`. The pixel pointer must point to the start of the full texture
/// row that contains the sub-rect (i.e. same pointer as full update, with
/// pitch = texture.width * bpp). The backend reads only the rows/columns
/// within the given rect.
pub fn textureUpdateSubRect(self: Backend, texture: dvui.Texture, pixels: [*]const u8, x: u32, y: u32, w: u32, h: u32) TextureError!void {
    if (comptime !@hasDecl(Implementation, "textureUpdateSubRect")) return TextureError.NotImplemented else {
        return self.impl.textureUpdateSubRect(texture, pixels, x, y, w, h);
    }
}

/// See `dvui.Texture.updatePlanar`.
pub fn textureUpdatePlanar(self: Backend, texture: dvui.Texture, planes: []const dvui.Texture.PlaneUpdate) TextureError!void {
    if (comptime !@hasDecl(Implementation, "textureUpdatePlanar")) return TextureError.NotImplemented else {
        return self.impl.textureUpdatePlanar(texture, planes);
    }
}

/// Destroy `texture` made with `textureCreate`. After this call, this texture
/// pointer will not be used by dvui.
pub fn textureDestroy(self: Backend, texture: dvui.Texture) void {
    // std.debug.print("destroy ptr {} w: {}, h:{}\n", .{ @intFromPtr(texture.ptr), texture.width, texture.height });
    return self.renderer().textureDestroy(texture);
}

/// Create a `dvui.Texture.Target` that can be rendered to with `renderTarget`.  The
/// returned pointer is what will later be passed to `drawClippedTriangles`.
///
/// Texture will be initialized to all transparent black pixels (all zeros).
pub fn textureCreateTarget(self: Backend, options: dvui.Texture.CreateOptions) TextureError!dvui.TextureTarget {
    return self.renderer().textureCreateTarget(options);
}

/// True if the backend threw this texture away, and usage code must generate a
/// new texture.  The old texture does not need to be destroyed.
///
/// On web this can happen in a background browser tab, especially on mobile
/// (js event "webglcontextlost").
pub fn textureLost(self: Backend, texture: dvui.Texture) bool {
    if (comptime @hasDecl(Implementation, "textureLost")) {
        return self.impl.textureLost(texture);
    } else {
        return false;
    }
}

/// Same as `textureLost` for texture targets.
pub fn textureLostTarget(self: Backend, texture: dvui.TextureTarget) bool {
    if (comptime @hasDecl(Implementation, "textureLostTarget")) {
        return self.impl.textureLostTarget(texture);
    } else {
        return false;
    }
}

/// Whether the backend can read back a rectangle of the current render target — see
/// `readPixels`. Optional: a backend that cannot simply lacks the decl.
pub const support_read_pixels = @hasDecl(Implementation, "readPixels");

/// Read back `rect` of the current render target (straight RGBA, `rect.w * rect.h * 4` bytes) —
/// what has been drawn there so far this frame. Only when `support_read_pixels`.
pub fn readPixels(self: Backend, rect: dvui.Rect.Physical, pixels_out: [*]u8) TextureError!void {
    if (!support_read_pixels) return TextureError.TextureRead;
    return self.renderer().readPixels(rect, pixels_out);
}

/// How a texture's texels combine with what is already in the target when drawn. `over` is
/// the premultiplied source-over every texture is created with. `add` sums texel and target
/// (colour and alpha alike) — what a weighted-tap filter needs to average translucent
/// sources, where source-over with running weights overshoots. `copy` writes the texel
/// (alpha included) over the target — a frost that replaces what it covers.
pub const TextureBlend = enum { over, add, copy };

/// Whether `textureBlend` is available. Optional: a backend that cannot simply lacks the decl.
pub const support_texture_blend = @hasDecl(Implementation, "textureBlend");

/// Set how `texture` blends when drawn, until set again. Only when `support_texture_blend`.
pub fn textureBlend(self: Backend, texture: dvui.Texture, blend: TextureBlend) TextureError!void {
    if (!support_texture_blend) return TextureError.NotImplemented;
    return self.renderer().textureBlend(texture, blend);
}

/// Read pixel data (RGBA) from `texture` into `pixels_out`.
pub fn textureReadTarget(self: Backend, texture: dvui.TextureTarget, pixels_out: [*]u8) TextureError!void {
    return self.renderer().textureReadTarget(texture, pixels_out);
}

/// Clear `texture` made with `Target.Create` so it contains all transparent
/// black pixels (all zeros).
pub fn textureClearTarget(self: Backend, texture: dvui.Texture.Target) void {
    return self.renderer().textureClearTarget(texture);
}

/// Destroy `texture` made with `Target.Create`. After this call, this texture
/// pointer will not be used by dvui.
pub fn textureDestroyTarget(self: Backend, texture: dvui.Texture.Target) void {
    return self.renderer().textureDestroyTarget(texture);
}

/// Convert `target` made with `textureCreateTarget` into return texture
/// as if made by `textureCreate`.  target will be destroyed.
pub fn textureFromTarget(self: Backend, target: dvui.TextureTarget) TextureError!dvui.Texture {
    return self.renderer().textureFromTarget(target);
}

/// Get a temporary drawable texture from this target, as if made by
/// `textureCreate` and then passed to `textureDestroyLater`.  target is not
/// destroyed.
pub fn textureFromTargetTemp(self: Backend, target: dvui.TextureTarget) TextureError!dvui.Texture {
    return self.renderer().textureFromTargetTemp(target);
}

/// Render future `drawClippedTriangles` to the passed `texture` (or screen
/// if null).
pub fn renderTarget(self: Backend, texture: ?dvui.TextureTarget) GenericError!void {
    return self.renderer().renderTarget(texture);
}

fn renderer(self: Backend) if (dvui.render_backend.kind == .default) *Implementation else *dvui.render_backend {
    return if (dvui.render_backend.kind == .default)
        self.impl
    else
        self.render_impl;
}

/// Set the cursor based on dvui's request.
///
/// Called by `dvui.Window.end` by default. See `dvui.Window.endOptions`
pub fn setCursor(self: Backend, cursor: dvui.enums.Cursor) void {
    self.impl.setCursor(cursor);
}
/// Manage text input.
///
/// Called by `dvui.Window.end` by default. See `dvui.Window.endOptions`
pub fn textInputRect(self: Backend, rect: ?dvui.Rect.Natural) void {
    self.impl.textInputRect(rect);
}
/// Render the Window to the OS now.
///
/// Called by `dvui.Window.end` by default. See `dvui.Window.endOptions`
pub fn renderPresent(self: Backend) void {
    if (dvui.render_backend.kind != .default and @hasDecl(dvui.render_backend, "renderPresent")) {
        self.render_impl.renderPresent();
    }
    self.impl.renderPresent();
}

/// Request a paste.
pub fn clipboardPasteRequest(self: Backend) GenericError!void {
    try self.impl.clipboardPasteRequest();
}

/// Get the primary-selection text (X11/Wayland middle-click buffer).
/// Empty on unsupported backends.
pub fn primarySelectionText(self: Backend) GenericError![]const u8 {
    if (comptime !@hasDecl(Implementation, "primarySelectionText")) return &.{};
    return try self.impl.primarySelectionText();
}

/// Set clipboard content (text only)
pub fn clipboardTextSet(self: Backend, text: []const u8) GenericError!void {
    return self.impl.clipboardTextSet(text);
}

/// Open URL in system browser.  If using the web backend, new_window controls
/// whether to navigate the current page to the url or open in a new window/tab.
pub fn openURL(self: Backend, url: []const u8, new_window: bool) GenericError!void {
    return self.impl.openURL(url, new_window);
}

/// Get the preferredColorScheme if available
pub fn preferredColorScheme(self: Backend) ?dvui.enums.ColorScheme {
    return self.impl.preferredColorScheme();
}

/// Get the prefersReducedMotion if available
pub fn prefersReducedMotion(self: Backend) bool {
    return self.impl.prefersReducedMotion();
}

/// Called by `dvui.refresh` when it is called from a background
/// thread.  Used to wake up the gui thread.  It only has effect if you
/// are using `dvui.Window.waitTime` or some other method of waiting until
/// a new event comes in.
pub fn refresh(self: Backend) void {
    return self.impl.refresh();
}

/// Initialize accessKit from `Window.begin`. Returns `true` if access kit was initialized
// NOTE: Also requires `pub fn accessKitShouldInitialize(self) bool` to be implemented
pub fn accessKitInitInBegin(self: Backend, accessKit: *dvui.AccessKit) GenericError!void {
    if (!dvui.accesskit_enabled or !@hasDecl(Implementation, "accessKitShouldInitialize")) return;
    if (self.impl.accessKitShouldInitialize()) {
        accessKit.initialize();
        try self.impl.accessKitInitInBegin();
    }
}

/// Get native OS window handle.
pub fn native(self: Backend, window: *dvui.Window) dvui.Window.Native {
    if (comptime !@hasDecl(Implementation, "native")) {
        return switch (builtin.os.tag) {
            .windows => .{ .hwnd = null },
            .macos => .{ .cocoa_window = null },
            else => {},
        };
    } else {
        return self.impl.native(window);
    }
}

/// Set OS window title.
pub fn title(self: Backend, window: *dvui.Window, new_title: []const u8) void {
    if (comptime @hasDecl(Implementation, "title")) {
        self.impl.title(window, new_title);
    } else {
        dvui.log.debug("title: unimplemented in backend {s}", .{@tagName(kind)});
    }
}

/// Set the OS window state (fullscreen, maximize, normal).
pub fn windowStateSet(self: Backend, window: *dvui.Window, state: dvui.enums.WindowState) void {
    if (comptime @hasDecl(Implementation, "windowStateSet")) {
        self.impl.windowStateSet(window, state);
    } else {
        dvui.log.debug("windowStateSet: unimplemented in backend {s}", .{@tagName(kind)});
    }
}

// We need a comptime support flag per Backend, and the argument type is not obvious at call site so
// check expectation while we are at it.
pub const support_child_os_wins = if (@hasDecl(Implementation, "initWindowSecondary"))
    if (initWindowSecondarySignatureCheck())
        true
    else
        @compileError(std.fmt.comptimePrint(
            \\ Wrong signature for `initWindowSecondary` in {t} backend.
            \\ If you are **not** trying to support `OsWindowWidget`, use another name for whatever you are doing ;-)
        , .{dvui.backend.kind}))
else
    false;
fn initWindowSecondarySignatureCheck() bool {
    const info = @typeInfo(@TypeOf(Implementation.initWindowSecondary)).@"fn";
    if (info.param_types.len != 3 or
        info.param_types[0] != *Implementation or
        info.param_types[1] != dvui.Id or
        info.param_types[2] != dvui.OsWindowWidget.InitOptions)
        return false;
    if (info.return_type == null or // Doesn't return anything
        info.return_type.? == Implementation or // Doesn't return error union
        @typeInfo(info.return_type.?).error_union.payload != Implementation) // Doesn't return the right things
        return false;
    return true;
}

test {
    @import("std").testing.refAllDecls(@This());
}
