import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import SkinLab

Item {
    signal backRequested()
    signal saveRequested()
    signal exportRequested()
    signal importRequested()

    Rectangle { anchors.fill: parent; color: "#2E2E2E" }

    property color primaryColor: "#F5D7B2"
    property color secondaryColor: "#2A2A2A"
    property bool primaryIsActive: true
    property bool skipNextRecentColorUpdate: true
    property int statusTabIndex: 0
    property int selectedLayerIndex: 0
    property int layerOpacity: 100
    property int editingLayerIndex: -1
    property bool editingOpacityValue: false
    property string opacityInputText: "100"
    property int customLayerCounter: 1
    property bool applyingLayerStateModel: false
    property bool skipNextLayerStateJsonRefresh: false
    property bool pendingLayerPresentationUpdate: false
    property var recentColors: [
        "#0F0F0F", "#F6F6F6",
        "#7A4A2C", "#B77B4B",
        "#D6A77A", "#F3C89A",
        "#FF5D73", "#FF9F1C",
        "#2EC4B6", "#3A86FF",
        "#7B61FF", "#C44984"
    ]

    function toHex2(v) {
        var n = Math.max(0, Math.min(255, v))
        var h = n.toString(16).toUpperCase()
        return h.length < 2 ? "0" + h : h
    }

    function colorToKey(colorValue) {
        var r = Math.round(colorValue.r * 255)
        var g = Math.round(colorValue.g * 255)
        var b = Math.round(colorValue.b * 255)
        return "#" + toHex2(r) + toHex2(g) + toHex2(b)
    }

    function pushRecentColor(colorValue) {
        var key = colorToKey(colorValue)
        var updated = [key]
        for (var i = 0; i < recentColors.length; ++i) {
            var item = String(recentColors[i]).toUpperCase()
            if (item !== key) {
                updated.push(recentColors[i])
            }
            if (updated.length >= 12) {
                break
            }
        }
        recentColors = updated
    }

    function setActiveColor(colorValue) {
        if (primaryIsActive) {
            primaryColor = colorValue
            appController.editorPresenter.setColor(
                        Math.round(primaryColor.r * 255),
                        Math.round(primaryColor.g * 255),
                        Math.round(primaryColor.b * 255),
                        Math.round(primaryColor.a * 255))
        } else {
            secondaryColor = colorValue
            appController.editorPresenter.setColor(
                        Math.round(secondaryColor.r * 255),
                        Math.round(secondaryColor.g * 255),
                        Math.round(secondaryColor.b * 255),
                        Math.round(secondaryColor.a * 255))
        }
    }

    function applyActiveColorToPresenter() {
        var colorValue = primaryIsActive ? primaryColor : secondaryColor
        appController.editorPresenter.setColor(
                    Math.round(colorValue.r * 255),
                    Math.round(colorValue.g * 255),
                    Math.round(colorValue.b * 255),
                    Math.round(colorValue.a * 255))
    }

    function swapPaletteColors() {
        var tmp = primaryColor
        primaryColor = secondaryColor
        secondaryColor = tmp
        applyActiveColorToPresenter()
    }

    function selectLayer(index) {
        if (index < 0 || index >= layersModel.count) {
            return
        }
        selectedLayerIndex = index
        var selected = layersModel.get(index)
        var layerKind = selected.layerKind
        if (layerKind === "Base" || layerKind === "Overlay") {
            appController.editorPresenter.setActiveLayer(layerKind)
        }
        layerOpacity = layersModel.get(index).opacityPercent
        opacityInputText = String(layerOpacity)
        editingOpacityValue = false
    }

    function toggleLayerVisibility(index) {
        if (index < 0 || index >= layersModel.count) {
            return
        }
        var nextVisible = !layersModel.get(index).isVisible
        layersModel.setProperty(index, "isVisible", nextVisible)
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
    }

    function duplicateLayer(index) {
        if (index < 0 || index >= layersModel.count) {
            return
        }
        var source = layersModel.get(index)
        var duplicatedKind = source.layerKind
        if (source.locked) {
            duplicatedKind = "Both"
        }
        layersModel.insert(index + 1, {
            label: source.label + " Copy",
            isVisible: source.isVisible,
            opacityPercent: source.opacityPercent,
            layerKind: duplicatedKind,
            locked: false
        })
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
        selectLayer(index + 1)
    }

    function duplicateSelectedLayer() {
        duplicateLayer(selectedLayerIndex)
    }

    function deleteSelectedLayer() {
        if (selectedLayerIndex < 0 || selectedLayerIndex >= layersModel.count) {
            return
        }
        if (layersModel.get(selectedLayerIndex).locked) {
            return
        }
        layersModel.remove(selectedLayerIndex)
        if (layersModel.count <= 0) {
            updatePresenterLayerParamsFromModel()
            persistLayerModel()
            return
        }
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
        selectLayer(Math.min(selectedLayerIndex, layersModel.count - 1))
    }

    function addLayer() {
        var label = "Layer " + customLayerCounter
        customLayerCounter += 1
        layersModel.append({
            label: label,
            isVisible: true,
            opacityPercent: 100,
            layerKind: "Both",
            locked: false
        })
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
        selectLayer(layersModel.count - 1)
    }

    function moveLayer(fromIndex, toIndex) {
        if (fromIndex < 0 || fromIndex >= layersModel.count) {
            return
        }
        if (toIndex < 0 || toIndex >= layersModel.count || fromIndex === toIndex) {
            return
        }
        var moved = layersModel.get(fromIndex)
        var movedLayer = {
            label: moved.label,
            isVisible: moved.isVisible,
            opacityPercent: moved.opacityPercent,
            layerKind: moved.layerKind,
            locked: moved.locked
        }

        var targetIndex = toIndex
        layersModel.remove(fromIndex)
        layersModel.insert(targetIndex, movedLayer)

        var updateTrackedIndex = function(currentIndex) {
            if (currentIndex < 0) {
                return currentIndex
            }
            if (currentIndex === fromIndex) {
                return targetIndex
            }
            if (fromIndex < currentIndex && targetIndex >= currentIndex) {
                return currentIndex - 1
            }
            if (fromIndex > currentIndex && targetIndex <= currentIndex) {
                return currentIndex + 1
            }
            return currentIndex
        }

        selectedLayerIndex = updateTrackedIndex(selectedLayerIndex)
        editingLayerIndex = updateTrackedIndex(editingLayerIndex)
        persistLayerModel()
    }

    function beginRenameLayer(index) {
        if (index < 0 || index >= layersModel.count) {
            return
        }
        editingLayerIndex = index
    }

    function commitLayerRename(index, newName) {
        if (index < 0 || index >= layersModel.count) {
            editingLayerIndex = -1
            return
        }
        var trimmed = String(newName).trim()
        if (trimmed.length > 0) {
            layersModel.setProperty(index, "label", trimmed)
            persistLayerModel()
        }
        editingLayerIndex = -1
    }

    function beginOpacityEdit() {
        opacityInputText = String(layerOpacity)
        editingOpacityValue = true
    }

    function commitOpacityEdit(inputText) {
        var parsed = parseInt(String(inputText).trim())
        if (isNaN(parsed)) {
            parsed = layerOpacity
        }
        parsed = Math.max(0, Math.min(100, parsed))
        layerOpacity = parsed
        opacityInputText = String(parsed)
        editingOpacityValue = false
        if (selectedLayerIndex >= 0 && selectedLayerIndex < layersModel.count) {
            layersModel.setProperty(selectedLayerIndex, "opacityPercent", parsed)
            updatePresenterLayerParamsFromModel()
            persistLayerModel()
        }
    }

    function syncLayerModel() {
        var activeKind = appController.editorPresenter.activeLayer === "Overlay" ? "Overlay" : "Base"
        var selectedIsValid = selectedLayerIndex >= 0 && selectedLayerIndex < layersModel.count

        if (!selectedIsValid) {
            for (var j = 0; j < layersModel.count; ++j) {
                if (layersModel.get(j).layerKind === activeKind) {
                    selectedLayerIndex = j
                    break
                }
            }
        } else {
            var selectedKind = layersModel.get(selectedLayerIndex).layerKind
            if (selectedKind !== "Both" && selectedKind !== activeKind) {
                for (var k = 0; k < layersModel.count; ++k) {
                    if (layersModel.get(k).layerKind === activeKind) {
                        selectedLayerIndex = k
                        break
                    }
                }
            }
        }

        if (selectedLayerIndex >= 0 && selectedLayerIndex < layersModel.count) {
            layerOpacity = layersModel.get(selectedLayerIndex).opacityPercent
            opacityInputText = String(layerOpacity)
        }
    }

    function updatePresenterLayerParamsFromModel() {
        if (applyingLayerStateModel) {
            return
        }
        var baseVisible = false
        var overlayVisible = false
        var baseOpacity = 100
        var overlayOpacity = 100
        var baseOpacityLocked = false
        var overlayOpacityLocked = false
        for (var i = 0; i < layersModel.count; ++i) {
            if (!layersModel.get(i).isVisible) {
                continue
            }
            var kind = layersModel.get(i).layerKind
            if (kind === "Base" || kind === "Both") {
                baseVisible = true
                if (!baseOpacityLocked) {
                    baseOpacity = layersModel.get(i).opacityPercent
                    baseOpacityLocked = true
                }
            }
            if (kind === "Overlay" || kind === "Both") {
                overlayVisible = true
                if (!overlayOpacityLocked) {
                    overlayOpacity = layersModel.get(i).opacityPercent
                    overlayOpacityLocked = true
                }
            }
        }
        appController.editorPresenter.setLayerPresentation(baseVisible,
                                                           overlayVisible,
                                                           baseOpacity,
                                                           overlayOpacity)
    }

    function requestPresenterLayerParamsUpdate() {
        pendingLayerPresentationUpdate = true
        if (!layerPresentationUpdateTimer.running) {
            layerPresentationUpdateTimer.start()
        }
    }

    function persistLayerModel() {
        if (applyingLayerStateModel) {
            return
        }
        var items = []
        var maxLayerNumber = 0
        for (var i = 0; i < layersModel.count; ++i) {
            var layer = layersModel.get(i)
            items.push({
                           label: layer.label,
                           isVisible: layer.isVisible,
                           opacityPercent: layer.opacityPercent,
                           layerKind: layer.layerKind,
                           locked: layer.locked
                       })
            var match = /^Layer\s+(\d+)$/.exec(String(layer.label))
            if (match) {
                var parsed = parseInt(match[1])
                if (!isNaN(parsed)) {
                    maxLayerNumber = Math.max(maxLayerNumber, parsed)
                }
            }
        }
        customLayerCounter = Math.max(customLayerCounter, maxLayerNumber + 1)
        skipNextLayerStateJsonRefresh = true
        appController.editorPresenter.setLayerStateJson(JSON.stringify(items))
    }

    function loadLayerModelFromPresenter() {
        var raw = appController.editorPresenter.layerStateJson
        if (String(raw).trim().length === 0) {
            return
        }
        var parsed
        try {
            parsed = JSON.parse(raw)
        } catch (e) {
            return
        }
        if (!Array.isArray(parsed) || parsed.length === 0) {
            return
        }

        applyingLayerStateModel = true
        layersModel.clear()
        customLayerCounter = 1
        var maxLayerNumber = 0
        for (var i = 0; i < parsed.length; ++i) {
            var layer = parsed[i]
            var kind = (layer.layerKind === "Base" || layer.layerKind === "Overlay" || layer.layerKind === "Both")
                    ? layer.layerKind : "Both"
            var locked = Boolean(layer.locked)
            var label = String(layer.label || (kind === "Base" ? "Base" : (kind === "Overlay" ? "Overlay" : "Layer")))
            var opacity = parseInt(layer.opacityPercent)
            if (isNaN(opacity)) {
                opacity = 100
            }
            opacity = Math.max(0, Math.min(100, opacity))
            layersModel.append({
                                 label: label,
                                 isVisible: layer.isVisible !== false,
                                 opacityPercent: opacity,
                                 layerKind: kind,
                                 locked: locked
                             })
            var match = /^Layer\s+(\d+)$/.exec(label)
            if (match) {
                var parsedNumber = parseInt(match[1])
                if (!isNaN(parsedNumber)) {
                    maxLayerNumber = Math.max(maxLayerNumber, parsedNumber)
                }
            }
        }
        customLayerCounter = Math.max(1, maxLayerNumber + 1)
        applyingLayerStateModel = false
        updatePresenterLayerParamsFromModel()
    }

    function selectedLayerKind() {
        if (selectedLayerIndex < 0 || selectedLayerIndex >= layersModel.count) {
            return "Overlay"
        }
        return layersModel.get(selectedLayerIndex).layerKind
    }

    function selectedLayerIsVisible() {
        if (selectedLayerIndex < 0 || selectedLayerIndex >= layersModel.count) {
            return true
        }
        return layersModel.get(selectedLayerIndex).isVisible
    }

    function dualLayerToolActive() {
        var tool = appController.editorPresenter.activeTool
        return tool === "Brush" || tool === "Eraser" || tool === "Fill" || tool === "Replace Color"
    }

    function applyStrokeAt(kind, phase, x, y) {
        appController.editorPresenter.setActiveLayer(kind)
        if (phase === "begin") {
            appController.editorPresenter.beginStroke(x, y)
        } else if (phase === "continue") {
            appController.editorPresenter.continueStroke(x, y)
        } else if (phase === "end") {
            appController.editorPresenter.endStroke(x, y)
        }
    }

    function applyStrokeForSelectedLayer(phase, x, y) {
        if (!selectedLayerIsVisible()) {
            return
        }
        var kind = selectedLayerKind()
        if (kind === "Both" && dualLayerToolActive()) {
            applyStrokeAt("Base", phase, x, y)
            applyStrokeAt("Overlay", phase, x, y)
            return
        }

        if (kind === "Base" || kind === "Overlay") {
            appController.editorPresenter.setActiveLayer(kind)
        }
        if (phase === "begin") {
            appController.editorPresenter.beginStroke(x, y)
        } else if (phase === "continue") {
            appController.editorPresenter.continueStroke(x, y)
        } else if (phase === "end") {
            appController.editorPresenter.endStroke(x, y)
        }
    }

    Component.onCompleted: {
        applyActiveColorToPresenter()
        loadLayerModelFromPresenter()
        syncLayerModel()
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
    }

    Connections {
        target: appController.editorPresenter
        function onSelectedColorChanged(r, g, b, a) {
            var picked = Qt.rgba(r / 255, g / 255, b / 255, a / 255)
            if (skipNextRecentColorUpdate) {
                skipNextRecentColorUpdate = false
            } else {
                pushRecentColor(picked)
            }
            if (primaryIsActive) {
                primaryColor = picked
            } else {
                secondaryColor = picked
            }
        }
        function onLayerStateChanged() {
            syncLayerModel()
        }
        function onLayerStateJsonChanged() {
            if (skipNextLayerStateJsonRefresh) {
                skipNextLayerStateJsonRefresh = false
                return
            }
            loadLayerModelFromPresenter()
            syncLayerModel()
        }
    }

    Timer {
        id: layerPresentationUpdateTimer
        interval: 16
        repeat: false
        onTriggered: {
            if (!pendingLayerPresentationUpdate) {
                return
            }
            pendingLayerPresentationUpdate = false
            updatePresenterLayerParamsFromModel()
        }
    }

    component ToolButton: Button {
        property string iconSource: ""
        property bool selected: false

        Layout.preferredWidth: 24
        Layout.preferredHeight: 24
        padding: 0
        icon.width: 16
        icon.height: 16
        icon.source: iconSource
        icon.color: selected ? "#f8fafc" : "#999999"
        display: AbstractButton.IconOnly

        background: Rectangle {
            radius: 6
            color: parent.selected ? "#128947" : "transparent"
        }
    }

    ColorDialog {
        id: mainColorPicker
        title: "Select Main Color"
        selectedColor: primaryColor
        onAccepted: {
            primaryColor = selectedColor
            primaryIsActive = true
            appController.editorPresenter.setColor(
                        Math.round(primaryColor.r * 255),
                        Math.round(primaryColor.g * 255),
                        Math.round(primaryColor.b * 255),
                        Math.round(primaryColor.a * 255))
        }
    }

    ColorDialog {
        id: secondaryColorPicker
        title: "Select Secondary Color"
        selectedColor: secondaryColor
        onAccepted: {
            secondaryColor = selectedColor
            primaryIsActive = false
            appController.editorPresenter.setColor(
                        Math.round(secondaryColor.r * 255),
                        Math.round(secondaryColor.g * 255),
                        Math.round(secondaryColor.b * 255),
                        Math.round(secondaryColor.a * 255))
        }
    }

    component PaletteSwatch: Item {
        property color swatchColor: "#ffffff"
        signal clicked()

        Rectangle {
            anchors.fill: parent
            color: swatchColor
            border.color: "#000000"
            border.width: 2
            antialiasing: false

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 2
                anchors.rightMargin: 2
                anchors.top: parent.top
                anchors.topMargin: 2
                height: 2
                color: "#FFFFFF"
                opacity: 0.25
                antialiasing: false
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 2
                anchors.rightMargin: 2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                height: 2
                color: "#000000"
                opacity: 0.25
                antialiasing: false
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: parent.clicked()
        }
    }

    component TabButton: Item {
        id: tabButtonRoot
        property string text: ""
        property bool active: false
        signal clicked()
        implicitHeight: 28

        Rectangle {
            anchors.fill: parent
            color: tabButtonRoot.active ? "#128947" : "#2A2A2A"
            border.color: "#000000"
            border.width: 2
            antialiasing: false
        }

        Text {
            anchors.centerIn: parent
            text: tabButtonRoot.text
            color: "#EDEDED"
            font.pixelSize: 12
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: tabButtonRoot.clicked()
        }
    }

    component SolidActionButton: Item {
        id: actionButtonRoot
        property string text: ""
        property color fillColor: "#128947"
        signal clicked()
        implicitHeight: 40
        implicitWidth: 150

        Rectangle {
            anchors.fill: parent
            color: actionButtonRoot.fillColor
            border.color: "#000000"
            border.width: 2
            antialiasing: false

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 2
                anchors.rightMargin: 2
                anchors.top: parent.top
                anchors.topMargin: 2
                height: 2
                color: "#FFFFFF"
                opacity: 0.25
                antialiasing: false
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 2
                anchors.rightMargin: 2
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                height: 2
                color: "#000000"
                opacity: 0.25
                antialiasing: false
            }
        }

        Text {
            anchors.centerIn: parent
            text: actionButtonRoot.text
            color: "#E8F5EC"
            font.pixelSize: 14
            font.bold: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: actionButtonRoot.clicked()
        }
    }

    ListModel {
        id: layersModel
        ListElement { label: "Base"; isVisible: true; opacityPercent: 100; layerKind: "Base"; locked: true }
        ListElement { label: "Overlay"; isVisible: true; opacityPercent: 100; layerKind: "Overlay"; locked: true }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            anchors.margins: 0

            Rectangle {
                Layout.preferredWidth: 96
                Layout.fillHeight: true
                color: "#1E1E1E"
                antialiasing: false

                Shortcut {
                    sequence: "X"
                    onActivated: swapPaletteColors()
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    GridLayout {
                        Layout.alignment: Qt.AlignHCenter
                        columns: 2
                        rowSpacing: 4
                        columnSpacing: 4

                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/fi-sr-pencil.svg"
                            selected: appController.editorPresenter.activeTool === "Brush"
                            onClicked: appController.editorPresenter.setTool("Brush")
                        }
                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/eraser-fill.svg"
                            selected: appController.editorPresenter.activeTool === "Eraser"
                            onClicked: appController.editorPresenter.setTool("Eraser")
                        }
                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/fi-rr-fill.svg"
                            selected: appController.editorPresenter.activeTool === "Fill"
                                      && appController.editorPresenter.fillContiguous
                            onClicked: {
                                appController.editorPresenter.setFillContiguous(true)
                                appController.editorPresenter.setTool("Fill")
                            }
                        }
                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/fi-sr-fill.svg"
                            selected: appController.editorPresenter.activeTool === "Fill"
                                      && !appController.editorPresenter.fillContiguous
                            onClicked: {
                                appController.editorPresenter.setFillContiguous(false)
                                appController.editorPresenter.setTool("Fill")
                            }
                        }
                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/fi-rr-eye-dropper.svg"
                            selected: appController.editorPresenter.activeTool === "Eyedropper"
                            onClicked: appController.editorPresenter.setTool("Eyedropper")
                        }
                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/symmetry-vertical.svg"
                            selected: appController.editorPresenter.mirrorEnabled
                                      && appController.editorPresenter.mirrorMode === "LimbPairs"
                            onClicked: {
                                if (appController.editorPresenter.mirrorEnabled
                                        && appController.editorPresenter.mirrorMode === "LimbPairs") {
                                    appController.editorPresenter.setMirrorEnabled(false)
                                } else {
                                    appController.editorPresenter.setMirrorMode("LimbPairs")
                                    appController.editorPresenter.setMirrorEnabled(true)
                                }
                            }
                        }
                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/bounding-box.svg"
                            selected: appController.editorPresenter.activeTool === "Selection"
                            onClicked: appController.editorPresenter.setTool("Selection")
                        }
                        ToolButton {
                            iconSource: "qrc:/qt/qml/SkinLab/assets/icons/tools/arrows-move.svg"
                            selected: appController.editorPresenter.activeTool === "Move"
                            onClicked: appController.editorPresenter.setTool("Move")
                        }
                    }

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        width: 48
                        height: 48

                        PaletteSwatch {
                            width: 32
                            height: 32
                            swatchColor: secondaryColor
                            anchors.left: parent.left
                            anchors.top: parent.top
                            z: primaryIsActive ? 0 : 2

                            onClicked: {
                                primaryIsActive = false
                                secondaryColorPicker.selectedColor = secondaryColor
                                secondaryColorPicker.open()
                            }
                        }

                        PaletteSwatch {
                            width: 32
                            height: 32
                            swatchColor: primaryColor
                            anchors.left: parent.left
                            anchors.leftMargin: 16
                            anchors.top: parent.top
                            anchors.topMargin: 16
                            z: primaryIsActive ? 2 : 0

                            onClicked: {
                                primaryIsActive = true
                                mainColorPicker.selectedColor = primaryColor
                                mainColorPicker.open()
                            }
                        }
                    }

                    GridLayout {
                        Layout.alignment: Qt.AlignHCenter
                        columns: 2
                        rowSpacing: 4
                        columnSpacing: 4

                        Repeater {
                            model: recentColors
                            delegate: PaletteSwatch {
                                Layout.preferredWidth: 24
                                Layout.preferredHeight: 24
                                swatchColor: modelData
                                onClicked: setActiveColor(swatchColor)
                            }
                        }
                    }

                    Item { Layout.fillHeight: true }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Rectangle {
                    anchors.fill: parent
                    color: "#2E2E2E"
                }

                Item {
                    id: canvasFrame
                    anchors.centerIn: parent
                    readonly property int textureWidth: 64
                    readonly property int textureHeight: appController.editorPresenter.projectFormat === "64x32" ? 32 : 64
                    readonly property real zoom: Math.max(1,
                                                          Math.floor(Math.min((parent.width - 56) / textureWidth,
                                                                              (parent.height - 56) / textureHeight)))
                    width: textureWidth * zoom
                    height: textureHeight * zoom

                    Rectangle {
                        anchors.fill: parent
                        color: "#242424"
                        border.color: "#000000"
                        border.width: 2
                        antialiasing: false
                    }

                    Canvas {
                        id: checkerboard
                        anchors.fill: parent
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            var ctx = getContext("2d")
                            ctx.reset()
                            var tile = 16
                            for (var y = 0; y < height; y += tile) {
                                for (var x = 0; x < width; x += tile) {
                                    var isLight = ((Math.floor(x / tile) + Math.floor(y / tile)) % 2) === 0
                                    ctx.fillStyle = isLight ? "#A8A8A8" : "#8D8D8D"
                                    ctx.fillRect(x, y, tile, tile)
                                }
                            }
                        }
                    }

                    Image {
                        id: textureImage
                        anchors.fill: parent
                        source: appController.editorPresenter.textureDataUrl
                        fillMode: Image.Stretch
                        asynchronous: true
                        retainWhileLoading: true
                        smooth: false
                        mipmap: false
                    }

                    UVGuideOverlay {
                        anchors.fill: parent
                        visible: appController.editorPresenter.showUvGuide
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        onPressed: handlePress(mouse)
                        onPositionChanged: if (pressed) handleMove(mouse)
                        onReleased: handleRelease(mouse)

                        function handlePress(mouseEvent) {
                            var px = Math.floor(mouseEvent.x / canvasFrame.zoom)
                            var py = Math.floor(mouseEvent.y / canvasFrame.zoom)
                            applyStrokeForSelectedLayer("begin", px, py)
                        }

                        function handleMove(mouseEvent) {
                            var px = Math.floor(mouseEvent.x / canvasFrame.zoom)
                            var py = Math.floor(mouseEvent.y / canvasFrame.zoom)
                            applyStrokeForSelectedLayer("continue", px, py)
                        }

                        function handleRelease(mouseEvent) {
                            var px = Math.floor(mouseEvent.x / canvasFrame.zoom)
                            var py = Math.floor(mouseEvent.y / canvasFrame.zoom)
                            applyStrokeForSelectedLayer("end", px, py)
                        }
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 256
                Layout.fillHeight: true
                color: "#1E1E1E"
                antialiasing: false

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 8

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 236
                        color: "#2A2A2A"
                        antialiasing: false

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6

                            Text {
                                text: "3D Preview"
                                color: "#EDEDED"
                                font.pixelSize: 12
                                font.bold: true
                            }

                            Image {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                source: appController.editorPresenter.textureDataUrl
                                asynchronous: true
                                retainWhileLoading: true
                                smooth: false
                                fillMode: Image.PreserveAspectFit
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                CheckBox {
                                    text: "Head"
                                    checked: appController.editorPresenter.headVisible
                                    onToggled: appController.editorPresenter.setPartVisible("Head", checked)
                                }
                                CheckBox {
                                    text: "Torso"
                                    checked: appController.editorPresenter.torsoVisible
                                    onToggled: appController.editorPresenter.setPartVisible("Torso", checked)
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        TabButton {
                            Layout.fillWidth: true
                            text: "Layers"
                            active: statusTabIndex === 0
                            onClicked: statusTabIndex = 0
                        }
                        TabButton {
                            Layout.fillWidth: true
                            text: "Settings"
                            active: statusTabIndex === 1
                            onClicked: statusTabIndex = 1
                        }
                        TabButton {
                            Layout.fillWidth: true
                            text: "History"
                            active: statusTabIndex === 2
                            onClicked: statusTabIndex = 2
                        }
                    }

                    StackLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        currentIndex: statusTabIndex

                        Item {
                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 8

                                ListView {
                                    id: layersList
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    model: layersModel
                                    spacing: 6
                                    clip: true

                                    delegate: Item {
                                        id: layerRow
                                        required property int index
                                        required property string label
                                        required property bool isVisible
                                        required property int opacityPercent
                                        required property bool locked
                                        property real dragVisualOffset: 0
                                        property bool dragActive: false

                                        width: layersList.width
                                        height: 38
                                        z: dragActive ? 2 : 0

                                        Behavior on dragVisualOffset {
                                            NumberAnimation {
                                                duration: 120
                                                easing.type: Easing.OutQuad
                                            }
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            spacing: 4
                                            transform: Translate {
                                                y: layerRow.dragVisualOffset
                                            }

                                            Rectangle {
                                                Layout.preferredWidth: 12
                                                Layout.fillHeight: true
                                                color: "#333333"
                                                antialiasing: false

                                                Column {
                                                    anchors.centerIn: parent
                                                    spacing: 2
                                                    Repeater {
                                                        model: 3
                                                        delegate: Rectangle {
                                                            width: 6
                                                            height: 2
                                                            color: "#8D8D8D"
                                                            antialiasing: false
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.SizeVerCursor
                                                    preventStealing: true
                                                    property real pressYInList: 0
                                                    property real releaseYInList: 0
                                                    onPressed: function(mouse) {
                                                        layersList.interactive = false
                                                        var p = mapToItem(layersList.contentItem, mouse.x, mouse.y)
                                                        pressYInList = p.y
                                                        layerRow.dragActive = true
                                                        layerRow.dragVisualOffset = 0
                                                    }

                                                    onPositionChanged: function(mouse) {
                                                        var p = mapToItem(layersList.contentItem, mouse.x, mouse.y)
                                                        layerRow.dragVisualOffset = p.y - pressYInList
                                                    }

                                                    onReleased: function(mouse) {
                                                        layersList.interactive = true
                                                        var p = mapToItem(layersList.contentItem, mouse.x, mouse.y)
                                                        releaseYInList = p.y
                                                        var step = layerRow.height + layersList.spacing
                                                        var target = Math.floor((releaseYInList + (step * 0.5)) / step)
                                                        target = Math.max(0, Math.min(layersModel.count - 1, target))
                                                        layerRow.dragVisualOffset = 0
                                                        layerRow.dragActive = false
                                                        moveLayer(index, target)
                                                    }

                                                    onCanceled: {
                                                        layersList.interactive = true
                                                        layerRow.dragVisualOffset = 0
                                                        layerRow.dragActive = false
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.fillHeight: true
                                                color: selectedLayerIndex === index ? "#5A5A5A" : "#2A2A2A"
                                                antialiasing: false

                                                TextField {
                                                    visible: editingLayerIndex === index
                                                    anchors.fill: parent
                                                    anchors.margins: 4
                                                    text: label
                                                    selectByMouse: true
                                                    clip: true
                                                    color: "#EDEDED"
                                                    background: Rectangle {
                                                        color: "#3B3B3B"
                                                        border.color: "#000000"
                                                        border.width: 1
                                                        antialiasing: false
                                                    }
                                                    onVisibleChanged: if (visible) forceActiveFocus()
                                                    onAccepted: commitLayerRename(index, text)
                                                    onEditingFinished: if (visible) commitLayerRename(index, text)
                                                }

                                                RowLayout {
                                                    visible: editingLayerIndex !== index
                                                    anchors.fill: parent
                                                    anchors.margins: 6
                                                    spacing: 6

                                                    Rectangle {
                                                        Layout.preferredWidth: 16
                                                        Layout.preferredHeight: 16
                                                        color: "#3A3A3A"
                                                        antialiasing: false
                                                    }

                                                    Text {
                                                        text: label
                                                        color: "#EDEDED"
                                                        font.pixelSize: 12
                                                        Layout.fillWidth: true
                                                        Layout.alignment: Qt.AlignVCenter
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        text: opacityPercent + "%"
                                                        color: "#D6D6D6"
                                                        font.pixelSize: 10
                                                        Layout.alignment: Qt.AlignVCenter
                                                    }

                                                    Button {
                                                        Layout.preferredWidth: 20
                                                        Layout.preferredHeight: 20
                                                        padding: 0
                                                        text: isVisible ? "V" : "-"
                                                        onClicked: toggleLayerVisibility(index)
                                                        background: Rectangle {
                                                            color: "#3B3B3B"
                                                            border.color: "#000000"
                                                            border.width: 1
                                                            antialiasing: false
                                                        }
                                                        contentItem: Text {
                                                            text: parent.text
                                                            color: "#EDEDED"
                                                            horizontalAlignment: Text.AlignHCenter
                                                            verticalAlignment: Text.AlignVCenter
                                                            font.pixelSize: 10
                                                            font.bold: true
                                                        }
                                                    }

                                                }

                                                TapHandler {
                                                    onTapped: {
                                                        selectLayer(index)
                                                        editingLayerIndex = -1
                                                    }
                                                    onDoubleTapped: {
                                                        selectLayer(index)
                                                        beginRenameLayer(index)
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                visible: selectedLayerIndex === index && !locked
                                                Layout.preferredWidth: 28
                                                Layout.fillHeight: true
                                                color: "#B4232C"
                                                border.color: "#000000"
                                                border.width: 2
                                                antialiasing: false

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "X"
                                                    color: "#F8F8F8"
                                                    font.bold: true
                                                    font.pixelSize: 11
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    onClicked: deleteSelectedLayer()
                                                }
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Text {
                                        visible: !editingOpacityValue
                                        text: layerOpacity + "%"
                                        color: "#EDEDED"
                                        font.pixelSize: 12

                                        TapHandler {
                                            onTapped: beginOpacityEdit()
                                        }
                                    }

                                    TextField {
                                        visible: editingOpacityValue
                                        text: opacityInputText
                                        selectByMouse: true
                                        Layout.preferredWidth: 56
                                        color: "#EDEDED"
                                        validator: IntValidator { bottom: 0; top: 100 }
                                        background: Rectangle {
                                            color: "#3B3B3B"
                                            border.color: "#000000"
                                            border.width: 1
                                            antialiasing: false
                                        }
                                        onVisibleChanged: if (visible) forceActiveFocus()
                                        onAccepted: commitOpacityEdit(text)
                                        onEditingFinished: if (visible) commitOpacityEdit(text)
                                    }
                                    Slider {
                                        Layout.fillWidth: true
                                        from: 0
                                        to: 100
                                        value: layerOpacity
                                        onValueChanged: {
                                            if (!pressed) {
                                                return
                                            }
                                            layerOpacity = Math.round(value)
                                            if (selectedLayerIndex >= 0 && selectedLayerIndex < layersModel.count) {
                                                layersModel.setProperty(selectedLayerIndex, "opacityPercent", layerOpacity)
                                                requestPresenterLayerParamsUpdate()
                                            }
                                            opacityInputText = String(layerOpacity)
                                            editingOpacityValue = false
                                        }
                                        onPressedChanged: {
                                            if (!pressed) {
                                                pendingLayerPresentationUpdate = false
                                                layerPresentationUpdateTimer.stop()
                                                updatePresenterLayerParamsFromModel()
                                                commitOpacityEdit(String(Math.round(value)))
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    SolidActionButton {
                                        Layout.fillWidth: true
                                        text: "Add Layer"
                                        fillColor: "#3B3B3B"
                                        onClicked: addLayer()
                                    }

                                    SolidActionButton {
                                        Layout.fillWidth: true
                                        text: "Duplicate Selected"
                                        fillColor: "#3B3B3B"
                                        onClicked: duplicateSelectedLayer()
                                    }
                                }
                            }
                        }

                        Rectangle {
                            color: "#2A2A2A"
                            antialiasing: false

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6

                                CheckBox {
                                    text: "Show UV Guide"
                                    checked: appController.editorPresenter.showUvGuide
                                    onToggled: appController.editorPresenter.setShowUvGuide(checked)
                                }
                                CheckBox {
                                    text: "Isolation Mode"
                                    checked: appController.editorPresenter.isolateMode
                                    onToggled: appController.editorPresenter.setIsolateMode(checked)
                                }
                                ComboBox {
                                    Layout.fillWidth: true
                                    model: ["Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]
                                    onActivated: appController.editorPresenter.setIsolatedPart(currentText)
                                }
                                CheckBox {
                                    text: "Head"
                                    checked: appController.editorPresenter.headVisible
                                    onToggled: appController.editorPresenter.setPartVisible("Head", checked)
                                }
                                CheckBox {
                                    text: "Torso"
                                    checked: appController.editorPresenter.torsoVisible
                                    onToggled: appController.editorPresenter.setPartVisible("Torso", checked)
                                }
                                CheckBox {
                                    text: "Left Arm"
                                    checked: appController.editorPresenter.leftArmVisible
                                    onToggled: appController.editorPresenter.setPartVisible("LeftArm", checked)
                                }
                                CheckBox {
                                    text: "Right Arm"
                                    checked: appController.editorPresenter.rightArmVisible
                                    onToggled: appController.editorPresenter.setPartVisible("RightArm", checked)
                                }
                                CheckBox {
                                    text: "Left Leg"
                                    checked: appController.editorPresenter.leftLegVisible
                                    onToggled: appController.editorPresenter.setPartVisible("LeftLeg", checked)
                                }
                                CheckBox {
                                    text: "Right Leg"
                                    checked: appController.editorPresenter.rightLegVisible
                                    onToggled: appController.editorPresenter.setPartVisible("RightLeg", checked)
                                }
                            }
                        }

                        Rectangle {
                            color: "#2A2A2A"
                            antialiasing: false

                            Text {
                                anchors.centerIn: parent
                                text: "History panel plug"
                                color: "#CCCCCC"
                            }
                        }
                    }
                }
            }
        }

    }
}
