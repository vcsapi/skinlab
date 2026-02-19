import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Window
import QtQuick3D
import QtQuick3D.AssetUtils
import SkinLab

Item {
    id: editorRoot
    focus: true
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
    property bool layerOpacitySliderActive: false
    property bool hoverPixelHighlightEnabled: true
    property bool hoverPixelValid: false
    property int hoverPixelX: -1
    property int hoverPixelY: -1
    property bool showSelectionOverlay: true
    property bool keepSelectionAfterMove: true
    property string eyedropperTarget: "Active"
    property bool editingBrushTransparencyValue: false
    property string brushTransparencyInputText: "0"
    property bool editingToolSizeValue: false
    property string toolSizeInputText: "1"
    property bool editingBrushRoundingValue: false
    property string brushRoundingInputText: "0"
    property bool editingToleranceValue: false
    property string toleranceInputText: "0"
    property bool swapCanvasAndPreview: false
    property bool overlayDisabledFor3DPaint: false
    property bool wheelSizeKeyPressed: false
    property bool wheelTransparencyKeyPressed: false
    property bool wheelRoundingKeyPressed: false
    property bool showViewportModeToggleButton: true
    property bool showOverlayToggleButton: true
    property bool showScaleLabel: true
    property bool showCoordinateLabel: true
    readonly property real defaultPreviewOrbitYaw: 0
    readonly property real defaultPreviewOrbitPitch: 0
    readonly property real defaultPreviewPanX: 0
    readonly property real defaultPreviewPanY: -42
    readonly property real defaultPreviewCameraDistance: 160
    readonly property var shortcutsHelpEntries: [
        { key: "Ctrl+?", action: "Show shortcuts panel" },
        { key: "Ctrl+Z", action: "Undo" },
        { key: "Ctrl+Y", action: "Redo" },
        { key: "Ctrl+D", action: "Duplicate selected layer" },
        { key: "Ctrl+T", action: "Create new layer" },
        { key: "Delete", action: "Delete selected layer" },
        { key: "Up / Down", action: "Select previous/next layer" },
        { key: "Ctrl+Up / Ctrl+Down", action: "Move selected layer up/down" },
        { key: "[ / ]", action: "Move selected layer to top/bottom" },
        { key: "Left / Right", action: "Switch Layers/Settings tabs" },
        { key: "Ctrl+F", action: "Switch to Fill tool" },
        { key: "Ctrl+R", action: "Toggle overlay display mode for 3D paint" },
        { key: "D+Wheel", action: "Brush transparency" },
        { key: "S+Wheel", action: "Brush size" },
        { key: "G+Wheel", action: "Brush rounding" },
        { key: "Shift+Wheel", action: "Pan canvas horizontally" },
        { key: "1..0", action: "Set selected layer opacity (10%..100%)" },
        { key: "Ctrl++ / Ctrl+-", action: "Zoom in/out" },
        { key: "X", action: "Swap primary/secondary colors" }
    ]
    Keys.onPressed: function(event) {
        if (event.isAutoRepeat) {
            return
        }
        if (event.key === Qt.Key_S) {
            wheelSizeKeyPressed = true
        } else if (event.key === Qt.Key_D) {
            wheelTransparencyKeyPressed = true
        } else if (event.key === Qt.Key_G) {
            wheelRoundingKeyPressed = true
        }
    }
    Keys.onReleased: function(event) {
        if (event.isAutoRepeat) {
            return
        }
        if (event.key === Qt.Key_S) {
            wheelSizeKeyPressed = false
        } else if (event.key === Qt.Key_D) {
            wheelTransparencyKeyPressed = false
        } else if (event.key === Qt.Key_G) {
            wheelRoundingKeyPressed = false
        }
    }
    property int selectedCanvasScaleIndex: 4
    readonly property var canvasScaleOptions: [
        { label: "1024x1224", width: 1024, height: 1224 },
        { label: "512x512", width: 512, height: 512 },
        { label: "256x256", width: 256, height: 256 },
        { label: "128x128", width: 128, height: 128 },
        { label: "64x64", width: 64, height: 64 },
        { label: "32x32", width: 32, height: 32 },
        { label: "16x16", width: 16, height: 16 },
        { label: "8x8", width: 8, height: 8 }
    ]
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

    function activeColorAlphaPercent() {
        var colorValue = primaryIsActive ? primaryColor : secondaryColor
        return Math.round(colorValue.a * 100)
    }

    function setActiveColorAlphaPercent(percent) {
        var clamped = Math.max(0, Math.min(100, percent))
        var colorValue = primaryIsActive ? primaryColor : secondaryColor
        var updated = Qt.rgba(colorValue.r, colorValue.g, colorValue.b, clamped / 100.0)
        if (primaryIsActive) {
            primaryColor = updated
        } else {
            secondaryColor = updated
        }
        applyActiveColorToPresenter()
    }

    function clampInt(inputValue, minimum, maximum, fallback) {
        var parsed = parseInt(String(inputValue).trim())
        if (isNaN(parsed)) {
            parsed = fallback
        }
        return Math.max(minimum, Math.min(maximum, parsed))
    }

    function returnKeyboardFocusToEditor() {
        editorRoot.focus = true
        editorRoot.forceActiveFocus()
    }

    function toggleShortcutsDialog() {
        if (shortcutsWindow.visible) {
            shortcutsWindow.close()
        } else {
            shortcutsWindow.show()
            shortcutsWindow.requestActivate()
        }
    }

    function toggleCanvasPreviewSwap() {
        swapCanvasAndPreview = !swapCanvasAndPreview
    }

    function setOverlayDisabledFor3DPaint(disabled) {
        if (overlayDisabledFor3DPaint === disabled) {
            return
        }
        overlayDisabledFor3DPaint = disabled
        updatePresenterLayerParamsFromModel()
    }

    function textureOverlayRegions() {
        if (appController.editorPresenter.projectFormat === "64x32") {
            return [
                { x: 40, y: 0, w: 8, h: 8 },
                { x: 48, y: 0, w: 8, h: 8 },
                { x: 32, y: 8, w: 8, h: 8 },
                { x: 40, y: 8, w: 8, h: 8 },
                { x: 48, y: 8, w: 8, h: 8 },
                { x: 56, y: 8, w: 8, h: 8 }
            ]
        }
        return [
            { x: 40, y: 0, w: 8, h: 8 },
            { x: 48, y: 0, w: 8, h: 8 },
            { x: 32, y: 8, w: 8, h: 8 },
            { x: 40, y: 8, w: 8, h: 8 },
            { x: 48, y: 8, w: 8, h: 8 },
            { x: 56, y: 8, w: 8, h: 8 },
            { x: 20, y: 32, w: 8, h: 4 },
            { x: 28, y: 32, w: 8, h: 4 },
            { x: 16, y: 36, w: 4, h: 12 },
            { x: 20, y: 36, w: 8, h: 12 },
            { x: 28, y: 36, w: 4, h: 12 },
            { x: 32, y: 36, w: 8, h: 12 },
            { x: 44, y: 32, w: 4, h: 4 },
            { x: 48, y: 32, w: 4, h: 4 },
            { x: 40, y: 36, w: 4, h: 12 },
            { x: 44, y: 36, w: 4, h: 12 },
            { x: 48, y: 36, w: 4, h: 12 },
            { x: 52, y: 36, w: 4, h: 12 },
            { x: 4, y: 32, w: 4, h: 4 },
            { x: 8, y: 32, w: 4, h: 4 },
            { x: 0, y: 36, w: 4, h: 12 },
            { x: 4, y: 36, w: 4, h: 12 },
            { x: 8, y: 36, w: 4, h: 12 },
            { x: 12, y: 36, w: 4, h: 12 },
            { x: 52, y: 48, w: 4, h: 4 },
            { x: 56, y: 48, w: 4, h: 4 },
            { x: 48, y: 52, w: 4, h: 12 },
            { x: 52, y: 52, w: 4, h: 12 },
            { x: 56, y: 52, w: 4, h: 12 },
            { x: 60, y: 52, w: 4, h: 12 },
            { x: 4, y: 48, w: 4, h: 4 },
            { x: 8, y: 48, w: 4, h: 4 },
            { x: 0, y: 52, w: 4, h: 12 },
            { x: 4, y: 52, w: 4, h: 12 },
            { x: 8, y: 52, w: 4, h: 12 },
            { x: 12, y: 52, w: 4, h: 12 }
        ]
    }

    function textureLayerKindAt(px, py) {
        var overlayRegions = textureOverlayRegions()
        for (var i = 0; i < overlayRegions.length; ++i) {
            var region = overlayRegions[i]
            if (px >= region.x && py >= region.y
                    && px < region.x + region.w && py < region.y + region.h) {
                return "Overlay"
            }
        }
        return "Base"
    }

    function applyCanvasPreviewSwap() {
        if (!canvasFrame || !previewViewport || !centerCanvasHost || !centerPreviewHost || !rightPreviewHost || !rightCanvasHost) {
            return
        }
        var canvasTarget = swapCanvasAndPreview ? rightCanvasHost : centerCanvasHost
        var previewTarget = swapCanvasAndPreview ? centerPreviewHost : rightPreviewHost

        if (canvasFrame.parent !== canvasTarget) {
            canvasFrame.parent = canvasTarget
        }
        if (previewViewport.parent !== previewTarget) {
            previewViewport.parent = previewTarget
        }
        canvasFrame.anchors.fill = canvasTarget
        previewViewport.anchors.fill = previewTarget
    }

    function commitBrushTransparency(inputText) {
        var transparency = clampInt(inputText, 0, 100, 100 - appController.editorPresenter.brushOpacity)
        appController.editorPresenter.setBrushOpacity(100 - transparency)
        brushTransparencyInputText = String(transparency)
        editingBrushTransparencyValue = false
        returnKeyboardFocusToEditor()
    }

    function beginBrushTransparencyEdit() {
        brushTransparencyInputText = String(Math.round(100 - appController.editorPresenter.brushOpacity))
        editingBrushTransparencyValue = true
    }

    function commitBrushSize(inputText) {
        var size = clampInt(inputText, 1, 256, appController.editorPresenter.brushSize)
        appController.editorPresenter.setBrushSize(size)
        toolSizeInputText = String(size)
        editingToolSizeValue = false
        returnKeyboardFocusToEditor()
    }

    function beginToolSizeEdit() {
        toolSizeInputText = String(appController.editorPresenter.brushSize)
        editingToolSizeValue = true
    }

    function commitBrushRounding(inputText) {
        var rounding = clampInt(inputText, 0, 100, appController.editorPresenter.brushRounding)
        appController.editorPresenter.setBrushRounding(rounding)
        brushRoundingInputText = String(rounding)
        editingBrushRoundingValue = false
        returnKeyboardFocusToEditor()
    }

    function beginBrushRoundingEdit() {
        brushRoundingInputText = String(appController.editorPresenter.brushRounding)
        editingBrushRoundingValue = true
    }

    function adjustBrushTransparencyBy(delta) {
        var currentTransparency = Math.round(100 - appController.editorPresenter.brushOpacity)
        var nextTransparency = Math.max(0, Math.min(100, currentTransparency + delta))
        appController.editorPresenter.setBrushOpacity(100 - nextTransparency)
        brushTransparencyInputText = String(nextTransparency)
        editingBrushTransparencyValue = false
    }

    function adjustBrushSizeBy(delta) {
        var nextSize = Math.max(1, Math.min(256, appController.editorPresenter.brushSize + delta))
        appController.editorPresenter.setBrushSize(nextSize)
        toolSizeInputText = String(nextSize)
        editingToolSizeValue = false
    }

    function adjustBrushRoundingBy(delta) {
        var nextRounding = Math.max(0, Math.min(100, appController.editorPresenter.brushRounding + delta))
        appController.editorPresenter.setBrushRounding(nextRounding)
        brushRoundingInputText = String(nextRounding)
        editingBrushRoundingValue = false
    }

    function applyLayerOpacityShortcut(digit) {
        if (digit < 0 || digit > 9) {
            return
        }
        commitOpacityEdit(String(digit === 0 ? 100 : digit * 10))
    }

    function wheelNotchStep(wheel) {
        if (wheel.angleDelta.y !== 0) {
            return wheel.angleDelta.y > 0 ? 1 : -1
        }
        if (wheel.pixelDelta.y !== 0) {
            return wheel.pixelDelta.y > 0 ? 1 : -1
        }
        if (wheel.pixelDelta.x !== 0) {
            return wheel.pixelDelta.x > 0 ? 1 : -1
        }
        return 0
    }

    function commitTolerance(inputText) {
        var tolerance = clampInt(inputText, 0, 255, appController.editorPresenter.tolerance)
        appController.editorPresenter.setTolerance(tolerance)
        toleranceInputText = String(tolerance)
        editingToleranceValue = false
        returnKeyboardFocusToEditor()
    }

    function beginToleranceEdit() {
        toleranceInputText = String(appController.editorPresenter.tolerance)
        editingToleranceValue = true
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
        if (String(selected.layerId || "").length > 0) {
            appController.editorPresenter.setActiveLayerId(selected.layerId)
        }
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
            layerId: "layer-" + Date.now().toString() + "-" + Math.floor(Math.random() * 1000000).toString(),
            label: source.label + " Copy",
            isVisible: source.isVisible,
            opacityPercent: source.opacityPercent,
            layerKind: duplicatedKind,
            locked: false,
            duplicateOfLayerId: source.layerId
        })
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
        selectLayer(index + 1)
    }

    function duplicateSelectedLayer() {
        duplicateLayer(selectedLayerIndex)
    }

    function isAnyInlineEditorActive() {
        return editingLayerIndex >= 0
                || editingOpacityValue
                || editingBrushTransparencyValue
                || editingToolSizeValue
                || editingBrushRoundingValue
                || editingToleranceValue
    }

    function requestDeleteSelectedLayer() {
        if (selectedLayerIndex < 0 || selectedLayerIndex >= layersModel.count) {
            return
        }
        var selected = layersModel.get(selectedLayerIndex)
        if (selected.locked) {
            return
        }
        deleteSelectedLayer()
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
            layerId: "layer-" + Date.now().toString() + "-" + Math.floor(Math.random() * 1000000).toString(),
            label: label,
            isVisible: true,
            opacityPercent: 100,
            layerKind: "Both",
            locked: false,
            duplicateOfLayerId: ""
        })
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
        selectLayer(layersModel.count - 1)
    }

    function selectLayerByOffset(offset) {
        if (layersModel.count <= 0) {
            return
        }
        var baseIndex = selectedLayerIndex
        if (baseIndex < 0 || baseIndex >= layersModel.count) {
            baseIndex = 0
        }
        var nextIndex = Math.max(0, Math.min(layersModel.count - 1, baseIndex + offset))
        selectLayer(nextIndex)
    }

    function moveSelectedLayerByOffset(offset) {
        if (layersModel.count <= 1 || selectedLayerIndex < 0 || selectedLayerIndex >= layersModel.count) {
            return
        }
        var target = Math.max(0, Math.min(layersModel.count - 1, selectedLayerIndex + offset))
        moveLayer(selectedLayerIndex, target)
        selectLayer(target)
    }

    function moveSelectedLayerToExtreme(toTop) {
        if (layersModel.count <= 1 || selectedLayerIndex < 0 || selectedLayerIndex >= layersModel.count) {
            return
        }
        var target = toTop ? 0 : (layersModel.count - 1)
        moveLayer(selectedLayerIndex, target)
        selectLayer(target)
    }

    function switchStatusTabByOffset(offset) {
        var count = 2
        var next = (statusTabIndex + offset) % count
        if (next < 0) {
            next += count
        }
        statusTabIndex = next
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
            layerId: moved.layerId,
            label: moved.label,
            isVisible: moved.isVisible,
            opacityPercent: moved.opacityPercent,
            layerKind: moved.layerKind,
            locked: moved.locked,
            duplicateOfLayerId: moved.duplicateOfLayerId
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
            returnKeyboardFocusToEditor()
            return
        }
        var trimmed = String(newName).trim()
        if (trimmed.length > 0) {
            layersModel.setProperty(index, "label", trimmed)
            persistLayerModel()
        }
        editingLayerIndex = -1
        returnKeyboardFocusToEditor()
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
        returnKeyboardFocusToEditor()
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
                                                           overlayDisabledFor3DPaint ? false : overlayVisible,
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
                           layerId: layer.layerId,
                           label: layer.label,
                           isVisible: layer.isVisible,
                           opacityPercent: layer.opacityPercent,
                           layerKind: layer.layerKind,
                           locked: layer.locked,
                           duplicateOfLayerId: layer.duplicateOfLayerId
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
            var layerId = String(layer.layerId || ("layer-" + Date.now().toString() + "-" + i.toString()))
            var label = String(layer.label || (kind === "Base" ? "Base" : (kind === "Overlay" ? "Overlay" : "Layer")))
            var opacity = parseInt(layer.opacityPercent)
            if (isNaN(opacity)) {
                opacity = 100
            }
            opacity = Math.max(0, Math.min(100, opacity))
            layersModel.append({
                                 layerId: layerId,
                                 label: label,
                                 isVisible: layer.isVisible !== false,
                                 opacityPercent: opacity,
                                 layerKind: kind,
                                 locked: locked,
                                 duplicateOfLayerId: ""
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
        return false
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

    function applyStrokeForSelectedLayer(phase, x, y, forceBaseLayer, preferredLayerKind) {
        if (!forceBaseLayer && !preferredLayerKind && !selectedLayerIsVisible()) {
            return
        }
        if (forceBaseLayer) {
            appController.editorPresenter.setActiveLayer("Base")
            if (phase === "begin") {
                appController.editorPresenter.beginStroke(x, y)
            } else if (phase === "continue") {
                appController.editorPresenter.continueStroke(x, y)
            } else if (phase === "end") {
                appController.editorPresenter.endStroke(x, y)
            }
            return
        }
        if (preferredLayerKind === "Base" || preferredLayerKind === "Overlay") {
            appController.editorPresenter.setActiveLayer(preferredLayerKind)
        } else {
            var selected = layersModel.get(selectedLayerIndex)
            if (selected && String(selected.layerId || "").length > 0) {
                appController.editorPresenter.setActiveLayerId(selected.layerId)
            } else {
                var kind = selectedLayerKind()
                if (kind === "Base" || kind === "Overlay") {
                    appController.editorPresenter.setActiveLayer(kind)
                }
            }
        }
        if (phase === "begin") {
            appController.editorPresenter.beginStroke(x, y)
        } else if (phase === "continue") {
            appController.editorPresenter.continueStroke(x, y)
        } else if (phase === "end") {
            appController.editorPresenter.endStroke(x, y)
        }
    }

    function resetPreviewCameraView() {
        if (!previewViewport) {
            return
        }
        previewViewport.orbitYaw = defaultPreviewOrbitYaw
        previewViewport.orbitPitch = defaultPreviewOrbitPitch
        previewViewport.panX = defaultPreviewPanX
        previewViewport.panY = defaultPreviewPanY
        previewViewport.cameraDistance = defaultPreviewCameraDistance
        previewViewport.dragMode = 0
        previewViewport.isPainting3D = false
        previewViewport.lastPaintTexPoint = null
    }

    Component.onCompleted: {
        applyActiveColorToPresenter()
        loadLayerModelFromPresenter()
        syncLayerModel()
        updatePresenterLayerParamsFromModel()
        persistLayerModel()
        applyCanvasPreviewSwap()
        resetPreviewCameraView()
    }

    onVisibleChanged: if (visible) resetPreviewCameraView()
    onSwapCanvasAndPreviewChanged: applyCanvasPreviewSwap()

    Connections {
        target: appController.editorPresenter
        function onSelectedColorChanged(r, g, b, a) {
            var picked = Qt.rgba(r / 255, g / 255, b / 255, a / 255)
            if (skipNextRecentColorUpdate) {
                skipNextRecentColorUpdate = false
            } else {
                pushRecentColor(picked)
            }
            var isEyedropper = appController.editorPresenter.activeTool === "Eyedropper"
            if (isEyedropper && eyedropperTarget === "Primary") {
                primaryIsActive = true
                primaryColor = picked
                applyActiveColorToPresenter()
            } else if (isEyedropper && eyedropperTarget === "Secondary") {
                primaryIsActive = false
                secondaryColor = picked
                applyActiveColorToPresenter()
            } else if (primaryIsActive) {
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
        interval: 40
        repeat: false
        onTriggered: {
            if (!pendingLayerPresentationUpdate) {
                return
            }
            pendingLayerPresentationUpdate = false
            updatePresenterLayerParamsFromModel()
            if (layerOpacitySliderActive && pendingLayerPresentationUpdate) {
                layerPresentationUpdateTimer.start()
            }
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

    Window {
        id: shortcutsWindow
        title: "Keyboard Shortcuts"
        width: 560
        height: 440
        visible: false
        color: "#2A2A2A"
        flags: Qt.Dialog
        transientParent: editorRoot.Window.window

        onClosing: returnKeyboardFocusToEditor()

        Shortcut {
            sequence: "Esc"
            context: Qt.WindowShortcut
            onActivated: shortcutsWindow.close()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            Text {
                text: "Available shortcuts"
                color: "#EDEDED"
                font.pixelSize: 12
                font.bold: true
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: "#3B3B3B"
                antialiasing: false
            }

            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                ColumnLayout {
                    width: parent.width
                    spacing: 4

                    Repeater {
                        model: shortcutsHelpEntries
                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 28
                            color: "#303030"
                            antialiasing: false

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 10

                                Rectangle {
                                    Layout.preferredWidth: 170
                                    Layout.fillHeight: true
                                    color: "#1F1F1F"
                                    antialiasing: false

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.key
                                        color: "#EDEDED"
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.action
                                    color: "#D0D0D0"
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }
                    }
                }
            }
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

    component TabButton: Button {
        id: tabButtonRoot
        property bool active: false
        property Item previousTabButton: null
        property Item nextTabButton: null
        implicitHeight: 28
        focusPolicy: Qt.StrongFocus
        activeFocusOnTab: true

        Keys.onPressed: function(event) {
            var shiftPressed = (event.modifiers & Qt.ShiftModifier) !== 0
            if (event.key === Qt.Key_Tab) {
                if (shiftPressed && previousTabButton) {
                    previousTabButton.forceActiveFocus()
                } else if (!shiftPressed && nextTabButton) {
                    nextTabButton.forceActiveFocus()
                }
                event.accepted = true
                return
            }
            if (event.key === Qt.Key_Backtab && previousTabButton) {
                previousTabButton.forceActiveFocus()
                event.accepted = true
                return
            }
            if (event.key === Qt.Key_Left && previousTabButton) {
                previousTabButton.forceActiveFocus()
                event.accepted = true
                return
            }
            if (event.key === Qt.Key_Right && nextTabButton) {
                nextTabButton.forceActiveFocus()
                event.accepted = true
                return
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                tabButtonRoot.clicked()
                event.accepted = true
            }
        }

        background: Rectangle {
            color: tabButtonRoot.active ? "#128947" : "#2A2A2A"
            border.color: tabButtonRoot.activeFocus ? "#EDEDED" : "#000000"
            border.width: tabButtonRoot.activeFocus ? 3 : 2
            antialiasing: false
        }

        contentItem: Text {
            text: tabButtonRoot.text
            color: "#EDEDED"
            font.pixelSize: 12
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    component SolidActionButton: Item {
        id: actionButtonRoot
        property string text: ""
        property string iconSource: ""
        property int iconSize: 16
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
            visible: actionButtonRoot.iconSource.length === 0
        }

        Image {
            anchors.centerIn: parent
            width: actionButtonRoot.iconSize
            height: actionButtonRoot.iconSize
            source: actionButtonRoot.iconSource
            fillMode: Image.PreserveAspectFit
            visible: actionButtonRoot.iconSource.length > 0
        }

        MouseArea {
            anchors.fill: parent
            onClicked: actionButtonRoot.clicked()
        }
    }

    ListModel {
        id: layersModel
        ListElement { layerId: "base"; label: "Base"; isVisible: true; opacityPercent: 100; layerKind: "Base"; locked: false; duplicateOfLayerId: "" }
        ListElement { layerId: "overlay"; label: "Overlay"; isVisible: true; opacityPercent: 100; layerKind: "Overlay"; locked: false; duplicateOfLayerId: "" }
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
                    id: centerCanvasHost
                    anchors.fill: parent
                }

                Item {
                    id: centerPreviewHost
                    anchors.fill: parent
                }

                Item {
                    id: canvasFrame
                    anchors.fill: parent
                    anchors.margins: 0
                    readonly property int textureWidth: 64
                    readonly property int textureHeight: appController.editorPresenter.projectFormat === "64x32" ? 32 : 64
                    readonly property int workspaceWidth: editorRoot.canvasScaleOptions[editorRoot.selectedCanvasScaleIndex].width
                    readonly property int workspaceHeight: editorRoot.canvasScaleOptions[editorRoot.selectedCanvasScaleIndex].height
                    readonly property real pixelScale: Math.max(0.0001, Math.min(width / workspaceWidth,
                                                                                  height / workspaceHeight))
                    property real viewCenterX: textureWidth * 0.5
                    property real viewCenterY: textureHeight * 0.5

                    function clampCenter(value, textureSize, visibleSize) {
                        if (visibleSize >= textureSize) {
                            return textureSize * 0.5
                        }
                        var minCenter = visibleSize * 0.5
                        var maxCenter = textureSize - visibleSize * 0.5
                        return Math.max(minCenter, Math.min(maxCenter, value))
                    }

                    function ensureViewCenterBounds() {
                        var visibleWidth = width / pixelScale
                        var visibleHeight = height / pixelScale
                        viewCenterX = clampCenter(viewCenterX, textureWidth, visibleWidth)
                        viewCenterY = clampCenter(viewCenterY, textureHeight, visibleHeight)
                    }

                    function panByTextureDelta(dx, dy) {
                        viewCenterX = viewCenterX + dx
                        viewCenterY = viewCenterY + dy
                        ensureViewCenterBounds()
                    }

                    function setScaleIndex(nextIndex, anchorX, anchorY) {
                        var bounded = Math.max(0, Math.min(editorRoot.canvasScaleOptions.length - 1, nextIndex))
                        if (bounded === editorRoot.selectedCanvasScaleIndex) {
                            return
                        }

                        var oldPixelScale = pixelScale
                        var oldTextureX = (anchorX - textureLayer.x) / oldPixelScale
                        var oldTextureY = (anchorY - textureLayer.y) / oldPixelScale

                        editorRoot.selectedCanvasScaleIndex = bounded
                        Qt.callLater(function() {
                            var nextPixelScale = pixelScale
                            viewCenterX = oldTextureX + (width * 0.5 - anchorX) / nextPixelScale
                            viewCenterY = oldTextureY + (height * 0.5 - anchorY) / nextPixelScale
                            ensureViewCenterBounds()
                        })
                    }

                    function zoomInAt(anchorX, anchorY) {
                        setScaleIndex(editorRoot.selectedCanvasScaleIndex + 1, anchorX, anchorY)
                    }

                    function zoomOutAt(anchorX, anchorY) {
                        setScaleIndex(editorRoot.selectedCanvasScaleIndex - 1, anchorX, anchorY)
                    }

                    onWidthChanged: ensureViewCenterBounds()
                    onHeightChanged: ensureViewCenterBounds()
                    onTextureHeightChanged: ensureViewCenterBounds()

                    Rectangle {
                        anchors.fill: parent
                        color: "#2E2E2E"
                        antialiasing: false
                    }

                    Item {
                        anchors.fill: parent
                        clip: true

                        Item {
                            id: textureLayer
                            width: canvasFrame.textureWidth * canvasFrame.pixelScale
                            height: canvasFrame.textureHeight * canvasFrame.pixelScale
                            x: Math.round(canvasFrame.width * 0.5 - canvasFrame.viewCenterX * canvasFrame.pixelScale)
                            y: Math.round(canvasFrame.height * 0.5 - canvasFrame.viewCenterY * canvasFrame.pixelScale)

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
                                isLegacyFormat: appController.editorPresenter.projectFormat === "64x32"
                            }

                            Rectangle {
                                readonly property bool brushLikeTool: appController.editorPresenter.activeTool === "Brush"
                                                                       || appController.editorPresenter.activeTool === "Eraser"
                                readonly property int previewRadius: brushLikeTool
                                                                     ? Math.max(0, appController.editorPresenter.brushSize - 1)
                                                                     : 0
                                visible: editorRoot.hoverPixelHighlightEnabled && editorRoot.hoverPixelValid
                                x: (editorRoot.hoverPixelX - previewRadius) * canvasFrame.pixelScale
                                y: (editorRoot.hoverPixelY - previewRadius) * canvasFrame.pixelScale
                                width: Math.max(1, (previewRadius * 2 + 1) * canvasFrame.pixelScale)
                                height: Math.max(1, (previewRadius * 2 + 1) * canvasFrame.pixelScale)
                                radius: Math.floor((Math.min(width, height) * appController.editorPresenter.brushRounding) / 200)
                                color: "#80FFFFFF"
                                border.color: "#FFFFFFFF"
                                border.width: 1
                                antialiasing: false
                            }

                            Rectangle {
                                visible: showSelectionOverlay && appController.editorPresenter.hasSelection
                                x: appController.editorPresenter.selectionX * canvasFrame.pixelScale
                                y: appController.editorPresenter.selectionY * canvasFrame.pixelScale
                                width: Math.max(1, appController.editorPresenter.selectionWidth * canvasFrame.pixelScale)
                                height: Math.max(1, appController.editorPresenter.selectionHeight * canvasFrame.pixelScale)
                                color: "#30FFFFFF"
                                border.color: "#FFFFFFFF"
                                border.width: 1
                                antialiasing: false
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton
                        hoverEnabled: true
                        onWheel: function(wheel) {
                            if (wheel.modifiers & Qt.ControlModifier) {
                                if (wheel.angleDelta.y > 0) {
                                    canvasFrame.zoomInAt(wheel.x, wheel.y)
                                } else if (wheel.angleDelta.y < 0) {
                                    canvasFrame.zoomOutAt(wheel.x, wheel.y)
                                }
                                wheel.accepted = true
                                return
                            }

                            var shiftPressed = (wheel.modifiers & Qt.ShiftModifier) !== 0
                            if (wheelRoundingKeyPressed || wheelTransparencyKeyPressed || wheelSizeKeyPressed) {
                                var wheelStep = wheelNotchStep(wheel)
                                if (wheelStep === 0) {
                                    return
                                }
                                if (wheelRoundingKeyPressed) {
                                    adjustBrushRoundingBy(wheelStep * 5)
                                } else if (wheelTransparencyKeyPressed) {
                                    adjustBrushTransparencyBy(wheelStep)
                                } else if (wheelSizeKeyPressed) {
                                    adjustBrushSizeBy(wheelStep)
                                }
                                wheel.accepted = true
                                return
                            }

                            var visibleWidth = canvasFrame.width / canvasFrame.pixelScale
                            var visibleHeight = canvasFrame.height / canvasFrame.pixelScale
                            if (shiftPressed) {
                                if (wheel.pixelDelta.x !== 0) {
                                    canvasFrame.panByTextureDelta(-wheel.pixelDelta.x / canvasFrame.pixelScale, 0)
                                } else if (wheel.pixelDelta.y !== 0) {
                                    canvasFrame.panByTextureDelta(-wheel.pixelDelta.y / canvasFrame.pixelScale, 0)
                                } else if (wheel.angleDelta.y !== 0) {
                                    canvasFrame.panByTextureDelta(-(wheel.angleDelta.y / 120) * Math.max(1, visibleWidth * 0.12), 0)
                                }
                            } else {
                                if (wheel.pixelDelta.y !== 0) {
                                    canvasFrame.panByTextureDelta(0, -wheel.pixelDelta.y / canvasFrame.pixelScale)
                                } else if (wheel.angleDelta.y !== 0) {
                                    canvasFrame.panByTextureDelta(0, -(wheel.angleDelta.y / 120) * Math.max(1, visibleHeight * 0.12))
                                }
                            }
                            wheel.accepted = true
                        }
                        onPressed: function(mouse) { handlePress(mouse) }
                        onPositionChanged: function(mouse) {
                            updateHover(mouse)
                            if (pressed) {
                                handleMove(mouse)
                            }
                        }
                        onReleased: function(mouse) { handleRelease(mouse) }
                        onExited: editorRoot.hoverPixelValid = false

                        function updateHover(mouseEvent) {
                            var px = Math.floor((mouseEvent.x - textureLayer.x) / canvasFrame.pixelScale)
                            var py = Math.floor((mouseEvent.y - textureLayer.y) / canvasFrame.pixelScale)
                            var valid = px >= 0 && py >= 0 && px < canvasFrame.textureWidth && py < canvasFrame.textureHeight
                            editorRoot.hoverPixelValid = valid
                            if (valid) {
                                editorRoot.hoverPixelX = px
                                editorRoot.hoverPixelY = py
                            }
                        }

                        function handlePress(mouseEvent) {
                            var px = Math.floor((mouseEvent.x - textureLayer.x) / canvasFrame.pixelScale)
                            var py = Math.floor((mouseEvent.y - textureLayer.y) / canvasFrame.pixelScale)
                            if (px < 0 || py < 0 || px >= canvasFrame.textureWidth || py >= canvasFrame.textureHeight) {
                                return
                            }
                            applyStrokeForSelectedLayer("begin", px, py)
                        }

                        function handleMove(mouseEvent) {
                            var px = Math.floor((mouseEvent.x - textureLayer.x) / canvasFrame.pixelScale)
                            var py = Math.floor((mouseEvent.y - textureLayer.y) / canvasFrame.pixelScale)
                            if (px < 0 || py < 0 || px >= canvasFrame.textureWidth || py >= canvasFrame.textureHeight) {
                                return
                            }
                            applyStrokeForSelectedLayer("continue", px, py)
                        }

                        function handleRelease(mouseEvent) {
                            if (canvasFrame.textureWidth <= 0 || canvasFrame.textureHeight <= 0) {
                                return
                            }
                            var px = Math.floor((mouseEvent.x - textureLayer.x) / canvasFrame.pixelScale)
                            var py = Math.floor((mouseEvent.y - textureLayer.y) / canvasFrame.pixelScale)
                            px = Math.max(0, Math.min(canvasFrame.textureWidth - 1, px))
                            py = Math.max(0, Math.min(canvasFrame.textureHeight - 1, py))
                            applyStrokeForSelectedLayer("end", px, py)
                            if (appController.editorPresenter.activeTool === "Move" && !keepSelectionAfterMove) {
                                appController.editorPresenter.clearSelection()
                            }
                        }
                    }
                }

                Column {
                    visible: !swapCanvasAndPreview && (showScaleLabel || showCoordinateLabel)
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.leftMargin: 12
                    anchors.topMargin: 12
                    spacing: 0
                    z: 3

                    Row {
                        spacing: 10

                        Text {
                            visible: showScaleLabel
                            text: "Scale: " + editorRoot.canvasScaleOptions[editorRoot.selectedCanvasScaleIndex].label
                            color: "#FFFFFF"
                            style: Text.Outline
                            styleColor: "#000000"
                            font.pixelSize: 11
                            font.bold: true
                        }

                        Text {
                            visible: showCoordinateLabel
                            text: editorRoot.hoverPixelValid
                                  ? "X: " + editorRoot.hoverPixelX + "  Y: " + editorRoot.hoverPixelY
                                  : "X: -  Y: -"
                            color: "#FFFFFF"
                            style: Text.Outline
                            styleColor: "#000000"
                            font.pixelSize: 11
                            font.bold: true
                        }
                    }
                }

                Button {
                    id: viewportModeToggle
                    visible: showViewportModeToggleButton
                    anchors.top: parent.top
                    anchors.right: parent.right
                    anchors.topMargin: 12
                    anchors.rightMargin: 12
                    z: 4
                    implicitWidth: 64
                    implicitHeight: 28
                    padding: 0
                    hoverEnabled: true
                    text: swapCanvasAndPreview ? "2D" : "3D"
                    onClicked: toggleCanvasPreviewSwap()

                    background: Rectangle {
                        color: parent.hovered ? "#128947"
                                              : (parent.pressed ? "#3B3B3B" : "#2A2A2A")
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
                            opacity: 0.22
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
                            opacity: 0.28
                            antialiasing: false
                        }
                    }

                    contentItem: Text {
                        text: viewportModeToggle.text
                        color: "#EDEDED"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: 12
                        font.bold: true
                    }
                }

                Button {
                    id: overlayDisableToggle
                    visible: showOverlayToggleButton
                    anchors.top: viewportModeToggle.bottom
                    anchors.right: parent.right
                    anchors.topMargin: 8
                    anchors.rightMargin: 12
                    z: 4
                    implicitWidth: 96
                    implicitHeight: 28
                    padding: 0
                    hoverEnabled: true
                    text: overlayDisabledFor3DPaint ? "Overlay Off" : "Overlay On"
                    onClicked: setOverlayDisabledFor3DPaint(!overlayDisabledFor3DPaint)

                    background: Rectangle {
                        color: parent.hovered ? "#128947"
                                              : (parent.pressed ? "#3B3B3B" : "#2A2A2A")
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
                            opacity: 0.22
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
                            opacity: 0.28
                            antialiasing: false
                        }
                    }

                    contentItem: Text {
                        text: overlayDisableToggle.text
                        color: "#EDEDED"
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: 12
                        font.bold: true
                    }
                }

                Shortcut {
                    sequence: "Ctrl++"
                    onActivated: canvasFrame.zoomInAt(canvasFrame.width * 0.5, canvasFrame.height * 0.5)
                }

                Shortcut {
                    sequence: "Ctrl+="
                    onActivated: canvasFrame.zoomInAt(canvasFrame.width * 0.5, canvasFrame.height * 0.5)
                }

                Shortcut {
                    sequence: "Ctrl+-"
                    onActivated: canvasFrame.zoomOutAt(canvasFrame.width * 0.5, canvasFrame.height * 0.5)
                }

                Shortcut {
                    sequence: "Ctrl+F"
                    onActivated: {
                        appController.editorPresenter.setFillContiguous(false)
                        appController.editorPresenter.setTool("Fill")
                    }
                }

                Shortcut {
                    sequence: "Ctrl+D"
                    onActivated: duplicateSelectedLayer()
                }

                Shortcut {
                    sequence: "Ctrl+T"
                    onActivated: addLayer()
                }

                Shortcut {
                    sequence: "Ctrl+?"
                    onActivated: toggleShortcutsDialog()
                }

                Shortcut {
                    sequence: "Ctrl+/"
                    onActivated: toggleShortcutsDialog()
                }

                Shortcut {
                    sequence: "Ctrl+Shift+/"
                    onActivated: toggleShortcutsDialog()
                }

                Shortcut {
                    sequence: "Delete"
                    enabled: !isAnyInlineEditorActive()
                    onActivated: requestDeleteSelectedLayer()
                }

                Shortcut {
                    sequence: "Up"
                    onActivated: selectLayerByOffset(-1)
                }

                Shortcut {
                    sequence: "Down"
                    onActivated: selectLayerByOffset(1)
                }

                Shortcut {
                    sequence: "Ctrl+Up"
                    onActivated: moveSelectedLayerByOffset(-1)
                }

                Shortcut {
                    sequence: "Ctrl+Down"
                    onActivated: moveSelectedLayerByOffset(1)
                }

                Shortcut {
                    sequence: "["
                    onActivated: moveSelectedLayerToExtreme(true)
                }

                Shortcut {
                    sequence: "]"
                    onActivated: moveSelectedLayerToExtreme(false)
                }

                Shortcut {
                    sequence: "Left"
                    onActivated: switchStatusTabByOffset(-1)
                }

                Shortcut {
                    sequence: "Right"
                    onActivated: switchStatusTabByOffset(1)
                }

                Shortcut {
                    sequence: "Tab"
                    enabled: !isAnyInlineEditorActive()
                             && !layersTabButton.activeFocus
                             && !settingsTabButton.activeFocus
                    onActivated: toggleCanvasPreviewSwap()
                }

                Shortcut {
                    sequence: "Ctrl+R"
                    onActivated: setOverlayDisabledFor3DPaint(!overlayDisabledFor3DPaint)
                }

                Shortcut { sequence: "1"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(1) }
                Shortcut { sequence: "2"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(2) }
                Shortcut { sequence: "3"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(3) }
                Shortcut { sequence: "4"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(4) }
                Shortcut { sequence: "5"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(5) }
                Shortcut { sequence: "6"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(6) }
                Shortcut { sequence: "7"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(7) }
                Shortcut { sequence: "8"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(8) }
                Shortcut { sequence: "9"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(9) }
                Shortcut { sequence: "0"; enabled: !isAnyInlineEditorActive(); onActivated: applyLayerOpacityShortcut(0) }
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
                        Layout.preferredHeight: 268
                        color: "#151515"
                        antialiasing: false

                        Item {
                            id: rightPreviewHost
                            anchors.fill: parent
                        }

                        Item {
                            id: rightCanvasHost
                            anchors.fill: parent
                        }

                        Rectangle {
                            id: previewViewport
                            anchors.fill: parent
                            color: "#151515"
                            antialiasing: false
                            property real orbitYaw: editorRoot.defaultPreviewOrbitYaw
                            property real orbitPitch: editorRoot.defaultPreviewOrbitPitch
                            property real panX: editorRoot.defaultPreviewPanX
                            property real panY: editorRoot.defaultPreviewPanY
                            property real cameraDistance: editorRoot.defaultPreviewCameraDistance
                            property point lastMousePos: Qt.point(0, 0)
                            property int dragMode: 0 // 0 none, 1 rotate (RMB), 2 move (MMB)
                            property bool isPainting3D: false
                            property var lastPaintTexPoint: null
                            property string paintLayerKind: "Base"
                            property bool paintForceBaseLayer: false
                            readonly property int maxContinuousPaintJump: 24
                            function applyMaterialFixes(node) {
                                if (!node) {
                                    return
                                }
                                if (node.pickable !== undefined) {
                                    node.pickable = true
                                }
                                var mats = node.materials
                                if (mats && mats.length !== undefined) {
                                    for (var i = 0; i < mats.length; ++i) {
                                        var mat = mats[i]
                                        if (mat && mat.cullMode !== undefined) {
                                            mat.cullMode = Material.BackFaceCulling
                                        }
                                        if (mat && mat.alphaMode !== undefined) {
                                            mat.alphaMode = PrincipledMaterial.Blend
                                        }
                                        if (mat && mat.alphaCutoff !== undefined) {
                                            mat.alphaCutoff = 0.0
                                        }
                                        if (mat && mat.depthDrawMode !== undefined) {
                                            mat.depthDrawMode = Material.OpaquePrePassDepthDraw
                                        }
                                        if (mat && mat.metalness !== undefined) {
                                            mat.metalness = 0.0
                                        }
                                        if (mat && mat.roughness !== undefined) {
                                            mat.roughness = 1.0
                                        }
                                        if (mat && mat.specularAmount !== undefined) {
                                            mat.specularAmount = 0.0
                                        }
                                        if (mat && mat.baseColorMap !== undefined) {
                                            mat.baseColorMap = liveSkinTexture
                                        }
                                        if (mat && mat.diffuseMap !== undefined) {
                                            mat.diffuseMap = liveSkinTexture
                                        }
                                    }
                                }
                                var kids = node.children
                                if (kids && kids.length !== undefined) {
                                    for (var k = 0; k < kids.length; ++k) {
                                        applyMaterialFixes(kids[k])
                                    }
                                }
                            }

                            function toView3DPickPoint(viewX, viewY) {
                                var mapped = mapToItem(previewView3D, viewX, viewY)
                                if (!mapped || !isFinite(mapped.x) || !isFinite(mapped.y)) {
                                    return null
                                }
                                return mapped
                            }

                            function pickTexturePoint(viewX, viewY) {
                                if (!isFinite(viewX) || !isFinite(viewY)) {
                                    return null
                                }
                                var pickPoint = toView3DPickPoint(viewX, viewY)
                                if (!pickPoint) {
                                    return null
                                }
                                var result = previewView3D.pick(pickPoint.x, pickPoint.y)
                                if (!result || !result.objectHit || !result.position || !result.normal) {
                                    return null
                                }
                                var textureWidth = 64
                                var textureHeight = appController.editorPresenter.projectFormat === "64x32" ? 32 : 64
                                var clamp01 = function(value) {
                                    if (!isFinite(value)) {
                                        return 0
                                    }
                                    return Math.max(0.0, Math.min(1.0, value))
                                }

                                var meshName = String(result.objectHit.objectName || "").toLowerCase()
                                var isOverlayMesh = function(name) {
                                    return name.indexOf("hat.") === 0
                                            || name.indexOf("jacket.") === 0
                                            || name.indexOf("sleeve.") !== -1
                                            || name.indexOf("pants.") !== -1
                                }

                                var faceFromNormal = function(normal) {
                                    var ax = Math.abs(normal.x)
                                    var ay = Math.abs(normal.y)
                                    var az = Math.abs(normal.z)
                                    if (ax >= ay && ax >= az) {
                                        return normal.x >= 0 ? "right" : "left"
                                    }
                                    if (ay >= ax && ay >= az) {
                                        return normal.y >= 0 ? "top" : "bottom"
                                    }
                                    return normal.z >= 0 ? "front" : "back"
                                }

                                var atlasForMesh = function(name, texHeight) {
                                    var atlas64 = {
                                        "head.001": {
                                            top:    { x: 8, y: 0, w: 8, h: 8 },
                                            bottom: { x: 16, y: 0, w: 8, h: 8 },
                                            left:   { x: 0, y: 8, w: 8, h: 8 },
                                            front:  { x: 8, y: 8, w: 8, h: 8 },
                                            right:  { x: 16, y: 8, w: 8, h: 8 },
                                            back:   { x: 24, y: 8, w: 8, h: 8 },
                                            layerKind: "Base"
                                        },
                                        "hat.001": {
                                            top:    { x: 40, y: 0, w: 8, h: 8 },
                                            bottom: { x: 48, y: 0, w: 8, h: 8 },
                                            left:   { x: 32, y: 8, w: 8, h: 8 },
                                            front:  { x: 40, y: 8, w: 8, h: 8 },
                                            right:  { x: 48, y: 8, w: 8, h: 8 },
                                            back:   { x: 56, y: 8, w: 8, h: 8 },
                                            layerKind: "Overlay"
                                        },
                                        "body.001": {
                                            top:    { x: 20, y: 16, w: 8, h: 4 },
                                            bottom: { x: 28, y: 16, w: 8, h: 4 },
                                            left:   { x: 16, y: 20, w: 4, h: 12 },
                                            front:  { x: 20, y: 20, w: 8, h: 12 },
                                            right:  { x: 28, y: 20, w: 4, h: 12 },
                                            back:   { x: 32, y: 20, w: 8, h: 12 },
                                            layerKind: "Base"
                                        },
                                        "jacket.001": {
                                            top:    { x: 20, y: 32, w: 8, h: 4 },
                                            bottom: { x: 28, y: 32, w: 8, h: 4 },
                                            left:   { x: 16, y: 36, w: 4, h: 12 },
                                            front:  { x: 20, y: 36, w: 8, h: 12 },
                                            right:  { x: 28, y: 36, w: 4, h: 12 },
                                            back:   { x: 32, y: 36, w: 8, h: 12 },
                                            layerKind: "Overlay"
                                        },
                                        "right_hand.001": {
                                            top:    { x: 44, y: 16, w: 4, h: 4 },
                                            bottom: { x: 48, y: 16, w: 4, h: 4 },
                                            left:   { x: 40, y: 20, w: 4, h: 12 },
                                            front:  { x: 44, y: 20, w: 4, h: 12 },
                                            right:  { x: 48, y: 20, w: 4, h: 12 },
                                            back:   { x: 52, y: 20, w: 4, h: 12 },
                                            layerKind: "Base"
                                        },
                                        "right_sleeve.001": {
                                            top:    { x: 44, y: 32, w: 4, h: 4 },
                                            bottom: { x: 48, y: 32, w: 4, h: 4 },
                                            left:   { x: 40, y: 36, w: 4, h: 12 },
                                            front:  { x: 44, y: 36, w: 4, h: 12 },
                                            right:  { x: 48, y: 36, w: 4, h: 12 },
                                            back:   { x: 52, y: 36, w: 4, h: 12 },
                                            layerKind: "Overlay"
                                        },
                                        "left_hand.001": {
                                            top:    { x: 36, y: 48, w: 4, h: 4 },
                                            bottom: { x: 40, y: 48, w: 4, h: 4 },
                                            left:   { x: 32, y: 52, w: 4, h: 12 },
                                            front:  { x: 36, y: 52, w: 4, h: 12 },
                                            right:  { x: 40, y: 52, w: 4, h: 12 },
                                            back:   { x: 44, y: 52, w: 4, h: 12 },
                                            layerKind: "Base"
                                        },
                                        "left_sleeve.001": {
                                            top:    { x: 52, y: 48, w: 4, h: 4 },
                                            bottom: { x: 56, y: 48, w: 4, h: 4 },
                                            left:   { x: 48, y: 52, w: 4, h: 12 },
                                            front:  { x: 52, y: 52, w: 4, h: 12 },
                                            right:  { x: 56, y: 52, w: 4, h: 12 },
                                            back:   { x: 60, y: 52, w: 4, h: 12 },
                                            layerKind: "Overlay"
                                        },
                                        "right_leg.001": {
                                            top:    { x: 4, y: 16, w: 4, h: 4 },
                                            bottom: { x: 8, y: 16, w: 4, h: 4 },
                                            left:   { x: 0, y: 20, w: 4, h: 12 },
                                            front:  { x: 4, y: 20, w: 4, h: 12 },
                                            right:  { x: 8, y: 20, w: 4, h: 12 },
                                            back:   { x: 12, y: 20, w: 4, h: 12 },
                                            layerKind: "Base"
                                        },
                                        "right_pants.001": {
                                            top:    { x: 4, y: 32, w: 4, h: 4 },
                                            bottom: { x: 8, y: 32, w: 4, h: 4 },
                                            left:   { x: 0, y: 36, w: 4, h: 12 },
                                            front:  { x: 4, y: 36, w: 4, h: 12 },
                                            right:  { x: 8, y: 36, w: 4, h: 12 },
                                            back:   { x: 12, y: 36, w: 4, h: 12 },
                                            layerKind: "Overlay"
                                        },
                                        "left_leg.001": {
                                            top:    { x: 20, y: 48, w: 4, h: 4 },
                                            bottom: { x: 24, y: 48, w: 4, h: 4 },
                                            left:   { x: 16, y: 52, w: 4, h: 12 },
                                            front:  { x: 20, y: 52, w: 4, h: 12 },
                                            right:  { x: 24, y: 52, w: 4, h: 12 },
                                            back:   { x: 28, y: 52, w: 4, h: 12 },
                                            layerKind: "Base"
                                        },
                                        "left_pants.001": {
                                            top:    { x: 4, y: 48, w: 4, h: 4 },
                                            bottom: { x: 8, y: 48, w: 4, h: 4 },
                                            left:   { x: 0, y: 52, w: 4, h: 12 },
                                            front:  { x: 4, y: 52, w: 4, h: 12 },
                                            right:  { x: 8, y: 52, w: 4, h: 12 },
                                            back:   { x: 12, y: 52, w: 4, h: 12 },
                                            layerKind: "Overlay"
                                        }
                                    }
                                    if (texHeight === 32) {
                                        if (name === "left_hand.001") {
                                            return atlas64["right_hand.001"]
                                        }
                                        if (name === "left_leg.001") {
                                            return atlas64["right_leg.001"]
                                        }
                                        if (name === "left_sleeve.001"
                                                || name === "right_sleeve.001"
                                                || name === "left_pants.001"
                                                || name === "right_pants.001"
                                                || name === "jacket.001") {
                                            return null
                                        }
                                    }
                                    return atlas64[name] || null
                                }

                                var atlas = atlasForMesh(meshName, textureHeight)
                                if (!atlas) {
                                    return null
                                }

                                var layerKind = atlas.layerKind
                                if (editorRoot.overlayDisabledFor3DPaint && isOverlayMesh(meshName)) {
                                    return null
                                }
                                if (editorRoot.overlayDisabledFor3DPaint) {
                                    layerKind = "Base"
                                }
                                var face = faceFromNormal(result.normal)
                                var rect = atlas[face]
                                if (!rect) {
                                    return null
                                }

                                var bounds = result.objectHit.bounds
                                if (!bounds || !bounds.minimum || !bounds.maximum) {
                                    return null
                                }
                                var minB = bounds.minimum
                                var maxB = bounds.maximum
                                var sx = Math.max(1e-6, maxB.x - minB.x)
                                var sy = Math.max(1e-6, maxB.y - minB.y)
                                var sz = Math.max(1e-6, maxB.z - minB.z)
                                var nx = clamp01((result.position.x - minB.x) / sx)
                                var ny = clamp01((result.position.y - minB.y) / sy)
                                var nz = clamp01((result.position.z - minB.z) / sz)

                                var fu = 0
                                var fv = 0
                                if (face === "front") {
                                    fu = nx
                                    fv = 1 - ny
                                } else if (face === "back") {
                                    fu = 1 - nx
                                    fv = 1 - ny
                                } else if (face === "right") {
                                    fu = 1 - nz
                                    fv = 1 - ny
                                } else if (face === "left") {
                                    fu = nz
                                    fv = 1 - ny
                                } else if (face === "top") {
                                    fu = nx
                                    fv = nz
                                } else if (face === "bottom") {
                                    fu = nx
                                    fv = 1 - nz
                                }

                                var px = rect.x + Math.round(clamp01(fu) * (rect.w - 1))
                                var py = rect.y + Math.round(clamp01(fv) * (rect.h - 1))
                                px = Math.max(0, Math.min(textureWidth - 1, px))
                                py = Math.max(0, Math.min(textureHeight - 1, py))
                                return { x: px, y: py, layerKind: layerKind }
                            }

                            function beginPaintStrokeFromView(viewX, viewY) {
                                var texPoint = pickTexturePoint(viewX, viewY)
                                if (!texPoint) {
                                    isPainting3D = false
                                    lastPaintTexPoint = null
                                    return false
                                }
                                paintForceBaseLayer = editorRoot.overlayDisabledFor3DPaint
                                paintLayerKind = paintForceBaseLayer ? "Base" : texPoint.layerKind
                                lastPaintTexPoint = texPoint
                                isPainting3D = true
                                applyStrokeForSelectedLayer("begin",
                                                            texPoint.x,
                                                            texPoint.y,
                                                            paintForceBaseLayer,
                                                            paintLayerKind)
                                return true
                            }

                            function continuePaintStrokeFromView(viewX, viewY) {
                                if (!isPainting3D) {
                                    return
                                }
                                var texPoint = pickTexturePoint(viewX, viewY)
                                if (!texPoint) {
                                    return
                                }
                                if (lastPaintTexPoint) {
                                    var dx = Math.abs(texPoint.x - lastPaintTexPoint.x)
                                    var dy = Math.abs(texPoint.y - lastPaintTexPoint.y)
                                    if (dx + dy > maxContinuousPaintJump) {
                                        applyStrokeForSelectedLayer("end",
                                                                    lastPaintTexPoint.x,
                                                                    lastPaintTexPoint.y,
                                                                    paintForceBaseLayer,
                                                                    paintLayerKind)
                                        applyStrokeForSelectedLayer("begin",
                                                                    texPoint.x,
                                                                    texPoint.y,
                                                                    paintForceBaseLayer,
                                                                    paintLayerKind)
                                        lastPaintTexPoint = texPoint
                                        return
                                    }
                                }
                                lastPaintTexPoint = texPoint
                                applyStrokeForSelectedLayer("continue",
                                                            texPoint.x,
                                                            texPoint.y,
                                                            paintForceBaseLayer,
                                                            paintLayerKind)
                            }

                            function endPaintStrokeFromView(viewX, viewY) {
                                if (!isPainting3D) {
                                    return
                                }
                                var texPoint = pickTexturePoint(viewX, viewY)
                                if (!texPoint) {
                                    texPoint = lastPaintTexPoint
                                }
                                if (texPoint) {
                                    applyStrokeForSelectedLayer("end",
                                                                texPoint.x,
                                                                texPoint.y,
                                                                paintForceBaseLayer,
                                                                paintLayerKind)
                                }
                                isPainting3D = false
                                lastPaintTexPoint = null
                            }

                            Texture {
                                id: liveSkinTexture
                                sourceItem: liveSkinImage
                                generateMipmaps: false
                                minFilter: Texture.Nearest
                                magFilter: Texture.Nearest
                                mipFilter: Texture.None
                            }

                            Image {
                                id: liveSkinImage
                                visible: false
                                source: appController.editorPresenter.textureDataUrl
                                asynchronous: false
                                retainWhileLoading: true
                                smooth: false
                                fillMode: Image.Pad
                            }

                            Connections {
                                target: appController.editorPresenter
                                function onTextureChanged() {
                                    previewViewport.applyMaterialFixes(characterPivot)
                                }
                            }

                            View3D {
                                id: previewView3D
                                anchors.fill: parent
                                environment: SceneEnvironment {
                                    backgroundMode: SceneEnvironment.Color
                                    clearColor: "#151515"
                                }

                                PerspectiveCamera {
                                    id: previewCamera
                                    position: Qt.vector3d(0, 42, previewViewport.cameraDistance)
                                    eulerRotation.x: -7
                                    clipNear: 1
                                    clipFar: 1000
                                }

                                DirectionalLight {
                                    eulerRotation: Qt.vector3d(0, 0, 0)
                                    brightness: 0.32
                                    castsShadow: false
                                }

                                DirectionalLight {
                                    eulerRotation: Qt.vector3d(0, 90, 0)
                                    brightness: 0.32
                                    castsShadow: false
                                }

                                DirectionalLight {
                                    eulerRotation: Qt.vector3d(0, 180, 0)
                                    brightness: 0.32
                                    castsShadow: false
                                }

                                DirectionalLight {
                                    eulerRotation: Qt.vector3d(0, -90, 0)
                                    brightness: 0.32
                                    castsShadow: false
                                }

                                DirectionalLight {
                                    eulerRotation: Qt.vector3d(-90, 0, 0)
                                    brightness: 0.28
                                    castsShadow: false
                                }

                                DirectionalLight {
                                    eulerRotation: Qt.vector3d(90, 0, 0)
                                    brightness: 0.28
                                    castsShadow: false
                                }

                                Node {
                                    id: characterPivot
                                    x: previewViewport.panX
                                    y: previewViewport.panY
                                    scale: Qt.vector3d(42, 42, 42)
                                    eulerRotation: Qt.vector3d(previewViewport.orbitPitch, previewViewport.orbitYaw, 0)

                                    RuntimeLoader {
                                        id: characterLoader
                                        source: Qt.resolvedUrl("../../assets/models/rig.glb")
                                        onStatusChanged: {
                                            if (status === RuntimeLoader.Success) {
                                                previewViewport.applyMaterialFixes(characterPivot)
                                            }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                onPressed: function(mouse) {
                                    if (mouse.button === Qt.LeftButton) {
                                        previewViewport.beginPaintStrokeFromView(mouse.x, mouse.y)
                                    } else if (mouse.button === Qt.RightButton) {
                                        previewViewport.isPainting3D = false
                                        previewViewport.dragMode = 1
                                    } else if (mouse.button === Qt.MiddleButton) {
                                        previewViewport.isPainting3D = false
                                        previewViewport.dragMode = 2
                                    } else {
                                        previewViewport.dragMode = 0
                                    }
                                    previewViewport.lastMousePos = Qt.point(mouse.x, mouse.y)
                                }
                                onPositionChanged: function(mouse) {
                                    if (previewViewport.dragMode === 0) {
                                        if (previewViewport.isPainting3D && (mouse.buttons & Qt.LeftButton)) {
                                            previewViewport.continuePaintStrokeFromView(mouse.x, mouse.y)
                                        }
                                        return
                                    }
                                    var dx = mouse.x - previewViewport.lastMousePos.x
                                    var dy = mouse.y - previewViewport.lastMousePos.y
                                    if (previewViewport.dragMode === 1) {
                                        previewViewport.orbitYaw += dx * 0.45
                                        previewViewport.orbitPitch = Math.max(-89, Math.min(89, previewViewport.orbitPitch + dy * 0.35))
                                    } else if (previewViewport.dragMode === 2) {
                                        previewViewport.panX += dx * 0.4
                                        previewViewport.panY -= dy * 0.4
                                    }
                                    previewViewport.lastMousePos = Qt.point(mouse.x, mouse.y)
                                }
                                onReleased: function(mouse) {
                                    if (previewViewport.isPainting3D) {
                                        previewViewport.endPaintStrokeFromView(mouse.x, mouse.y)
                                    }
                                    previewViewport.dragMode = 0
                                }
                                onCanceled: {
                                    previewViewport.endPaintStrokeFromView(Number.NaN, Number.NaN)
                                    previewViewport.dragMode = 0
                                }
                                onWheel: function(wheel) {
                                    var step = wheel.angleDelta.y / 120
                                    if (step === 0) {
                                        return
                                    }
                                    previewViewport.cameraDistance = Math.max(120, Math.min(700, previewViewport.cameraDistance - step * 12))
                                    wheel.accepted = true
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        TabButton {
                            id: layersTabButton
                            Layout.fillWidth: true
                            text: "Layers"
                            active: statusTabIndex === 0
                            previousTabButton: settingsTabButton
                            nextTabButton: settingsTabButton
                            onClicked: statusTabIndex = 0
                        }
                        TabButton {
                            id: settingsTabButton
                            Layout.fillWidth: true
                            text: "Settings"
                            active: statusTabIndex === 1
                            previousTabButton: layersTabButton
                            nextTabButton: layersTabButton
                            onClicked: statusTabIndex = 1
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
                                        required property string layerId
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
                                                        color: "#3B3B3B"
                                                        border.color: "#000000"
                                                        border.width: 1
                                                        antialiasing: false

                                                        Button {
                                                            anchors.fill: parent
                                                            padding: 0
                                                            text: isVisible ? "V" : "-"
                                                            onClicked: toggleLayerVisibility(index)
                                                            background: Rectangle {
                                                                color: "transparent"
                                                                border.width: 0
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
                                                    onClicked: requestDeleteSelectedLayer()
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
                                            layerOpacitySliderActive = pressed
                                            if (!pressed) {
                                                pendingLayerPresentationUpdate = false
                                                layerPresentationUpdateTimer.stop()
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
                                        Layout.preferredWidth: 40
                                        Layout.preferredHeight: 40
                                        iconSource: "qrc:/qt/qml/SkinLab/assets/icons/app/fi-rs-copy-alt.svg"
                                        iconSize: 14
                                        fillColor: "#3B3B3B"
                                        onClicked: duplicateSelectedLayer()
                                    }
                                }
                            }
                        }

                        Rectangle {
                            color: "#2A2A2A"
                            antialiasing: false

                            ScrollView {
                                anchors.fill: parent
                                anchors.margins: 8
                                clip: true

                                ColumnLayout {
                                    width: parent.width
                                    spacing: 8

                                    Text {
                                        text: "Tool: " + appController.editorPresenter.activeTool
                                        color: "#EDEDED"
                                        font.pixelSize: 12
                                        font.bold: true
                                    }

                                    ColumnLayout {
                                        visible: appController.editorPresenter.activeTool === "Brush"
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Text {
                                            visible: !editingBrushTransparencyValue
                                            text: "Transparency: " + (100 - appController.editorPresenter.brushOpacity) + "%"
                                            color: "#D6D6D6"
                                            font.pixelSize: 11

                                            TapHandler {
                                                onTapped: beginBrushTransparencyEdit()
                                            }
                                        }

                                        TextField {
                                            visible: editingBrushTransparencyValue
                                            Layout.preferredWidth: 88
                                            text: brushTransparencyInputText
                                            validator: IntValidator { bottom: 0; top: 100 }
                                            color: "#EDEDED"
                                            selectByMouse: true
                                            horizontalAlignment: Text.AlignHCenter
                                            background: Rectangle {
                                                color: "#3B3B3B"
                                                border.color: "#000000"
                                                border.width: 1
                                                antialiasing: false
                                            }
                                            onVisibleChanged: if (visible) forceActiveFocus()
                                            onAccepted: commitBrushTransparency(text)
                                            onEditingFinished: if (visible) commitBrushTransparency(text)
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Slider {
                                                Layout.fillWidth: true
                                                from: 0
                                                to: 100
                                                stepSize: 1
                                                value: 100 - appController.editorPresenter.brushOpacity
                                                onMoved: {
                                                    appController.editorPresenter.setBrushOpacity(Math.round(100 - value))
                                                    brushTransparencyInputText = String(Math.round(value))
                                                    editingBrushTransparencyValue = false
                                                }
                                            }
                                        }

                                        Text {
                                            visible: !editingToolSizeValue
                                            text: "Size: " + appController.editorPresenter.brushSize
                                            color: "#D6D6D6"
                                            font.pixelSize: 11

                                            TapHandler {
                                                onTapped: beginToolSizeEdit()
                                            }
                                        }

                                        TextField {
                                            visible: editingToolSizeValue
                                            Layout.preferredWidth: 88
                                            text: toolSizeInputText
                                            validator: IntValidator { bottom: 1; top: 256 }
                                            color: "#EDEDED"
                                            selectByMouse: true
                                            horizontalAlignment: Text.AlignHCenter
                                            background: Rectangle {
                                                color: "#3B3B3B"
                                                border.color: "#000000"
                                                border.width: 1
                                                antialiasing: false
                                            }
                                            onVisibleChanged: if (visible) forceActiveFocus()
                                            onAccepted: commitBrushSize(text)
                                            onEditingFinished: if (visible) commitBrushSize(text)
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Slider {
                                                Layout.fillWidth: true
                                                from: 1
                                                to: 256
                                                stepSize: 1
                                                value: appController.editorPresenter.brushSize
                                                onMoved: {
                                                    appController.editorPresenter.setBrushSize(Math.round(value))
                                                    toolSizeInputText = String(Math.round(value))
                                                    editingToolSizeValue = false
                                                }
                                            }
                                        }

                                        Text {
                                            visible: !editingBrushRoundingValue
                                            text: "Rounding: " + appController.editorPresenter.brushRounding + "%"
                                            color: "#D6D6D6"
                                            font.pixelSize: 11

                                            TapHandler {
                                                onTapped: beginBrushRoundingEdit()
                                            }
                                        }

                                        TextField {
                                            visible: editingBrushRoundingValue
                                            Layout.preferredWidth: 88
                                            text: brushRoundingInputText
                                            validator: IntValidator { bottom: 0; top: 100 }
                                            color: "#EDEDED"
                                            selectByMouse: true
                                            horizontalAlignment: Text.AlignHCenter
                                            background: Rectangle {
                                                color: "#3B3B3B"
                                                border.color: "#000000"
                                                border.width: 1
                                                antialiasing: false
                                            }
                                            onVisibleChanged: if (visible) forceActiveFocus()
                                            onAccepted: commitBrushRounding(text)
                                            onEditingFinished: if (visible) commitBrushRounding(text)
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Slider {
                                                Layout.fillWidth: true
                                                from: 0
                                                to: 100
                                                stepSize: 1
                                                value: appController.editorPresenter.brushRounding
                                                onMoved: {
                                                    appController.editorPresenter.setBrushRounding(Math.round(value))
                                                    brushRoundingInputText = String(Math.round(value))
                                                    editingBrushRoundingValue = false
                                                }
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        visible: appController.editorPresenter.activeTool === "Eraser"
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Text {
                                            visible: !editingToolSizeValue
                                            text: "Size: " + appController.editorPresenter.brushSize
                                            color: "#D6D6D6"
                                            font.pixelSize: 11

                                            TapHandler {
                                                onTapped: beginToolSizeEdit()
                                            }
                                        }

                                        TextField {
                                            visible: editingToolSizeValue
                                            Layout.preferredWidth: 88
                                            text: toolSizeInputText
                                            validator: IntValidator { bottom: 1; top: 256 }
                                            color: "#EDEDED"
                                            selectByMouse: true
                                            horizontalAlignment: Text.AlignHCenter
                                            background: Rectangle {
                                                color: "#3B3B3B"
                                                border.color: "#000000"
                                                border.width: 1
                                                antialiasing: false
                                            }
                                            onVisibleChanged: if (visible) forceActiveFocus()
                                            onAccepted: commitBrushSize(text)
                                            onEditingFinished: if (visible) commitBrushSize(text)
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Slider {
                                                Layout.fillWidth: true
                                                from: 1
                                                to: 256
                                                stepSize: 1
                                                value: appController.editorPresenter.brushSize
                                                onMoved: {
                                                    appController.editorPresenter.setBrushSize(Math.round(value))
                                                    toolSizeInputText = String(Math.round(value))
                                                    editingToolSizeValue = false
                                                }
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        visible: appController.editorPresenter.activeTool === "Fill"
                                        Layout.fillWidth: true
                                        spacing: 4

                                        CheckBox {
                                            text: "Contiguous Fill"
                                            checked: appController.editorPresenter.fillContiguous
                                            onToggled: appController.editorPresenter.setFillContiguous(checked)
                                        }
                                    }

                                    ColumnLayout {
                                        visible: appController.editorPresenter.activeTool === "Eyedropper"
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Text {
                                            text: "Picked Color Target"
                                            color: "#D6D6D6"
                                            font.pixelSize: 11
                                        }
                                        ComboBox {
                                            Layout.fillWidth: true
                                            model: ["Active", "Primary", "Secondary"]
                                            currentIndex: eyedropperTarget === "Primary" ? 1 : (eyedropperTarget === "Secondary" ? 2 : 0)
                                            onActivated: eyedropperTarget = currentText
                                        }
                                    }

                                    ColumnLayout {
                                        visible: appController.editorPresenter.activeTool === "Selection"
                                        Layout.fillWidth: true
                                        spacing: 4

                                        CheckBox {
                                            text: "Show Selection Overlay"
                                            checked: showSelectionOverlay
                                            onToggled: showSelectionOverlay = checked
                                        }
                                    }

                                    ColumnLayout {
                                        visible: appController.editorPresenter.activeTool === "Move"
                                        Layout.fillWidth: true
                                        spacing: 4

                                        CheckBox {
                                            text: "Keep Selection After Move"
                                            checked: keepSelectionAfterMove
                                            onToggled: keepSelectionAfterMove = checked
                                        }
                                    }

                                    ColumnLayout {
                                        visible: appController.editorPresenter.activeTool === "Replace Color"
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Text {
                                            visible: !editingToleranceValue
                                            text: "Tolerance: " + appController.editorPresenter.tolerance
                                            color: "#D6D6D6"
                                            font.pixelSize: 11

                                            TapHandler {
                                                onTapped: beginToleranceEdit()
                                            }
                                        }

                                        TextField {
                                            visible: editingToleranceValue
                                            Layout.preferredWidth: 88
                                            text: toleranceInputText
                                            validator: IntValidator { bottom: 0; top: 255 }
                                            color: "#EDEDED"
                                            selectByMouse: true
                                            horizontalAlignment: Text.AlignHCenter
                                            background: Rectangle {
                                                color: "#3B3B3B"
                                                border.color: "#000000"
                                                border.width: 1
                                                antialiasing: false
                                            }
                                            onVisibleChanged: if (visible) forceActiveFocus()
                                            onAccepted: commitTolerance(text)
                                            onEditingFinished: if (visible) commitTolerance(text)
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Slider {
                                                Layout.fillWidth: true
                                                from: 0
                                                to: 255
                                                stepSize: 1
                                                value: appController.editorPresenter.tolerance
                                                onMoved: {
                                                    appController.editorPresenter.setTolerance(Math.round(value))
                                                    toleranceInputText = String(Math.round(value))
                                                    editingToleranceValue = false
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 1
                                        color: "#3B3B3B"
                                        antialiasing: false
                                    }

                                    Text {
                                        text: "Workspace"
                                        color: "#EDEDED"
                                        font.pixelSize: 12
                                        font.bold: true
                                    }

                                    CheckBox {
                                        text: "Show UV Guide"
                                        checked: appController.editorPresenter.showUvGuide
                                        onToggled: appController.editorPresenter.setShowUvGuide(checked)
                                    }
                                    CheckBox {
                                        text: "Show Second Layer"
                                        checked: appController.editorPresenter.overlayLayerVisible
                                        onToggled: appController.editorPresenter.setOverlayLayerVisible(checked)
                                    }
                                    CheckBox {
                                        text: "Hover Pixel Highlight"
                                        checked: editorRoot.hoverPixelHighlightEnabled
                                        onToggled: editorRoot.hoverPixelHighlightEnabled = checked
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
                        }

                    }
                }
            }
        }

    }
}
