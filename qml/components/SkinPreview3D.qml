import QtQuick
import QtQuick.Controls
import QtQuick3D
import QtQuick3D.AssetUtils

Rectangle {
    id: root
    color: "#151515"
    antialiasing: false

    property string textureSource: ""
    property string projectFormat: "64x64"

    readonly property real defaultOrbitYaw: 0
    readonly property real defaultOrbitPitch: 0
    readonly property real defaultPanX: 0
    readonly property real defaultPanY: -42
    readonly property real defaultCameraDistance: 160

    property real orbitYaw: defaultOrbitYaw
    property real orbitPitch: defaultOrbitPitch
    property real panX: defaultPanX
    property real panY: defaultPanY
    property real cameraDistance: defaultCameraDistance
    property point lastMousePos: Qt.point(0, 0)
    property int dragMode: 0 // 0 none, 1 rotate, 2 pan

    function resetCameraView() {
        orbitYaw = defaultOrbitYaw
        orbitPitch = defaultOrbitPitch
        panX = defaultPanX
        panY = defaultPanY
        cameraDistance = defaultCameraDistance
        dragMode = 0
    }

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
        source: root.textureSource
        asynchronous: false
        retainWhileLoading: true
        smooth: false
        fillMode: Image.Pad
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
            position: Qt.vector3d(0, 42, root.cameraDistance)
            eulerRotation.x: -7
            clipNear: 1
            clipFar: 1000
        }

        DirectionalLight { eulerRotation: Qt.vector3d(0, 0, 0); brightness: 0.32; castsShadow: false }
        DirectionalLight { eulerRotation: Qt.vector3d(0, 90, 0); brightness: 0.32; castsShadow: false }
        DirectionalLight { eulerRotation: Qt.vector3d(0, 180, 0); brightness: 0.32; castsShadow: false }
        DirectionalLight { eulerRotation: Qt.vector3d(0, -90, 0); brightness: 0.32; castsShadow: false }
        DirectionalLight { eulerRotation: Qt.vector3d(-90, 0, 0); brightness: 0.28; castsShadow: false }
        DirectionalLight { eulerRotation: Qt.vector3d(90, 0, 0); brightness: 0.28; castsShadow: false }

        Node {
            id: characterPivot
            x: root.panX
            y: root.panY
            scale: Qt.vector3d(42, 42, 42)
            eulerRotation: Qt.vector3d(root.orbitPitch, root.orbitYaw, 0)

            RuntimeLoader {
                id: characterLoader
                source: Qt.resolvedUrl("../../assets/models/rig.glb")
                onStatusChanged: {
                    if (status === RuntimeLoader.Success) {
                        root.applyMaterialFixes(characterPivot)
                    }
                }
            }
        }
    }

    onTextureSourceChanged: applyMaterialFixes(characterPivot)
    onVisibleChanged: if (visible) resetCameraView()
    Component.onCompleted: resetCameraView()

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: function(mouse) {
            if (mouse.button === Qt.LeftButton || mouse.button === Qt.RightButton) {
                root.dragMode = 1
            } else if (mouse.button === Qt.MiddleButton) {
                root.dragMode = 2
            } else {
                root.dragMode = 0
            }
            root.lastMousePos = Qt.point(mouse.x, mouse.y)
        }
        onPositionChanged: function(mouse) {
            if (root.dragMode === 0) {
                return
            }
            var dx = mouse.x - root.lastMousePos.x
            var dy = mouse.y - root.lastMousePos.y
            if (root.dragMode === 1) {
                root.orbitYaw += dx * 0.45
                root.orbitPitch = Math.max(-89, Math.min(89, root.orbitPitch + dy * 0.35))
            } else if (root.dragMode === 2) {
                root.panX += dx * 0.4
                root.panY -= dy * 0.4
            }
            root.lastMousePos = Qt.point(mouse.x, mouse.y)
        }
        onReleased: root.dragMode = 0
        onCanceled: root.dragMode = 0
        onWheel: function(wheel) {
            var step = wheel.angleDelta.y / 120
            if (step === 0) {
                return
            }
            root.cameraDistance = Math.max(120, Math.min(700, root.cameraDistance - step * 12))
            wheel.accepted = true
        }
    }
}
