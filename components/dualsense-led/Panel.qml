pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.modules.common
import qs.modules.common.widgets
import qs.services

Scope {
    id: root

    property bool open: false
    readonly property string helper: Qt.resolvedUrl("set_led.py").toString().replace(/^file:\/\//, "")

    FileView {
        path: Directories.pluginFile("dualsense-led")
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: options
            property bool enabled: false
            onEnabledChanged: if (options.enabled) root.apply()
        }
    }

    function apply(): void {
        if (!options.enabled) return
        const c = Appearance.colors.colPrimary
        setter.command = ["python3", root.helper,
            String(Math.round(c.r * 255)),
            String(Math.round(c.g * 255)),
            String(Math.round(c.b * 255))]
        setter.running = true
    }

    Connections {
        target: Appearance.colors
        function onColPrimaryChanged(): void { root.apply() }
    }
    Component.onCompleted: if (options.enabled) root.apply()

    Process { id: setter }

    LazyLoader {
        active: root.open
        PanelWindow {
            WlrLayershell.namespace: "quickshell:dualsense-led"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            implicitWidth: card.implicitWidth
            implicitHeight: card.implicitHeight

            Rectangle {
                id: card
                anchors.fill: parent
                implicitWidth: column.implicitWidth + 48
                implicitHeight: column.implicitHeight + 40
                radius: FamilyStyle.radiusPlate
                color: FamilyStyle.fill
                focus: true
                Keys.onEscapePressed: root.open = false

                ColumnLayout {
                    id: column
                    anchors.centerIn: parent
                    spacing: 12

                    StyledText {
                        text: Translation.tr("DualSense lightbar")
                        color: FamilyStyle.text
                        font.pixelSize: FamilyStyle.typeTitle
                    }
                    StyledText {
                        Layout.maximumWidth: 320
                        wrapMode: Text.Wrap
                        text: Translation.tr("Matches the lightbar to your accent color while enabled. Needs a connected DualSense (local session).")
                        color: FamilyStyle.subtext
                        font.pixelSize: FamilyStyle.typeMeta
                    }
                    RowLayout {
                        spacing: 10
                        Rectangle { implicitWidth: 22; implicitHeight: 22; radius: 11; color: Appearance.colors.colPrimary }
                        StyledText {
                            text: options.enabled ? Translation.tr("Sync on") : Translation.tr("Sync off")
                            color: FamilyStyle.text
                            font.pixelSize: FamilyStyle.typeLabel
                        }
                    }
                    Rectangle {
                        implicitWidth: btnLabel.implicitWidth + 32
                        implicitHeight: 40
                        radius: FamilyStyle.radiusTile
                        color: options.enabled ? FamilyStyle.tintFill(FamilyStyle.accent) : FamilyStyle.fillQuiet
                        StyledText {
                            id: btnLabel
                            anchors.centerIn: parent
                            text: options.enabled ? Translation.tr("Turn off") : Translation.tr("Turn on")
                            color: options.enabled ? FamilyStyle.accent : FamilyStyle.text
                            font.pixelSize: FamilyStyle.typeLabel
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: options.enabled = !options.enabled
                        }
                    }
                }
            }
        }
    }

    /// DualSense LED: sync the controller lightbar with the system accent.
    IpcHandler {
        target: "dualsense-led"
        /// Open or close it
        function toggle(): void { root.open = !root.open }
        /// Close it
        function close(): void { root.open = false }
        /// Turn sync on
        function enable(): void { options.enabled = true }
        /// Turn sync off
        function disable(): void { options.enabled = false }
    }
}
