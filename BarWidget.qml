import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "rocco.agent-skills"
  implicitWidth: root.vertical ? root.barSize : button.implicitWidth
  implicitHeight: root.vertical ? button.implicitHeight : root.barSize

  property bool popupOpen: false
  property bool checking: false
  property bool updating: false
  property string errorCode: ""
  property int totalCount: 0
  property int updateCount: 0
  property string checkedAt: ""
  property var updatesList: []
  property var allSkillsList: []

  readonly property string helperPath: Quickshell.env("HOME") + "/.config/omarchy/plugins/rocco.agent-skills/bin/skills-helper"
  readonly property string dataPath: Quickshell.env("HOME") + "/.local/state/omarchy/agent-skills-data.json"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function close() { popupOpen = false }

  function triggerCheck() {
    if (checking || updating) return;
    checking = true;
    checkProc.running = true;
  }

  function triggerUpdate() {
    if (updating || checking || errorCode !== "") return;
    updating = true;
    updateProc.running = true;
  }

  Process {
    id: checkProc
    command: [root.helperPath, "check"]
    onExited: {
      root.checking = false;
      readDataProc.running = true;
    }
  }

  Process {
    id: updateProc
    command: [root.helperPath, "update"]
    onExited: {
      root.updating = false;
      readDataProc.running = true;
    }
  }

  Process {
    id: readDataProc
    command: ["cat", root.dataPath]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const d = JSON.parse(this.text);
          root.errorCode = d.error || "";
          root.totalCount = d.total || 0;
          root.updatesList = Array.isArray(d.updates) ? d.updates : [];
          root.allSkillsList = Array.isArray(d.skills) ? d.skills : [];
          root.updateCount = root.updatesList.length;
          root.checkedAt = d.checkedAt || "";
        } catch (e) {}
      }
    }
  }

  Timer {
    interval: 6 * 60 * 60 * 1000
    running: true
    repeat: true
    onTriggered: root.triggerCheck()
  }

  Component.onCompleted: {
    readDataProc.running = true;
    triggerCheck();
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    fixedWidth: root.vertical ? root.barSize : -1
    fixedHeight: root.vertical ? -1 : root.barSize
    active: root.updateCount > 0 || root.errorCode !== ""
    text: "󰆧"
    tooltipText: root.updating
      ? strings.t("tooltip.updating")
      : (root.checking
          ? strings.t("tooltip.checking")
          : (root.errorCode !== ""
              ? strings.t("tooltip.error")
              : (root.updateCount > 0
                  ? strings.tn("tooltip.updates", root.updateCount).arg(Commons.I18n.formatNumber(root.updateCount))
                  : strings.t("tooltip.ok"))))

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.triggerCheck();
      } else {
        root.popupOpen = !root.popupOpen;
      }
    }

    Rectangle {
      id: statusDot
      visible: root.updateCount > 0 || root.errorCode !== "" || root.checking || root.updating
      width: 6
      height: 6
      radius: 3
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.topMargin: root.vertical ? 5 : 4
      anchors.rightMargin: root.vertical ? 6 : 4
      color: (root.checking || root.updating) ? (root.bar ? root.bar.barForeground : Commons.Color.foreground) : Commons.Color.urgent

      SequentialAnimation on opacity {
        running: root.checking || root.updating
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 0.25; duration: Style.duration(450) }
        NumberAnimation { from: 0.25; to: 1.0; duration: Style.duration(450) }
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)

      Row {
        width: parent.width
        spacing: Style.space(8)

        Text {
          textFormat: Text.PlainText
          text: strings.t("title")
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        Text {
          textFormat: Text.PlainText
          visible: root.checkedAt !== "" && root.errorCode === ""
          text: strings.t("checked.at").arg(root.checkedAt)
          color: Commons.Color.popups.text
          opacity: 0.55
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: root.updating
          ? strings.t("status.updating")
          : (root.checking
              ? strings.t("status.checking")
              : (root.errorCode === "missing_skills"
                  ? strings.t("status.error.skills")
                  : (root.errorCode === "missing_jq"
                      ? strings.t("status.error.jq")
                      : (root.updateCount > 0
                          ? strings.tn("status.updates", root.updateCount)
                              .arg(Commons.I18n.formatNumber(root.updateCount))
                              .arg(Commons.I18n.formatNumber(root.totalCount))
                          : strings.tn("status.ok", root.totalCount).arg(Commons.I18n.formatNumber(root.totalCount))))))
        color: (root.updateCount > 0 || root.errorCode !== "") ? Commons.Color.urgent : Commons.Color.popups.text
        opacity: (root.updateCount > 0 || root.errorCode !== "") ? 1.0 : 0.85
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        wrapMode: Text.WordWrap
      }

      Flickable {
        width: parent.width
        height: Math.min(listCol.implicitHeight, Style.space(220))
        contentHeight: listCol.implicitHeight
        clip: true
        visible: root.errorCode === "" && (root.updateCount > 0 ? root.updatesList.length : root.allSkillsList.length) > 0

        Column {
          id: listCol
          width: parent.width
          spacing: Style.space(4)

          Repeater {
            model: root.updateCount > 0 ? root.updatesList : root.allSkillsList
            delegate: Row {
              width: listCol.width
              spacing: Style.space(6)

              Text {
                textFormat: Text.PlainText
                text: root.updateCount > 0 ? "• " + modelData.name : "✓ " + modelData.name
                color: Commons.Color.popups.text
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
                font.bold: root.updateCount > 0
                elide: Text.ElideRight
                width: parent.width * 0.52
              }

              Text {
                textFormat: Text.PlainText
                text: modelData.source || ""
                color: Commons.Color.popups.text
                opacity: 0.55
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
                elide: Text.ElideRight
                width: parent.width * 0.45
              }
            }
          }
        }
      }

      Row {
        width: parent.width
        spacing: Style.space(8)

        Button {
          text: strings.t("btn.check")
          enabled: !root.checking && !root.updating
          onClicked: root.triggerCheck()
        }

        Button {
          text: root.updating ? strings.t("btn.updating") : strings.t("btn.update")
          enabled: !root.checking && !root.updating && root.errorCode === ""
          onClicked: root.triggerUpdate()
        }
      }
    }
  }
}
