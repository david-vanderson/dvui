const std = @import("std");
const dvui = @import("../dvui.zig");

const Event = dvui.Event;
const Options = dvui.Options;
const Point = dvui.Point;
const Rect = dvui.Rect;
const RectScale = dvui.RectScale;
const Size = dvui.Size;
const Widget = dvui.Widget;
const WidgetData = dvui.WidgetData;

const ContextWidget = @This();

pub const InitOptions = struct {
    /// physical rect where right-click triggers the context menu
    rect: Rect.Physical,
};

const HoldState = struct {
    const Pending = enum {
        none,
        start, // first frame
        wait, // other frames
    };

    pending: Pending = .none,
    /// Seconds the touch has been held, accumulated via `dvui.secondsSinceLastFrame`.
    held: f32 = 0,
    press_p: Point.Physical = .{},
    button: dvui.enums.Button = .none,
    event_num: u16 = 0,
};

wd: WidgetData,
init_options: InitOptions,

prev_menu_root: ?dvui.MenuWidget.Root = null,
winId: dvui.Id,
focused: bool = false,
activePt: Point.Natural = .{},
hold: HoldState = .{},
/// The widget of this subwindow that had the focus as the menu opened, which
/// gets it back as the menu closes.
prev_focus: ?dvui.Id = null,

/// It's expected to call this when `self` is `undefined`
pub fn init(self: *ContextWidget, src: std.builtin.SourceLocation, init_opts: InitOptions, opts: Options) void {
    const defaults = Options{ .name = "Context" };
    self.* = .{
        .wd = WidgetData.init(src, .{}, defaults.override(opts).override(.{ .rect = dvui.parentGet().data().contentRectScale().rectFromPhysical(init_opts.rect) })),
        .init_options = init_opts,
        .winId = dvui.subwindowCurrentId(),
    };
    if (dvui.focusedWidgetIdInCurrentSubwindow()) |fid| {
        if (fid == self.wd.id) {
            self.focused = true;
        }
    }

    if (dvui.dataGet(null, self.data().id, "_activePt", Point.Natural)) |a| {
        self.activePt = a;
    }
    if (dvui.dataGet(null, self.data().id, "_prevFocus", dvui.Id)) |p| {
        self.prev_focus = p;
    }
    if (dvui.dataGet(null, self.data().id, "_hold", HoldState)) |h| {
        self.hold = h;
    }

    dvui.parentSet(self.widget());
    self.prev_menu_root = dvui.MenuWidget.Root.set(.{ .ptr = self, .close = menu_root_close });
    self.data().register();
    self.data().borderAndBackground(.{});
}

pub fn activePoint(self: *ContextWidget) ?Point.Natural {
    if (self.focused) {
        return self.activePt;
    }

    return null;
}

/// Closes the menu.  Where the focus of the subwindow is still the menu's, it
/// goes back to the widget that had it as the menu opened.
pub fn close(self: *ContextWidget) void {
    self.focused = false;
    self.hold = .{};
    const holds_focus = if (dvui.currentWindow().subwindows.get(self.winId)) |sw|
        sw.focused_widget_id == self.data().id
    else
        false;
    if (holds_focus) dvui.focusWidget(self.prev_focus, self.winId, null);
    self.prev_focus = null;
}

/// Used as a close callback for menus closing
fn menu_root_close(ptr: *anyopaque, _: dvui.MenuWidget.CloseReason) void {
    const self: *ContextWidget = @ptrCast(@alignCast(ptr));
    self.close();
}

pub fn widget(self: *ContextWidget) Widget {
    return Widget.init(self, data, rectFor, screenRectScale, minSizeForChild);
}

pub fn data(self: *ContextWidget) *WidgetData {
    return self.wd.validate();
}

pub fn rectFor(self: *ContextWidget, id: dvui.Id, min_size: Size, e: Options.Expand, g: Options.Gravity) Rect {
    _ = id;
    dvui.log.debug("{s}:{d} ContextWidget should not have normal child widgets, only menu stuff", .{ self.data().src.file, self.data().src.line });
    return dvui.placeIn(self.data().contentRect().justSize(), min_size, e, g);
}

pub fn screenRectScale(self: *ContextWidget, rect: Rect) RectScale {
    return self.data().contentRectScale().rectToRectScale(rect);
}

pub fn minSizeForChild(self: *ContextWidget, s: Size) void {
    self.data().minSizeMax(self.data().options.padSize(s));
}

fn openMenuAt(self: *ContextWidget, physical_pt: Point.Physical, event_num: u16) void {
    const fid = dvui.focusedWidgetIdInCurrentSubwindow();
    if (fid != self.data().id) self.prev_focus = fid;
    dvui.focusWidget(self.data().id, null, event_num);
    self.focused = true;

    self.activePt = physical_pt.toNatural();
    self.activePt.x += 1;

    dvui.refresh(null, @src(), self.data().id);
}

fn updateHold(self: *ContextWidget) void {
    if (self.hold.pending == .none or self.focused) return;

    // waiting to see if we will timeout, need to run frames in the rare case
    // the finger is not moving at all (can reproduce using a mouse with
    // "Simulate Touch")
    dvui.timer(self.data().id, 100_000);

    // don't add the time if this is the frame we got the touch down
    if (self.hold.pending == .start) {
        self.hold.pending = .wait;
    } else {
        self.hold.held += dvui.secondsSinceLastFrame();
    }

    const cw = dvui.currentWindow();
    const hold_menu_duration_s = @as(f32, @floatFromInt(cw.hold_menu_duration_ns)) / std.time.ns_per_s;
    if (self.hold.held >= hold_menu_duration_s) {
        self.hold.pending = .none;

        // prevent any button or other thing the finger might be on top of from firing on touch up
        dvui.captureMouse(null, 0);

        self.openMenuAt(self.hold.press_p, self.hold.event_num);
    }
}

pub fn processEvents(self: *ContextWidget) void {
    // Touch presses in our rect: capture here first so widgets underneath wait for release.
    if (!self.focused) {
        for (dvui.events()) |*e| {
            if (e.handled or e.evt != .mouse) continue;
            const me = e.evt.mouse;
            if (me.action == .press and me.button.touch() and self.init_options.rect.contains(me.p)) {
                // touch down inside our rect
                self.hold = .{
                    .pending = .start,
                    .held = 0,
                    .press_p = me.p,
                    .button = me.button,
                    .event_num = e.num,
                };
            } else if (self.hold.pending != .none and me.action == .release and me.button.touch()) {
                // touch up anywhere
                self.hold.pending = .none;
            } else if (self.hold.pending != .none and me.action == .motion and me.button.touch()) {
                const dp = me.p.diff(self.hold.press_p);
                const dps = dp.scale(1 / dvui.windowNaturalScale(), Point.Natural);
                if (@abs(dps.x) > dvui.Dragging.threshold or @abs(dps.y) > dvui.Dragging.threshold) {
                    self.hold.pending = .none;
                }
            }
        }
    }

    const evts = dvui.events();
    for (evts) |*e| {
        if (!dvui.eventMatchSimple(e, self.data()))
            continue;

        self.processEvent(e);
    }

    if (!self.focused) self.processKeys();

    self.updateHold();
}

/// The keys of `Window.keybinds` "context_menu" (the Menu key and Shift+F10)
/// open the menu where the focused widget lies within our rect, under that
/// widget.  A key the focused widget handled opens nothing.
fn processKeys(self: *ContextWidget) void {
    if (dvui.focusedSubwindowId() != self.winId) return;
    const fid = dvui.focusedWidgetId() orelse return;
    const fr = dvui.focusedWidgetRect() orelse return;
    if (!within(fr, self.init_options.rect)) return;

    for (dvui.events()) |*e| {
        if (e.handled or e.evt != .key or e.target_widgetId != fid) continue;
        const ke = e.evt.key;
        if (ke.action != .down or !ke.matchBind("context_menu")) continue;

        e.handle(@src(), self.data());
        const visible = fr.intersect(dvui.windowRectPixels());
        self.openMenuAt(if (visible.empty()) fr.bottomLeft() else visible.bottomLeft(), e.num);
        return;
    }
}

/// Whether `inner` lies within `outer`, give or take a pixel.
fn within(inner: Rect.Physical, outer: Rect.Physical) bool {
    const slack = 1;
    return inner.x >= outer.x - slack and inner.y >= outer.y - slack and
        inner.x + inner.w <= outer.x + outer.w + slack and inner.y + inner.h <= outer.y + outer.h + slack;
}

pub fn processEvent(self: *ContextWidget, e: *Event) void {
    switch (e.evt) {
        .mouse => |me| {
            if (me.action == .focus and me.button == .right) {
                // eat any right button focus events so they don't get
                // caught by the containing window cleanup and cause us
                // to lose the focus we are about to get from the right
                // press below
                e.handle(@src(), self.data());
            } else if (me.action == .press and me.button == .right) {
                e.handle(@src(), self.data());
                self.openMenuAt(me.p, e.num);
            }
        },
        else => {},
    }
}

pub fn deinit(self: *ContextWidget) void {
    defer if (dvui.widgetIsAllocated(self)) dvui.widgetFree(self);
    defer self.* = undefined;
    if (self.focused) {
        dvui.dataSet(null, self.data().id, "_activePt", self.activePt);
    }
    if (self.focused and self.prev_focus != null) {
        dvui.dataSet(null, self.data().id, "_prevFocus", self.prev_focus.?);
    } else {
        dvui.dataRemove(null, self.data().id, "_prevFocus");
    }
    if (self.hold.pending != .none) {
        dvui.dataSet(null, self.data().id, "_hold", self.hold);
    } else {
        dvui.dataRemove(null, self.data().id, "_hold");
    }

    // we are always given a rect, so we don't do normal layout, don't do these
    //self.data().minSizeSetAndRefresh();
    //self.data().minSizeReportToParent();

    _ = dvui.MenuWidget.Root.set(self.prev_menu_root);
    dvui.parentReset(self.data().id, self.data().parent);
}

test {
    @import("std").testing.refAllDecls(@This());
}

const TestPage = struct {
    var picked: u32 = 0;

    /// A box with a label and a button, its context menu with one item, and a
    /// button outside the box.
    fn frame() !dvui.App.Result {
        {
            var box = dvui.box(@src(), .{}, .{ .tag = "box", .padding = .all(10) });
            defer box.deinit();
            dvui.labelNoFmt(@src(), "label", .{}, .{ .tag = "label" });
            _ = dvui.button(@src(), "row", .{}, .{ .tag = "row" });

            const ctext = dvui.context(@src(), .{ .rect = box.data().borderRectScale().r }, .{});
            defer ctext.deinit();
            if (ctext.activePoint()) |cp| {
                var fw = dvui.floatingMenu(@src(), .{ .from = Rect.Natural.fromPoint(cp) }, .{});
                defer fw.deinit();
                if (dvui.menuItemLabel(@src(), "Pick", .{}, .{ .tag = "item" }) != null) {
                    picked += 1;
                    fw.close();
                }
            }
        }
        _ = dvui.button(@src(), "other", .{}, .{ .tag = "other" });
        return .ok;
    }

    fn focus(tag_name: []const u8) !void {
        dvui.focusWidget((try dvui.testing.tagGet(tag_name)).id, null, null);
        try dvui.testing.settle(frame);
    }

    fn menuShown() bool {
        const item = dvui.tagGet("item") orelse return false;
        return item.visible;
    }
};

test "the Menu key and Shift+F10 open the context menu under the focused widget, Escape gives the focus back" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();
    try dvui.testing.settle(TestPage.frame);

    const keys = [_]struct { code: dvui.enums.Key, mod: dvui.enums.Mod }{
        .{ .code = .menu, .mod = .none },
        .{ .code = .f10, .mod = .lshift },
    };
    for (keys) |key| {
        try TestPage.focus("row");
        try std.testing.expect(!TestPage.menuShown());

        try dvui.testing.pressKey(key.code, key.mod);
        try dvui.testing.settle(TestPage.frame);
        try std.testing.expect(TestPage.menuShown());
        // the menu has the focus, as a menu opened by a click: Down goes to its first item
        try dvui.testing.expectNotFocused("row");
        try dvui.testing.pressKey(.down, .none);
        try dvui.testing.settle(TestPage.frame);
        try dvui.testing.expectFocused("item");

        // the menu opens under the row, at its left edge
        const row = (try dvui.testing.tagGet("row")).rect;
        const item = (try dvui.testing.tagGet("item")).rect;
        // within the menu's border and padding
        const near = 16 * dvui.windowNaturalScale();
        try std.testing.expect(item.y >= row.y + row.h);
        try std.testing.expect(item.y < row.y + row.h + near);
        try std.testing.expect(item.x >= row.x);
        try std.testing.expect(item.x < row.x + near);

        try dvui.testing.pressKey(.escape, .none);
        try dvui.testing.settle(TestPage.frame);
        try std.testing.expect(!TestPage.menuShown());
        try dvui.testing.expectFocused("row");
    }

    // an item picked by the keyboard closes the menu and gives the focus back
    TestPage.picked = 0;
    try dvui.testing.pressKey(.menu, .none);
    try dvui.testing.settle(TestPage.frame);
    try dvui.testing.pressKey(.down, .none);
    try dvui.testing.settle(TestPage.frame);
    try dvui.testing.pressKey(.enter, .none);
    try dvui.testing.settle(TestPage.frame);
    try std.testing.expectEqual(1, TestPage.picked);
    try std.testing.expect(!TestPage.menuShown());
    try dvui.testing.expectFocused("row");
}

test "the keys of the context menu open nothing where the focus is outside its rect, or with other modifiers" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();
    try dvui.testing.settle(TestPage.frame);

    try TestPage.focus("other");
    try dvui.testing.pressKey(.menu, .none);
    try dvui.testing.settle(TestPage.frame);
    try std.testing.expect(!TestPage.menuShown());
    try dvui.testing.expectFocused("other");

    try TestPage.focus("row");
    try dvui.testing.pressKey(.f10, .none);
    try dvui.testing.pressKey(.f10, .lcontrol);
    try dvui.testing.settle(TestPage.frame);
    try std.testing.expect(!TestPage.menuShown());
}

test "a context menu opened by a right click gives the focus back to the widget that had it" {
    var t = try dvui.testing.init(.{});
    defer t.deinit();
    try dvui.testing.settle(TestPage.frame);

    try TestPage.focus("other");
    try dvui.testing.moveTo("label");
    try dvui.testing.click(.right);
    try dvui.testing.settle(TestPage.frame);
    try std.testing.expect(TestPage.menuShown());

    try dvui.testing.pressKey(.escape, .none);
    try dvui.testing.settle(TestPage.frame);
    try std.testing.expect(!TestPage.menuShown());
    try dvui.testing.expectFocused("other");
}
