import QtQuick
import Quickshell
import Quickshell.Io

FocusScope {
    id: root
    property bool active: false
    property bool ready: false
    property bool expectedExit: false
    property bool modified: false
    property bool managed: false
    property string noteId: ""
    property string noteTitle: ""
    property string parentId: ""
    property string mode: "normal"
    property var pendingNote: null
    property bool insertAfterOpen: false
    property string requestedId: ""
    property var grid: []
    property var highlights: ({})
    property var cursorModes: []
    property var cursorStyle: ({cursor_shape: "block", cell_percentage: 100})
    property int gridCols: 80
    property int gridRows: 24
    property int cursorRow: 0
    property int cursorCol: 0
    property bool blink: true
    property color defaultFg: Theme.ink
    property color defaultBg: Theme.inputBackground
    readonly property real cellWidth: Math.max(1, metrics.advanceWidth("M"))
    readonly property real cellHeight: Math.ceil(metrics.height)
    readonly property int columns: Math.max(20, Math.floor(width / cellWidth))
    readonly property int rows: Math.max(5, Math.floor(height / cellHeight))
    signal editorError(string message)
    signal saved(string id)
    signal closed()
    signal navigationRequested()
    signal noteStateChanged()

    FontMetrics { id: metrics; font.family: Theme.font; font.pixelSize: 14 }
    function palette() {
        return {ink:String(Theme.ink),inputBackground:String(Theme.inputBackground),face:String(Theme.face),teal:String(Theme.teal),light:String(Theme.light),selectionText:String(Theme.selectionText),selection:String(Theme.selection),warning:String(Theme.warning),utility:String(Theme.utility),urgent:String(Theme.urgent)}
    }
    function send(value) { if (backend.running) backend.write(JSON.stringify(value) + "\n") }
    function openNote(note) {
        pendingNote = note
        requestedId = note.id
        if (!active) active = true
        if (backend.running) { send({op:"open",note:note}); pendingNote = null }
    }
    function focusEditor() { keyInput.forceActiveFocus() }
    function focusInsert() {
        focusEditor()
        if (ready && managed && noteId===requestedId) { input("<Esc>i"); insertAfterOpen=false }
        else insertAfterOpen=true
    }
    function input(keys) { send({op:"input",keys:keys}); blink=true; canvas.requestPaint() }
    function writeNote() { send({op:"write"}) }
    function renameNote(title) { send({op:"rename",title:title}) }
    function rgb(value, fallback) { return value === undefined || value < 0 ? fallback : "#" + ("000000" + value.toString(16)).slice(-6) }
    function blank() { return {text:" ",hl:0} }
    function resizeGrid(cols, count) {
        const next=[]
        for (let r=0;r<count;++r) {
            const line=[]
            for (let c=0;c<cols;++c) line.push(grid[r] && grid[r][c] ? grid[r][c] : blank())
            next.push(line)
        }
        grid=next; gridCols=cols; gridRows=count
    }
    function redraw(events) {
        for (const event of events) {
            const name=event[0]
            for (let i=1;i<event.length;++i) {
                const a=event[i]
                if (name === "grid_resize" && a[0] === 1) resizeGrid(a[1],a[2])
                else if (name === "grid_clear" && a[0] === 1) {
                    for(let r=0;r<gridRows;++r) for(let c=0;c<gridCols;++c) grid[r][c]=blank()
                } else if (name === "grid_line" && a[0] === 1 && grid[a[1]]) {
                    let col=a[2],hl=0
                    for (const cell of a[3]) {
                        if (cell.length>1) hl=cell[1]
                        const count=cell.length>2 ? cell[2] : 1
                        for(let n=0;n<count;++n) { if(col<gridCols) grid[a[1]][col]={text:cell[0],hl:hl}; ++col }
                    }
                } else if (name === "grid_scroll" && a[0] === 1) {
                    const old=grid.map(row=>row.slice())
                    for(let r=a[1];r<a[2];++r) for(let c=a[3];c<a[4];++c) {
                        const sr=r+a[5],sc=c+a[6]
                        grid[r][c]=sr>=a[1] && sr<a[2] && sc>=a[3] && sc<a[4] ? old[sr][sc] : blank()
                    }
                } else if (name === "grid_cursor_goto" && a[0] === 1) { cursorRow=a[1];cursorCol=a[2];blink=true }
                else if (name === "hl_attr_define") highlights[a[0]]=a[1]
                else if (name === "default_colors_set") { defaultFg=rgb(a[0],Theme.ink);defaultBg=rgb(a[1],Theme.inputBackground) }
                else if (name === "mode_info_set") cursorModes=a[1]
                else if (name === "mode_change") { mode=a[0];cursorStyle=cursorModes[a[1]] || {cursor_shape:"block",cell_percentage:100} }
            }
            if(name === "flush") canvas.requestPaint()
        }
    }
    function receive(message) {
        if(message.type === "redraw") redraw(message.events)
        else if(message.type === "ready") ready=true
        else if(message.type === "state") {
            modified=message.modified;managed=message.managed;noteId=message.id;noteTitle=message.title;parentId=message.parent_id
            noteStateChanged()
            if(managed && insertAfterOpen && noteId===requestedId){insertAfterOpen=false;input("<Esc>i")}
        } else if(message.type === "saved") saved(message.id)
        else if(message.type === "navigation") navigationRequested()
        else if(message.type === "error") editorError(message.error)
        else if(message.type === "exit") {
            expectedExit=true; active=false; ready=false; modified=false; managed=false; noteId=""; insertAfterOpen=false
            if(message.code === 0) closed()
            else editorError("Neovim exited unexpectedly; reopen the selected note to restart it")
        }
    }
    function key(event) {
        if((event.modifiers & Qt.ControlModifier) && (event.modifiers & Qt.AltModifier)) {
            if(event.key===Qt.Key_H || event.key===Qt.Key_W){navigationRequested();event.accepted=true;return}
            if(event.key===Qt.Key_L){focusEditor();event.accepted=true;return}
        }
        if(event.key === Qt.Key_F6) { navigationRequested();event.accepted=true;return }
        const special={}
        special[Qt.Key_Escape]="Esc";special[Qt.Key_CapsLock]="Esc";special[Qt.Key_Return]="CR";special[Qt.Key_Enter]="CR"
        special[Qt.Key_Backspace]="BS";special[Qt.Key_Delete]="Del";special[Qt.Key_Insert]="Insert"
        special[Qt.Key_Tab]="Tab";special[Qt.Key_Backtab]="S-Tab"
        special[Qt.Key_Left]="Left";special[Qt.Key_Right]="Right";special[Qt.Key_Up]="Up";special[Qt.Key_Down]="Down"
        special[Qt.Key_Home]="Home";special[Qt.Key_End]="End";special[Qt.Key_PageUp]="PageUp";special[Qt.Key_PageDown]="PageDown"
        let name=special[event.key] || ""
        if(event.key>=Qt.Key_F1 && event.key<=Qt.Key_F35) name="F"+(event.key-Qt.Key_F1+1)
        let prefix=""
        if(event.modifiers & Qt.ControlModifier) prefix+="C-"
        if(event.modifiers & Qt.AltModifier) prefix+="M-"
        if(event.modifiers & Qt.MetaModifier) prefix+="D-"
        if(name) {
            if((event.modifiers & Qt.ShiftModifier) && name!=="S-Tab") prefix+="S-"
            input("<"+prefix+name+">")
        } else if(prefix) {
            if(event.key>=Qt.Key_A && event.key<=Qt.Key_Z) name=String.fromCharCode(event.key).toLowerCase()
            else if(event.key === Qt.Key_Space) name="Space"
            else name=event.text
            if(name) input("<"+prefix+name+">")
        } else if(event.text) input(event.text.replace(/</g,"<LT>"))
        event.accepted=true
    }
    function mouseModifiers(mods) { return ((mods & Qt.ShiftModifier)?"S-":"")+((mods & Qt.ControlModifier)?"C-":"")+((mods & Qt.AltModifier)?"A-":"") }
    function mouse(button,action,x,y,mods) {
        send({op:"mouse",button:button,action:action,modifiers:mouseModifiers(mods),row:Math.max(0,Math.min(gridRows-1,Math.floor(y/cellHeight))),col:Math.max(0,Math.min(gridCols-1,Math.floor(x/cellWidth)))})
    }
    onActiveFocusChanged:{blink=true;canvas.requestPaint();send({op:"focus",active:activeFocus})}
    onColumnsChanged: resizeDelay.restart()
    onRowsChanged: resizeDelay.restart()
    Timer { id: resizeDelay; interval:50; onTriggered: root.send({op:"resize",cols:root.columns,rows:root.rows}) }
    Timer { interval:500;repeat:true;running:root.activeFocus && root.active;onTriggered:{root.blink=!root.blink;canvas.requestPaint()} }
    Rectangle { anchors.fill:parent;color:root.defaultBg }
    Canvas {
        id:canvas
        anchors.fill:parent
        onPaint: {
            const ctx=getContext("2d")
            ctx.reset();ctx.fillStyle=root.defaultBg;ctx.fillRect(0,0,width,height)
            const cw=root.cellWidth,ch=root.cellHeight
            // Paint all backgrounds before wide Unicode glyphs and combining clusters.
            for(let r=0;r<root.gridRows;++r) for(let c=0;c<root.gridCols;++c) {
                const cell=(root.grid[r]||[])[c];if(!cell)continue
                const hl=root.highlights[cell.hl]||{}
                let fg=root.rgb(hl.foreground,root.defaultFg),bg=root.rgb(hl.background,root.defaultBg)
                if(hl.reverse){const swap=fg;fg=bg;bg=swap}
                ctx.fillStyle=bg;ctx.fillRect(c*cw,r*ch,cw,ch)
            }
            for(let r=0;r<root.gridRows;++r) for(let c=0;c<root.gridCols;++c) {
                const cell=(root.grid[r]||[])[c];if(!cell || !cell.text || cell.text===" ")continue
                const hl=root.highlights[cell.hl]||{}
                let fg=root.rgb(hl.foreground,root.defaultFg),bg=root.rgb(hl.background,root.defaultBg)
                if(hl.reverse)fg=bg
                ctx.fillStyle=fg;ctx.font=(hl.italic?"italic ":"")+(hl.bold?"bold ":"")+"14px '"+Theme.font+"'"
                ctx.fillText(cell.text,c*cw,r*ch+metrics.ascent)
                if(hl.underline || hl.undercurl){ctx.fillStyle=root.rgb(hl.special,fg);ctx.fillRect(c*cw,(r+1)*ch-2,cw,1)}
                if(hl.strikethrough)ctx.fillRect(c*cw,r*ch+ch/2,cw,1)
            }
            if(root.activeFocus && root.blink && root.active) {
                const shape=root.cursorStyle.cursor_shape||"block",percent=(root.cursorStyle.cell_percentage||100)/100
                ctx.fillStyle=Theme.teal
                ctx.globalAlpha=shape==="block"?0.48:1
                if(shape==="vertical")ctx.fillRect(root.cursorCol*cw,root.cursorRow*ch,Math.max(2,cw*percent),ch)
                else if(shape==="horizontal")ctx.fillRect(root.cursorCol*cw,(root.cursorRow+1)*ch-ch*percent,cw,Math.max(2,ch*percent))
                else ctx.fillRect(root.cursorCol*cw,root.cursorRow*ch,cw,ch)
                ctx.globalAlpha=1
            }
        }
    }
    MouseArea {
        anchors.fill:parent
        acceptedButtons:Qt.LeftButton|Qt.RightButton|Qt.MiddleButton
        function buttonName(button){return button===Qt.RightButton?"right":button===Qt.MiddleButton?"middle":"left"}
        onPressed: event=>{root.focusEditor();root.mouse(buttonName(event.button),"press",event.x,event.y,event.modifiers)}
        onReleased: event=>root.mouse(buttonName(event.button),"release",event.x,event.y,event.modifiers)
        onPositionChanged: event=>{if(pressed)root.mouse(buttonName(pressedButtons),"drag",event.x,event.y,event.modifiers)}
        onWheel: event=>{const amount=Math.abs(event.angleDelta.y)>Math.abs(event.angleDelta.x)?event.angleDelta.y:event.angleDelta.x;root.mouse("wheel",Math.abs(event.angleDelta.y)>Math.abs(event.angleDelta.x)?(amount>0?"up":"down"):(amount>0?"left":"right"),event.x,event.y,event.modifiers)}
    }
    TextInput {
        id:keyInput
        width:1;height:1;opacity:0;focus:true
        Keys.onPressed:event=>root.key(event)
        onTextEdited:{if(text.length){root.send({op:"paste",text:text});clear()}}
    }
    Process {
        id:backend
        running:root.active
        stdinEnabled:true
        command:["python3",Quickshell.shellDir+"/../hypr/scripts/joplin-nvim.py"]
        onStarted:{
            root.expectedExit=false;root.ready=false;root.modified=false;root.managed=false;root.grid=[];root.highlights={}
            write(JSON.stringify({op:"init",cols:root.columns,rows:root.rows,palette:root.palette()})+"\n")
            if(root.pendingNote){root.send({op:"open",note:root.pendingNote});root.pendingNote=null}
        }
        stdout:SplitParser {onRead:data=>{try{root.receive(JSON.parse(data))}catch(error){root.editorError("Neovim UI protocol error: "+String(error))}}}
        onExited:(code,status)=>{root.active=false;root.ready=false;if(!root.expectedExit)root.editorError("Neovim backend stopped. Reopen the selected note to restart it.")}
    }
}
