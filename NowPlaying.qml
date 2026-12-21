pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris
import qs.Common
import qs.Services
import qs.Widgets
import qs.DCommon.Widgets
import qs.Modules.Plugins

// A desktop media card. It reads DMS's own MPRIS controller, so it adds no polling:
// the seekbar is DMS's DSeekbar and nothing animates while the card is hidden or paused.
DesktopPluginComponent {
    id: root

    minWidth: 300
    minHeight: 140
    implicitWidth: 380
    implicitHeight: 170

    readonly property real backdrop: (pluginData.backdrop ?? 45) / 100
    readonly property real cardOpacity: (pluginData.cardOpacity ?? 80) / 100
    readonly property bool hideWhenIdle: pluginData.hideWhenIdle ?? true
    readonly property bool showTimes: pluginData.showTimes ?? true
    readonly property bool scrollVolume: pluginData.scrollVolume ?? true

    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property bool hasMedia: !!player && !MprisController.isIdle(player)
    readonly property bool playing: player?.playbackState === MprisPlaybackState.Playing
    readonly property real trackLength: MprisController.activePlayerStableLength
    readonly property bool visibleNow: visible && (Window.window?.visible ?? false)
    readonly property bool motionOk: !SettingsData.reduceMotion && Theme.currentAnimationSpeed !== SettingsData.AnimationSpeed.None

    // Fade out a moment after the player goes idle, so track changes do not flicker the card.
    property bool hidden: false
    readonly property bool wantsHidden: hideWhenIdle && !hasMedia
    onWantsHiddenChanged: wantsHidden ? hideDelay.restart() : (hideDelay.stop(), hidden = false)
    Component.onCompleted: hidden = wantsHidden
    Timer { id: hideDelay; interval: 650; onTriggered: root.hidden = root.wantsHidden }

    opacity: hidden ? 0 : 1
    visible: opacity > 0
    Behavior on opacity { enabled: root.motionOk; NumberAnimation { duration: Theme.mediumDuration; easing.type: Easing.OutCubic } }

    function fmt(sec) {
        const t = Math.floor(Number(sec));
        if (!isFinite(t) || t <= 0) return "0:00";
        const h = Math.floor(t / 3600), m = Math.floor((t % 3600) / 60), s = t % 60;
        return (h ? h + ":" + (m < 10 ? "0" : "") : "") + m + ":" + (s < 10 ? "0" : "") + s;
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: Theme.withAlpha(Theme.hostSurface, root.cardOpacity)
        border.width: 1
        border.color: Theme.withAlpha(Theme.outline, 0.25)
        clip: true

        MediaArtBackdrop {
            anchors.fill: parent
            radius: card.radius
            activePlayer: root.player
            artOpacity: root.backdrop
            visible: root.backdrop > 0 && root.hasMedia
        }

        // Scroll over the card to change the player's volume: 5% per wheel notch (120 units).
        // Touchpads send many small deltas, and sideways scrolling sends none vertically,
        // so the distance is added up instead of counting events.
        WheelHandler {
            property real travelled: 0
            enabled: root.scrollVolume && !!root.player?.volumeSupported
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                travelled += event.angleDelta.y;
                const notches = Math.trunc(travelled / 120);
                if (!notches) return;
                travelled -= notches * 120;
                root.player.volume = Math.max(0, Math.min(1, root.player.volume + notches * 0.05));
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: !root.hasMedia
            text: "Nothing playing"
            color: Theme.surfaceVariantText
            font.pixelSize: Theme.fontSizeSmall
        }

        Row {
            id: content
            anchors.fill: parent
            anchors.margins: Theme.spacingM
            spacing: Theme.spacingM
            visible: root.hasMedia

            MediaArtwork {
                id: cover
                // The cover gives way so that all five transport buttons stay inside the card.
                width: Math.max(64, Math.min(content.height, content.width * 0.42, content.width - content.spacing - controls.implicitWidth))
                height: width
                anchors.verticalCenter: parent.verticalCenter
                cornerRadius: Theme.cornerRadiusS
                artUrl: TrackArtService.resolvedArtUrl
                opacity: root.playing ? 1 : 0.7
                Behavior on opacity { enabled: root.motionOk; NumberAnimation { duration: Theme.shortDuration } }
            }

            Column {
                id: info
                width: content.width - cover.width - content.spacing
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingXS

                // Long titles scroll twice when a track starts or the card is hovered,
                // then rest: a desktop widget behind windows would otherwise keep the
                // shell redrawing every frame for as long as the music plays.
                Item {
                    id: titleBox
                    width: parent.width
                    height: titleText.implicitHeight
                    clip: true
                    readonly property bool overflow: titleText.implicitWidth > width
                    readonly property bool canScroll: overflow && root.playing && root.visibleNow && root.motionOk
                    onCanScrollChanged: kick()
                    function kick() { if (canScroll) scroll.restart(); else scroll.stop(); }
                    HoverHandler { onHoveredChanged: if (hovered && !scroll.running) titleBox.kick() }
                    StyledText {
                        id: titleText
                        text: MprisController.stableTitle || "Unknown track"
                        font.pixelSize: Theme.fontSizeLarge
                        font.weight: Font.Bold
                        color: Theme.surfaceText
                        x: 0
                        // A new track starts from the beginning of its own title.
                        onTextChanged: { x = 0; titleBox.kick(); }
                        SequentialAnimation on x {
                            id: scroll
                            running: false
                            loops: 2
                            PauseAnimation { duration: 2500 }
                            NumberAnimation { to: titleBox.width - titleText.implicitWidth - 8; duration: Math.max(1500, (titleText.implicitWidth - titleBox.width) * 28); easing.type: Easing.InOutSine }
                            PauseAnimation { duration: 1500 }
                            NumberAnimation { to: 0; duration: 700; easing.type: Easing.InOutSine }
                            onRunningChanged: if (!running) titleText.x = 0
                        }
                    }
                }

                StyledText {
                    width: parent.width
                    text: MprisController.stableArtist || (root.player?.identity ?? "")
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Row {
                    id: controls
                    spacing: Theme.spacingXS
                    topPadding: Theme.spacingXS

                    DIconButton {
                        iconName: "shuffle"
                        visible: !!root.player?.shuffleSupported
                        iconColor: root.player?.shuffle ? Theme.primary : Theme.surfaceVariantText
                        Accessible.name: "Shuffle"
                        onClicked: root.player.shuffle = !root.player.shuffle
                    }
                    DIconButton {
                        iconName: "skip_previous"
                        iconColor: Theme.primary
                        enabled: !!root.player?.canGoPrevious || (!!root.player?.canSeek && root.player.position > 8)
                        Accessible.name: "Previous"
                        onClicked: MprisController.previousOrRewind()
                    }
                    DIconButton {
                        variant: "filled"
                        iconName: root.playing ? "pause" : "play_arrow"
                        enabled: !!root.player?.canTogglePlaying
                        Accessible.name: root.playing ? "Pause" : "Play"
                        onClicked: root.player.togglePlaying()
                    }
                    DIconButton {
                        iconName: "skip_next"
                        iconColor: Theme.primary
                        enabled: !!root.player?.canGoNext
                        Accessible.name: "Next"
                        onClicked: MprisController.next()
                    }
                    DIconButton {
                        visible: !!root.player?.loopSupported
                        iconName: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                        iconColor: root.player?.loopState && root.player.loopState !== MprisLoopState.None ? Theme.primary : Theme.surfaceVariantText
                        Accessible.name: "Repeat"
                        onClicked: root.player.loopState = root.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                                : root.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                    }
                }

                DSeekbar {
                    id: seek
                    width: parent.width
                    height: 20
                    activePlayer: root.player
                    stableLength: root.trackLength
                    visible: root.trackLength > 0
                }

                Item {
                    width: parent.width
                    height: elapsed.implicitHeight
                    visible: seek.visible && root.showTimes
                    StyledText {
                        id: elapsed
                        anchors.left: parent.left
                        text: root.fmt(seek.value * root.trackLength)
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: { "tnum": 1 }
                        color: Theme.surfaceVariantText
                    }
                    StyledText {
                        anchors.right: parent.right
                        text: root.fmt(root.trackLength)
                        font.pixelSize: Theme.fontSizeSmall
                        font.features: { "tnum": 1 }
                        color: Theme.surfaceVariantText
                    }
                }
            }
        }
    }
}
