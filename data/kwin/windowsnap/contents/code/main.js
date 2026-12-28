"use strict";
const saved = new Map();
workspace.windowRemoved.connect(w => saved.delete(String(w.internalId)));
function rect(g) {return {x:g.x,y:g.y,width:g.width,height:g.height};}
// The nearest monitor in that direction that lies beside this one, or undefined.
function neighbour(from, key) {
    const f = from.geometry, across = key==="Left"||key==="Right";
    let best, gap, share;
    for (const o of workspace.screens) {
        if (o === from) continue;
        const g = o.geometry;
        const d = key==="Left" ? f.x-(g.x+g.width) : key==="Right" ? g.x-(f.x+f.width) : key==="Up" ? f.y-(g.y+g.height) : g.y-(f.y+f.height);
        const s = across ? Math.min(f.y+f.height,g.y+g.height)-Math.max(f.y,g.y) : Math.min(f.x+f.width,g.x+g.width)-Math.max(f.x,g.x);
        if (d < -2 || s <= 0) continue;
        if (!best || d < gap-2 || d < gap+2 && s > share) { best=o; gap=d; share=s; }
    }
    return best;
}
// Half or quarter of an area. Apps that refuse to get that small still line up with the outer edge.
function place(w, a, side, row) {
    const midX=Math.floor(a.width/2), midY=Math.floor(a.height/2);
    const width=Math.max(side>0?a.width-midX:midX, w.minSize.width), height=row===0?a.height:Math.max(row>0?a.height-midY:midY, w.minSize.height);
    if (w.tile) w.tile=null;
    w.frameGeometry={x:side>0?a.x+a.width-width:a.x, y:row>0?a.y+a.height-height:a.y, width:width, height:height};
}
// Carries a tiled window over the edge: it arrives on the near side of the next monitor.
function carry(w, key, side, row, a) {
    const to = neighbour(w.output, key);
    if (!to || !w.moveable && w.maximizeMode!==3) return false;
    const b = workspace.clientArea(KWin.MaximizeArea, to, workspace.currentDesktop), old = saved.get(String(w.internalId));
    if (old) {   // the size to go back to moves along
        const width=Math.min(old.width,b.width), height=Math.min(old.height,b.height);
        saved.set(String(w.internalId), {x:Math.max(b.x,Math.min(b.x+old.x-a.x,b.x+b.width-width)), y:Math.max(b.y,Math.min(b.y+old.y-a.y,b.y+b.height-height)), width:width, height:height});
    }
    if (w.maximizeMode===3) { workspace.sendClientToScreen(w, to); return true; }
    if (key==="Left") side=1; else if (key==="Right") side=-1; else row = key==="Up"?1:-1;
    place(w, b, side, row);
    return true;
}
function snap(w, key) {
    if (!w || w.fullScreen || w.specialWindow || !w.normalWindow && !w.dialog) return;
    const id = String(w.internalId);
    const a = workspace.clientArea(KWin.MaximizeArea,w);
    const g = rect(w.frameGeometry);
    const near = (x,y) => Math.abs(x-y)<12;
    const maximized = w.maximizeMode===3;
    let side = 0, row = 0;
    const halfW=Math.max(a.width/2,w.minSize.width), halfH=Math.max(a.height/2,w.minSize.height);
    if (!maximized && near(g.width,halfW)) {
        if (near(g.x,a.x)) side=-1;
        if (near(g.x+g.width,a.x+a.width)) side=1;
        if (!near(g.height,a.height) && near(g.height,halfH)) {
            if (near(g.y,a.y)) row=-1;
            else if (near(g.y+g.height,a.y+a.height)) row=1;
            else side=0;
        } else if (!near(g.height,a.height)) side=0;
    }
    if (!side && !maximized) saved.set(id,g);
    // Already against that edge: on to the next monitor. Without one, everything below works as before.
    const atEdge = maximized ? key==="Up"||key==="Down" : key==="Left" ? side===-1 : key==="Right" ? side===1 : side && row===(key==="Up"?-1:1);
    if (atEdge && carry(w,key,side,row,a)) return;
    if (key==="Up" && (maximized || !side || row===-1)) {
        if (!maximized && w.maximizable) w.setMaximize(true,true);
        return;
    }
    if (key==="Down") {
        if (maximized) { w.setMaximize(false,false); return; }
        if (!side || row===1) {if (w.minimizable) w.minimized=true; return;}
    }
    if (!w.resizeable || !w.moveable && !maximized) return;
    let target;
    if (key==="Left" || key==="Right") {
        const dir=key==="Left"?-1:1;
        if (side===dir) return;
        if (side && !row) {
            target=saved.get(id);
            if (!target || target.x<a.x || target.y<a.y || target.x+target.width>a.x+a.width || target.y+target.height>a.y+a.height)
                target={x:a.x+a.width*0.15,y:a.y+a.height*0.15,width:a.width*0.7,height:a.height*0.7};
        }
        side=dir;
    } else row += key==="Up"?-1:1;
    if (maximized) w.setMaximize(false,false);
    if (target) { if (w.tile) w.tile=null; w.frameGeometry=target; }
    else place(w,a,side,row);
}
for (const key of ["Left","Right","Up","Down"])
    registerShortcut("KeyboardSnap"+key,"Keyboard Snap "+key,"",()=>snap(workspace.activeWindow,key));
