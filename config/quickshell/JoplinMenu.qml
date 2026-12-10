import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id:root
    property var notes:[]
    property var notebooks:[]
    property string notebook:""
    property string query:""
    property string error:""
    property bool creating:false
    readonly property var tabs:[{id:"",title:"All notebooks"}].concat(notebooks)
    readonly property var filtered:notes.filter(note=>(!notebook || note.notebookId===notebook) && (note.title+" "+note.body+" "+note.notebook).toLowerCase().includes(query.toLowerCase()))
    readonly property var selected:filtered[list.currentIndex]||null
    function loadNote(index, focus=false) {
        const note=filtered[index]
        if(!note)return false
        if(nvim.active && nvim.modified && nvim.noteId!==note.id){error="Unsaved Neovim buffer. Use :w before switching notes, or :q! to discard and close.";return false}
        list.currentIndex=index
        error=""
        nvim.openNote({id:note.id,title:note.title,body:note.body,parent_id:note.notebookId,updatedTime:note.updatedTime})
        if(focus)Qt.callLater(()=>nvim.focusEditor())
        return true
    }
    function move(delta){
        const next=Math.max(0,Math.min(filtered.length-1,list.currentIndex+delta))
        list.currentIndex=next
        if(!nvim.modified)loadNote(next)
    }
    function switchNotebook(delta){
        const index=Math.max(0,tabs.findIndex(tab=>tab.id===notebook))
        const next=(index+delta+tabs.length)%tabs.length
        notebook=tabs[next].id
        notebookTabs.positionViewAtIndex(next,ListView.Contain)
    }
    function newNote(){
        if(nvim.modified){error="Save the current Neovim buffer before creating another note";return}
        if(!(notebook || (selected && selected.notebookId))){error="Select a notebook first";return}
        creating=true;newTitle.clear();newTitle.forceActiveFocus()
    }
    function createNote(){
        const title=newTitle.text.trim(),folder=notebook || (selected ? selected.notebookId : "")
        if(!title || !folder)return
        error="";creating=false
        nvim.openNote({id:"",title:title,body:"",parent_id:folder,updatedTime:null})
        Qt.callLater(()=>nvim.focusEditor())
    }
    function navigationKey(event){
                event.accepted=true
                if((event.modifiers & Qt.ControlModifier) && (event.modifiers & Qt.AltModifier)) {
                    if(event.key===Qt.Key_H){navigationFocus.forceActiveFocus();return}
                    if(event.key===Qt.Key_L){nvim.focusEditor();return}
                    if(event.key===Qt.Key_W){if(nvim.activeFocus)navigationFocus.forceActiveFocus();else nvim.focusEditor();return}
                }
                if(event.key===Qt.Key_J || event.key===Qt.Key_Down)root.move(1)
                else if(event.key===Qt.Key_K || event.key===Qt.Key_Up)root.move(-1)
                else if(event.key===Qt.Key_H || event.key===Qt.Key_Left)root.switchNotebook(-1)
                else if(event.key===Qt.Key_L || event.key===Qt.Key_Right)root.switchNotebook(1)
                else if(event.key===Qt.Key_N)root.newNote()
                else if(event.key===Qt.Key_Return)root.loadNote(list.currentIndex,true)
                else if(event.key===Qt.Key_F6 || event.key===Qt.Key_Tab){if(!nvim.active && root.selected)root.loadNote(list.currentIndex);nvim.focusEditor()}
                else if(event.key===Qt.Key_I){if(root.selected && root.selected.id!==nvim.noteId && !root.loadNote(list.currentIndex))return;nvim.focusInsert()}
                else if(event.text===":"){nvim.focusEditor();nvim.input(":")}
                else if(event.key===Qt.Key_Slash)search.forceActiveFocus()
                else if(event.key===Qt.Key_T)titleField.forceActiveFocus()
                else if(event.key===Qt.Key_R)loader.running=true
                else if(event.key===Qt.Key_G)root.loadNote(event.modifiers & Qt.ShiftModifier ? root.filtered.length-1:0)
                else if(event.key===Qt.Key_Escape)navigationFocus.forceActiveFocus()
                else event.accepted=false

    }
    onFilteredChanged:{
        const current=filtered.findIndex(note=>note.id===nvim.noteId)
        list.currentIndex=current>=0?current:(filtered.length?0:-1)
    }
    Component.onCompleted:if(UiState.joplinOpen)loader.running=true
    IpcHandler {
        target:"joplin"
        function toggle():void{UiState.toggleJoplin()}
        function editorState():string{return JSON.stringify({ready:nvim.ready,active:nvim.active,focused:nvim.activeFocus,modified:nvim.modified})}
    }
    Connections {
        target:UiState
        function onJoplinOpenChanged(){if(UiState.joplinOpen){loader.running=true;Qt.callLater(()=>navigationFocus.forceActiveFocus())}}
    }
    FloatingWindow {
        id:popup
        visible:UiState.joplinOpen
        screen:Hyprland.focusedMonitor?Quickshell.screens.find(s=>s.name===Hyprland.focusedMonitor.name):Quickshell.screens[0]
        title:"Pluto Joplin"
        minimumSize:Qt.size(700,420)
        implicitWidth:Math.min(1000,screen?screen.width-30:1000)
        implicitHeight:Math.min(680,screen?screen.height-70:680)
        color:Theme.face
        onClosed:UiState.joplinOpen=false
        Shortcut {sequence:"Ctrl+Alt+H";context:Qt.WindowShortcut;enabled:UiState.joplinOpen;onActivated:navigationFocus.forceActiveFocus()}
        Shortcut {sequence:"Ctrl+Alt+L";context:Qt.WindowShortcut;enabled:UiState.joplinOpen;onActivated:nvim.focusEditor()}
        Shortcut {sequence:"Ctrl+Alt+W";context:Qt.WindowShortcut;enabled:UiState.joplinOpen;onActivated:{if(nvim.activeFocus)navigationFocus.forceActiveFocus();else nvim.focusEditor()}}
        FocusScope {
            id:keyboard
            anchors.fill:parent;focus:true
            Item{id:navigationFocus;focus:true}
            Keys.onPressed:event=>root.navigationKey(event)
            Rectangle {anchors.fill:parent;color:"transparent";border.width:1;border.color:Theme.teal}
            ColumnLayout {
                anchors{fill:parent;margins:10}
                spacing:8
                RowLayout {
                    Layout.fillWidth:true
                    Text {Layout.fillWidth:true;text:"JOPLIN / NEOVIM";color:Theme.teal;font.family:Theme.font;font.bold:true}
                    PlutoButton {text:"New note";onClicked:root.newNote()}
                    PlutoButton {text:"Refresh";onClicked:loader.running=true}
                    PlutoButton {text:"Save (:w)";enabled:nvim.ready && nvim.managed;onClicked:nvim.writeNote()}
                    PlutoButton {text:"X";onClicked:UiState.joplinOpen=false}
                }
                TextField {
                    id:search
                    Layout.fillWidth:true
                    placeholderText:"Search notes… (/ from navigation)"
                    color:Theme.ink;placeholderTextColor:Theme.light;font.family:Theme.font
                    selectionColor:Theme.selection;selectedTextColor:Theme.selectionText
                    background:Rectangle{color:Theme.inputBackground;border.color:search.activeFocus?Theme.teal:Theme.shadow}
                    onTextChanged:root.query=text
                    onAccepted:{navigationFocus.forceActiveFocus();root.loadNote(list.currentIndex)}
                    Keys.onEscapePressed:navigationFocus.forceActiveFocus()
                }
                ListView {
                    id:notebookTabs
                    Layout.fillWidth:true;Layout.preferredHeight:30
                    orientation:ListView.Horizontal;clip:true;spacing:5;model:root.tabs
                    boundsBehavior:Flickable.StopAtBounds
                    delegate:PlutoButton {
                        required property var modelData
                        required property int index
                        height:28;text:modelData.title
                        buttonColor:root.notebook===modelData.id?Theme.selection:Theme.utility
                        textColor:root.notebook===modelData.id?Theme.selectionText:Theme.ink
                        onClicked:{
                            root.notebook=modelData.id
                            notebookTabs.positionViewAtIndex(index,ListView.Contain)
                            navigationFocus.forceActiveFocus()
                        }
                    }
                }
                RowLayout {
                    visible:root.creating
                    Layout.fillWidth:true
                    Text {text:"New note:";color:Theme.teal;font.family:Theme.font}
                    TextField {
                        id:newTitle
                        Layout.fillWidth:true;placeholderText:"Title (Enter to open in Neovim)"
                        color:Theme.ink;placeholderTextColor:Theme.light;font.family:Theme.font
                        selectionColor:Theme.selection;selectedTextColor:Theme.selectionText
                        background:Rectangle{color:Theme.inputBackground;border.color:Theme.teal}
                        onAccepted:root.createNote()
                        Keys.onEscapePressed:{root.creating=false;navigationFocus.forceActiveFocus()}
                    }
                    PlutoButton{text:"Create";enabled:newTitle.text.trim().length>0;onClicked:root.createNote()}
                }
                Text {visible:root.error.length>0;Layout.fillWidth:true;text:root.error;wrapMode:Text.Wrap;color:Theme.warning;font.family:Theme.font}
                RowLayout {
                    Layout.fillWidth:true;Layout.fillHeight:true;spacing:10
                    ListView {
                        id:list
                        Layout.preferredWidth:240;Layout.fillHeight:true
                        clip:true;spacing:3;model:root.filtered
                        onCurrentIndexChanged:positionViewAtIndex(currentIndex,ListView.Contain)
                        delegate:Rectangle {
                            required property var modelData
                            required property int index
                            width:list.width;height:55
                            color:index===list.currentIndex?Theme.selection:Theme.utility
                            border.color:modelData.id===nvim.noteId?Theme.teal:Theme.shadow
                            Column {
                                anchors{fill:parent;margins:6}
                                spacing:3
                                Text{width:parent.width;text:modelData.title||"Untitled";elide:Text.ElideRight;color:Theme.ink;font.family:Theme.font;font.bold:true}
                                Text{width:parent.width;text:modelData.notebook;elide:Text.ElideRight;color:Theme.light;font.family:Theme.font;font.pixelSize:11}
                            }
                            MouseArea{anchors.fill:parent;onClicked:{root.loadNote(index);navigationFocus.forceActiveFocus()}
                                onDoubleClicked:root.loadNote(index,true)}
                        }
                        Text {visible:!root.filtered.length;anchors.centerIn:parent;text:"No matching notes";color:Theme.light;font.family:Theme.font}
                    }
                    ColumnLayout {
                        Layout.fillWidth:true;Layout.fillHeight:true;spacing:5
                        RowLayout {
                            Layout.fillWidth:true
                            TextField {
                                id:titleField
                                Layout.fillWidth:true
                                enabled:nvim.ready && nvim.managed
                                placeholderText:"Select a note"
                                color:Theme.ink;placeholderTextColor:Theme.light;font.family:Theme.font;font.bold:true
                                selectionColor:Theme.selection;selectedTextColor:Theme.selectionText
                                background:Rectangle{color:Theme.inputBackground;border.color:titleField.activeFocus?Theme.teal:Theme.shadow}
                                onEditingFinished:if(nvim.managed && text!==nvim.noteTitle)nvim.renameNote(text)
                                onAccepted:nvim.focusEditor()
                                Keys.onEscapePressed:{text=nvim.noteTitle;nvim.focusEditor()}
                            }
                            Text {text:nvim.modified?"[+]":"";color:Theme.warning;font.family:Theme.font}
                        }
                        Rectangle {
                            Layout.fillWidth:true;Layout.fillHeight:true
                            color:Theme.inputBackground;border.color:nvim.activeFocus?Theme.teal:Theme.shadow
                            NvimEditor {
                                id:nvim
                                anchors{fill:parent;margins:3}
                                onEditorError:message=>root.error=message
                                onSaved:id=>{root.error="";loader.running=true}
                                onClosed:UiState.joplinOpen=false
                                onNavigationRequested:navigationFocus.forceActiveFocus()
                                onNoteStateChanged:{
                                    if(!titleField.activeFocus)titleField.text=noteTitle
                                    const index=root.filtered.findIndex(note=>note.id===noteId)
                                    if(index>=0)list.currentIndex=index
                                }
                            }
                            Text {
                                visible:!nvim.active
                                anchors.centerIn:parent
                                text:"Select a note to open embedded Neovim"
                                color:Theme.light;font.family:Theme.font
                            }
                        }
                    }
                }
                Text {Layout.fillWidth:true;text:"Ctrl+Alt H/L: notes ↔ Neovim · Ctrl+Alt W: cycle · h/l notebooks · j/k notes · Enter opens · i insert · :w save · :wq close · Alt+P hide · Alt+F fullscreen";wrapMode:Text.Wrap;color:Theme.light;font.family:Theme.font;font.pixelSize:11}
            }
        }
    }
    Process {
        id:loader
        command:["python3",Quickshell.shellDir+"/../hypr/scripts/joplin-notes.py"]
        stdout:StdioCollector{onStreamFinished:{
            try {
                const data=JSON.parse(text)
                root.notebooks=data.notebooks||[];root.notes=data.notes;root.error=data.error
                if(UiState.joplinOpen && !nvim.active && root.filtered.length)root.loadNote(Math.max(0,list.currentIndex))
            } catch(error){root.error="Could not read local Joplin notes"}
        }}
    }
    Timer{interval:30000;running:UiState.joplinOpen;repeat:true;onTriggered:loader.running=true}
}
