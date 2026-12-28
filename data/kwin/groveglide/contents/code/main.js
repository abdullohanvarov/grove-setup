"use strict";
// Only opacity, position and size are animated, so the graphics chip redraws ready-made pictures and nothing else.
const skip = ["ksmserver ksmserver", "ksmserver-logout-greeter ksmserver-logout-greeter", "kscreenlocker_greet kscreenlocker_greet", "ksplashqml ksplashqml"];
const shell = w => w.windowClass.indexOf("plasmashell") !== -1;
const panelPopup = w => w.appletPopup || (shell(w) && w.notification) || w.criticalNotification;
const small = w => w.popupWindow || w.popupMenu || w.dropdownMenu || w.tooltip || w.comboBox || w.outline || w.onScreenDisplay || w.notification || (!w.managed && !w.utility);
const T = ms => animationTime(ms);

function wanted(w) { return skip.indexOf(w.windowClass) === -1 && (panelPopup(w) || small(w)); }
// Where it comes from: under the top panel, above the dock, or the middle of the screen (search)
function shift(w) {
    const s = w.screen.geometry, g = w.geometry;
    if (g.y - s.y < 90) return -14;
    if (g.y + g.height > s.y + s.height - 130) return 14;
    return 0;
}
function stop(w, k) { if (w[k]) { cancel(w[k]); delete w[k]; } }

function added(w) {
    if (effects.hasActiveFullScreenEffect || !w.visible || w.dock || !wanted(w) || !effect.grab(w, Effect.WindowAddedGrabRole)) return;
    if (!panelPopup(w)) { w.glideIn = animate({ window: w, type: Effect.Opacity, duration: T(110), curve: QEasingCurve.OutQuad, from: 0, to: 1 }); return; }
    const y = shift(w);
    w.glideIn = animate({ window: w, duration: T(230), curve: QEasingCurve.OutQuint, animations: [
        { type: Effect.Opacity, duration: T(120), curve: QEasingCurve.OutQuad, from: 0, to: 1 },
        { type: Effect.Translation, from: { value1: 0, value2: y }, to: { value1: 0, value2: 0 } },
        { type: Effect.Scale, from: y ? 0.98 : 0.95, to: 1 } ] });
}
function closed(w) {
    if (effects.hasActiveFullScreenEffect || !w.visible || w.skipsCloseAnimation || w.dock || !wanted(w) || !effect.grab(w, Effect.WindowClosedGrabRole)) return;
    stop(w, "glideIn");
    if (!panelPopup(w)) { w.glideOut = animate({ window: w, type: Effect.Opacity, duration: T(90), curve: QEasingCurve.OutQuad, from: 1, to: 0 }); return; }
    w.glideOut = animate({ window: w, duration: T(130), curve: QEasingCurve.OutQuad, animations: [
        { type: Effect.Opacity, from: 1, to: 0 },
        { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: { value1: 0, value2: shift(w) * .6 } } ] });
}
function grabbed(w, role) {
    if (role === Effect.WindowAddedGrabRole && w.glideIn && effect.isGrabbed(w, role)) stop(w, "glideIn");
    if (role === Effect.WindowClosedGrabRole && w.glideOut && effect.isGrabbed(w, role)) stop(w, "glideOut");
}
// The dock slides instead of popping in and out. KWin only says "changed", so the state is tracked here;
// a dock that nothing covers is always showing, which corrects a wrong start.
function covered(d) {
    const g = d.geometry;
    return effects.stackingOrder.some(w => w.normalWindow && !w.minimized && w.onCurrentDesktop && w.x < g.x + g.width && w.x + w.width > g.x && w.y < g.y + g.height && w.y + w.height > g.y);
}
function dock(w) {
    if (!w.dock || !w.windowHiddenChanged) return;
    w.glideHidden = false;
    w.windowHiddenChanged.connect(() => {
        const hide = w.glideHidden = !w.glideHidden && covered(w);
        const s = w.screen.geometry, g = w.geometry, d = g.y - s.y > s.height / 2 ? s.y + s.height - g.y : s.y - (g.y + g.height);
        stop(w, "glideDock");
        w.glideDock = animate({ window: w, duration: T(hide ? 220 : 280), curve: hide ? QEasingCurve.InQuad : QEasingCurve.OutQuint, animations: [
            { type: Effect.Translation, from: { value1: 0, value2: hide ? 0 : d }, to: { value1: 0, value2: hide ? d : 0 } },
            { type: Effect.Opacity, from: hide ? 1 : 0, to: hide ? 0 : 1 } ] });   // the fade keeps it from showing on a monitor below
    });
}
effects.windowAdded.connect(w => { dock(w); added(w); });
effects.windowClosed.connect(closed);
effects.windowDataChanged.connect(grabbed);
for (const w of effects.stackingOrder) dock(w);
