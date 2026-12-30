// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: MIT
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami

Kirigami.ApplicationWindow {
    id: root
    title: "Quad-DAC & Hardware"
    width: 360
    height: 720
    visible: true

    readonly property var st: dapBackend.state
    readonly property var dac: st.dac ? st.dac : ({})
    readonly property var pwr: st.power ? st.power : ({})
    readonly property var batt: pwr.battery ? pwr.battery : ({})
    readonly property var usb: pwr.usb ? pwr.usb : ({})
    readonly property var qi: pwr.qi ? pwr.qi : ({})
    readonly property var cfg: st.config ? st.config : ({})

    property bool expertExpanded: false
    property string confirmTitle: ""
    property string confirmBody: ""
    property string confirmButtonText: "Bestätigen"
    property var confirmAction: null

    function askConfirm(titleText, bodyText, btnText, fn) {
        root.confirmTitle = titleText
        root.confirmBody = bodyText
        root.confirmButtonText = btnText
        root.confirmAction = fn
        confirmDialog.open()
    }

    readonly property var filterChoices: [
        { idx: 0, title: "0 · Linear Phase Fast Roll-Off", desc: "Maximal präzise Impulstreue & Kanaltrennung" },
        { idx: 1, title: "1 · Linear Phase Slow Roll-Off", desc: "Sanfter Hochton-Abfall, geringes Nachschwingen" },
        { idx: 2, title: "2 · Minimum Phase Fast Roll-Off", desc: "Kein Vor-Einschwingen (Pre-Ringing), direkter Attack" },
        { idx: 3, title: "3 · Minimum Phase Slow Roll-Off", desc: "Organischer, weicher Klang ohne Pre-Ringing" },
        { idx: 4, title: "4 · Apodizing Fast Roll-Off 1", desc: "Unterdrückt Mastering-Filterartefakte (Variante 1)" },
        { idx: 5, title: "5 · Apodizing Fast Roll-Off 2 (Referenz)", desc: "Neutraler ESS-/LG-Referenzstandard ohne Verfärbung" },
        { idx: 6, title: "6 · Hybrid Fast Roll-Off", desc: "Kombination aus schnellem Attack & steiler Sperrdämpfung" },
        { idx: 7, title: "7 · Brick Wall", desc: "Maximale Nyquist-Sperrdämpfung ab 20 kHz" }
    ]

    readonly property var regdomChoices: [
        { code: "AUTO", label: "AUTO (Automatisch aus Zeitzone)" },
        { code: "DE", label: "DE · Deutschland (ETSI 5 GHz)" },
        { code: "AT", label: "AT · Österreich (ETSI 5 GHz)" },
        { code: "CH", label: "CH · Schweiz (ETSI 5 GHz)" },
        { code: "NL", label: "NL · Niederlande" },
        { code: "FR", label: "FR · Frankreich" },
        { code: "IT", label: "IT · Italien" },
        { code: "ES", label: "ES · Spanien" },
        { code: "PL", label: "PL · Polen" },
        { code: "SE", label: "SE · Schweden" },
        { code: "NO", label: "NO · Norwegen" },
        { code: "DK", label: "DK · Dänemark" },
        { code: "FI", label: "FI · Finnland" },
        { code: "GB", label: "GB · Großbritannien" },
        { code: "US", label: "US · USA (FCC 5 GHz)" },
        { code: "CA", label: "CA · Kanada" },
        { code: "JP", label: "JP · Japan" },
        { code: "KR", label: "KR · Südkorea" },
        { code: "AU", label: "AU · Australien" }
    ]

    function currentFilterTitle() {
        var idx = (dac.filter_index !== undefined && dac.filter_index >= 0 && dac.filter_index < filterChoices.length)
            ? dac.filter_index : 5
        return filterChoices[idx].title
    }

    function currentRegdomTitle() {
        var c = cfg.wifi_regdom_cfg || "AUTO"
        for (var i = 0; i < regdomChoices.length; i++) {
            if (regdomChoices[i].code === c)
                return regdomChoices[i].label
        }
        return c + " (Benutzerdefiniert)"
    }

    Connections {
        target: dapBackend
        function onToastMessage(msg) {
            root.showPassiveNotification(msg, "short")
        }
    }

    // Zero background CPU / zero s2idle wakeups when minimized or screen blanked.
    Timer {
        interval: 2000
        repeat: true
        running: Qt.application.state === Qt.ApplicationActive && !dapBackend.busy
        onTriggered: dapBackend.refresh()
    }

    component SectionCard : Controls.Pane {
        property string heading: ""
        property string subtitle: ""
        default property alias body: innerCol.data

        Layout.fillWidth: true
        padding: Kirigami.Units.largeSpacing * 1.15
        background: Rectangle {
            radius: Kirigami.Units.largeSpacing
            color: Kirigami.Theme.alternateBackgroundColor
            border.width: 1
            border.color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.14)
        }
        contentItem: ColumnLayout {
            id: innerCol
            spacing: Kirigami.Units.mediumSpacing

            Controls.Label {
                visible: heading.length > 0
                text: heading
                font.bold: true
                font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.08
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }

            Controls.Label {
                visible: subtitle.length > 0
                text: subtitle
                opacity: 0.74
                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }
        }
    }

    // In-window touch selector sheet for Digital Oversampling Filter (avoids Wayland xdg_popup bugs)
    Controls.Dialog {
        id: filterDialog
        parent: root.contentItem
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        width: Math.min(root.width - Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 21)
        height: Math.min(root.height - Kirigami.Units.largeSpacing * 4, Kirigami.Units.gridUnit * 27)
        modal: true
        focus: true
        title: "Digitales Oversampling-Filter"
        standardButtons: Controls.Dialog.Cancel

        contentItem: Controls.ScrollView {
            clip: true
            ColumnLayout {
                width: filterDialog.availableWidth
                spacing: Kirigami.Units.smallSpacing

                Repeater {
                    model: root.filterChoices
                    delegate: Controls.ItemDelegate {
                        required property var modelData
                        Layout.fillWidth: true
                        highlighted: dac.filter_index === modelData.idx
                        onClicked: {
                            filterDialog.close()
                            dapBackend.setDacFilter(modelData.idx)
                        }
                        contentItem: ColumnLayout {
                            spacing: 2
                            RowLayout {
                                Layout.fillWidth: true
                                Controls.Label {
                                    text: modelData.title
                                    font.bold: dac.filter_index === modelData.idx
                                    Layout.fillWidth: true
                                    wrapMode: Text.WordWrap
                                }
                                Controls.Label {
                                    visible: dac.filter_index === modelData.idx
                                    text: "✓"
                                    font.bold: true
                                    color: Kirigami.Theme.highlightColor
                                }
                            }
                            Controls.Label {
                                text: modelData.desc
                                opacity: 0.7
                                font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }
        }
    }

    // In-window touch selector sheet for 5 GHz Wi-Fi Regulatory Domain
    Controls.Dialog {
        id: regdomDialog
        parent: root.contentItem
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        width: Math.min(root.width - Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 21)
        height: Math.min(root.height - Kirigami.Units.largeSpacing * 4, Kirigami.Units.gridUnit * 25)
        modal: true
        focus: true
        title: "5-GHz-WLAN-Ländercode"
        standardButtons: Controls.Dialog.Cancel

        contentItem: Controls.ScrollView {
            clip: true
            ColumnLayout {
                width: regdomDialog.availableWidth
                spacing: 2

                Repeater {
                    model: root.regdomChoices
                    delegate: Controls.ItemDelegate {
                        required property var modelData
                        Layout.fillWidth: true
                        highlighted: (cfg.wifi_regdom_cfg || "AUTO") === modelData.code
                        onClicked: {
                            regdomDialog.close()
                            dapBackend.setRegdom(modelData.code)
                        }
                        contentItem: RowLayout {
                            Controls.Label {
                                text: modelData.label
                                font.bold: (cfg.wifi_regdom_cfg || "AUTO") === modelData.code
                                Layout.fillWidth: true
                                wrapMode: Text.WordWrap
                            }
                            Controls.Label {
                                visible: (cfg.wifi_regdom_cfg || "AUTO") === modelData.code
                                text: "✓"
                                font.bold: true
                                color: Kirigami.Theme.highlightColor
                            }
                        }
                    }
                }
            }
        }
    }

    // Safety Confirmation Dialog for high-impact / dangerous settings
    Controls.Dialog {
        id: confirmDialog
        parent: root.contentItem
        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        width: Math.min(root.width - Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 20)
        modal: true
        focus: true
        title: root.confirmTitle

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.largeSpacing

            Controls.Label {
                text: root.confirmBody
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Kirigami.Units.mediumSpacing

                Controls.Button {
                    Layout.fillWidth: true
                    text: "Abbrechen"
                    onClicked: confirmDialog.close()
                }
                Controls.Button {
                    Layout.fillWidth: true
                    highlighted: true
                    text: root.confirmButtonText
                    onClicked: {
                        var fn = root.confirmAction
                        root.confirmAction = null
                        confirmDialog.close()
                        if (fn)
                            fn()
                    }
                }
            }
        }
    }

    pageStack.initialPage: Kirigami.ScrollablePage {
        title: "Quad-DAC & Hardware"

        actions: [
            Kirigami.Action {
                icon.name: "view-refresh"
                text: "Aktualisieren"
                enabled: !dapBackend.busy
                onTriggered: dapBackend.refresh()
            }
        ]

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.largeSpacing

            // 1. Live ESS SABRE ES9218P Quad-DAC Telemetry Hero Card
            SectionCard {
                heading: "ESS SABRE ES9218P Quad-DAC"
                subtitle: (dac.mode_label === "HiFi" && dac.dpll_locked)
                    ? "Quad-DAC aktiv · 32-Bit HyperStream II"
                    : (dac.impedance_ohms > 0
                        ? ("Kopfhörer verbunden (" + dac.impedance_ohms + " Ω) · Stromspar-Bypass bis Wiedergabe")
                        : ("Modus: " + (dac.mode_label || "Standby") + " (Kopfhörer einstecken für HiFi)"))

                GridLayout {
                    columns: 2
                    columnSpacing: Kirigami.Units.largeSpacing
                    rowSpacing: Kirigami.Units.smallSpacing
                    Layout.fillWidth: true

                    Controls.Label { text: "Impedanz:"; opacity: 0.75 }
                    Controls.Label {
                        text: (dac.impedance_ohms > 0 ? (dac.impedance_ohms + " Ω") : "Kein Kopfhörer")
                        font.bold: true
                    }

                    Controls.Label { text: "Ausgangsstufe:"; opacity: 0.75 }
                    Controls.Label {
                        text: (dac.gain_label || "Auto") + " (" + (dac.analog_db !== undefined ? dac.analog_db : 0) + " dB AVC)"
                        font.bold: true
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }

                    Controls.Label { text: "Samplerate / DPLL:"; opacity: 0.75 }
                    Controls.Label {
                        text: (dac.rate_khz > 0 ? (dac.rate_khz + " kHz") : "Idle") +
                              (dac.dpll_locked ? (" · Locked (BW " + (dac.dpll_bw || 2) + ")") : " · Standby")
                        font.bold: true
                    }

                    Controls.Label { text: "Master-Clock:"; opacity: 0.75 }
                    Controls.Label {
                        text: dac.clk_gear_label || "Full 45.1584 MHz (M/1)"
                        font.bold: true
                    }
                }
            }

            // 2. Everyday Safe Sound & Gain Controls
            SectionCard {
                heading: "Klang & Kopfhörerstufe"
                subtitle: "Digitalfilter und Ausgangspegel des ES9218P umschalten."

                Controls.Label {
                    text: "Digitales Oversampling-Filter"
                    font.bold: true
                }

                Controls.Button {
                    Layout.fillWidth: true
                    enabled: !dapBackend.busy
                    onClicked: filterDialog.open()
                    contentItem: RowLayout {
                        spacing: Kirigami.Units.smallSpacing
                        Controls.Label {
                            text: root.currentFilterTitle()
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        Controls.Label {
                            text: "▾"
                            font.bold: true
                        }
                    }
                }

                Controls.Label {
                    text: "Kopfhörer-Verstärkerstufe (Gain)"
                    font.bold: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Controls.Button {
                        Layout.fillWidth: true
                        text: "Auto (Ω)"
                        checkable: true
                        checked: dac.gain_index === 0
                        enabled: !dapBackend.busy
                        onClicked: dapBackend.setDacGain(0)
                    }
                    Controls.Button {
                        Layout.fillWidth: true
                        text: "1 Vrms"
                        checkable: true
                        checked: dac.gain_index === 1
                        enabled: !dapBackend.busy
                        onClicked: dapBackend.setDacGain(1)
                    }
                    Controls.Button {
                        Layout.fillWidth: true
                        text: "2 Vrms Hi-Z"
                        checkable: true
                        checked: dac.gain_index === 2
                        enabled: !dapBackend.busy
                        onClicked: {
                            if (dac.gain_index === 2)
                                return
                            root.askConfirm(
                                "2,0 Vrms Studio-Stufe erzwingen?",
                                "Achtung (Gehörschutz): Erzwingt dauerhaft die volle 2,0-Vrms-Verstärkerstufe (+14 dB gegenüber dem In-Ear-Modus), auch wenn empfindliche Kopfhörer unter 60 Ω eingesteckt werden.\n\nIm Modus 'Auto (Ω)' schaltet das V30 ab 60 Ω bereits automatisch auf 2,0 Vrms.",
                                "2,0 Vrms aktivieren",
                                function() { dapBackend.setDacGain(2) }
                            )
                        }
                    }
                }
            }

            // 3. Battery, USB Power-Path Bypass & IDTP9223 Qi Wireless Charging
            SectionCard {
                heading: "Akku & Ladeschutz"
                subtitle: (batt.capacity !== undefined ? batt.capacity : 0) + "% · " +
                          (batt.status || "Unknown") + " · " +
                          (batt.voltage_v || 0) + " V · " +
                          (batt.current_ma || 0) + " mA · " +
                          (batt.temp_c || 0) + " °C"

                Controls.Label {
                    text: "USB-C: " + (usb.online ? ("Verbunden (" + usb.behaviour + ")") : "Getrennt") +
                          "   |   Qi-Wireless: " + (qi.status === "Charging" ? "Lädt aktiv" : (qi.online ? "Auf Qi-Pad" : (qi.present ? "Bereit (polling-frei)" : "Inaktiv")))
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: ["80", "85", "90", "100"]
                        delegate: Controls.Button {
                            required property string modelData
                            Layout.fillWidth: true
                            text: modelData + "%"
                            checkable: true
                            checked: !cfg.bypass_force && String(cfg.charge_stop_pct) === modelData
                            enabled: !dapBackend.busy
                            onClicked: dapBackend.setChargeLimit(modelData)
                        }
                    }
                }

                Controls.Button {
                    Layout.fillWidth: true
                    text: cfg.bypass_force ? "USB-Netzteil-Bypass aktiv (Akku ~0 mA)" : "Stationären USB-Bypass aktivieren"
                    checkable: true
                    checked: cfg.bypass_force === true
                    enabled: !dapBackend.busy
                    onClicked: dapBackend.setChargeLimit(cfg.bypass_force ? String(cfg.charge_stop_pct || 80) : "bypass")
                }
            }

            // 4. Everyday Comfort: Lockscreen & Volume Steps
            SectionCard {
                heading: "Sperrbildschirm & Lautstärke"
                subtitle: "Entsperrmodus und Schrittweite der Hardware-Lautstärketasten."

                Controls.Label {
                    text: "Sperrbildschirm-Modus"
                    font.bold: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Controls.Button {
                        Layout.fillWidth: true
                        text: "Nur Wischgeste"
                        checkable: true
                        checked: cfg.lock_mode === "swipe"
                        enabled: !dapBackend.busy
                        onClicked: dapBackend.setLockMode("swipe")
                    }
                    Controls.Button {
                        Layout.fillWidth: true
                        text: "PIN / Passwort"
                        checkable: true
                        checked: cfg.lock_mode === "pin"
                        enabled: !dapBackend.busy
                        onClicked: dapBackend.setLockMode("pin")
                    }
                }

                Controls.Label {
                    text: "Lautstärketasten-Schrittweite"
                    font.bold: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: [2, 4, 5]
                        delegate: Controls.Button {
                            required property int modelData
                            Layout.fillWidth: true
                            text: modelData + "%"
                            checkable: true
                            checked: cfg.volume_step_pct === modelData
                            enabled: !dapBackend.busy
                            onClicked: dapBackend.setVolumeStep(modelData)
                        }
                    }
                }
            }

            // 5. Gated Expert & System Hardware Section (collapsed behind explicit warning!)
            SectionCard {
                heading: "Erweiterte System- & Experten-Optionen"
                subtitle: "Vorsicht: Greift direkt in DAC-Taktregister, Mobilfunk-Dienste, 5-GHz-Regulierung und das Boot-Device-Tree ein. Die Standardwerte sind bereits optimal abgestimmt."

                Controls.Button {
                    Layout.fillWidth: true
                    text: root.expertExpanded
                        ? "Experten-Optionen ausblenden ▲"
                        : "⚠ Experten-Optionen anzeigen ▼"
                    onClicked: root.expertExpanded = !root.expertExpanded
                }

                ColumnLayout {
                    visible: root.expertExpanded
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.mediumSpacing

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
                    }

                    Controls.Label {
                        text: "DAC-Silizium-Register (Referenz: alle drei aktiv)"
                        font.bold: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Controls.Label {
                            text: "Voller 45,1584 MHz Quarz-Takt (M/1)"
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }
                        Controls.Switch {
                            checked: dac.clk_gear_index === 1
                            enabled: !dapBackend.busy
                            onClicked: dapBackend.setClockGearM1(checked)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Controls.Label {
                            text: "High-Q Class-AB Verstärker-Ruhestrom"
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }
                        Controls.Switch {
                            checked: dac.hpa_hiq === true
                            enabled: !dapBackend.busy
                            onClicked: dapBackend.setHpaHiQ(checked)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Controls.Label {
                            text: "Filter-Master-Trim (0 bis -2 dB je Filter)"
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }
                        Controls.Switch {
                            checked: dac.headroom === true
                            enabled: !dapBackend.busy
                            onClicked: dapBackend.setHeadroom(checked)
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Controls.Label {
                            text: "SIM-loser Hi-Fi-DAP-Modus (Mobilfunk aus)"
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                        }
                        Controls.Switch {
                            id: simlessSwitch
                            checked: cfg.simless_dap === true
                            enabled: !dapBackend.busy
                            onClicked: {
                                var wantEnable = checked
                                // Keep switch visually bound to backend state until confirmed
                                if (wantEnable) {
                                    checked = Qt.binding(function() { return cfg.simless_dap === true })
                                    root.askConfirm(
                                        "Mobilfunk-Dienste deaktivieren?",
                                        "Aktiviert den reinen WLAN-/Offline-DAP-Modus und schaltet ModemManager, VoLTE sowie mobile Daten ab, um Standby-Strom zu sparen.\n\nWenn eine SIM-Karte genutzt wird, ist Mobilfunk erst nach dem Ausschalten dieses Modus wieder aktiv.",
                                        "DAP-Modus aktivieren",
                                        function() { dapBackend.setSimlessDap(true) }
                                    )
                                } else {
                                    checked = Qt.binding(function() { return cfg.simless_dap === true })
                                    dapBackend.setSimlessDap(false)
                                }
                            }
                        }
                    }

                    Controls.Label {
                        text: "5-GHz-WLAN-Region (live: " + (cfg.wifi_regdom_live || "00") + ")"
                        font.bold: true
                    }

                    Controls.Button {
                        Layout.fillWidth: true
                        enabled: !dapBackend.busy
                        onClicked: regdomDialog.open()
                        contentItem: RowLayout {
                            spacing: Kirigami.Units.smallSpacing
                            Controls.Label {
                                text: root.currentRegdomTitle()
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                            Controls.Label {
                                text: "▾"
                                font.bold: true
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.15)
                    }

                    Controls.Label {
                        text: "LG-V30-Hardwarevariante (Boot Device Tree)"
                        font.bold: true
                    }

                    Controls.Label {
                        visible: (cfg.boot_summary || "").length > 0
                        text: cfg.boot_summary || ""
                        opacity: 0.72
                        font.pixelSize: Kirigami.Theme.smallFont.pixelSize
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                    }

                    GridLayout {
                        columns: 2
                        Layout.fillWidth: true
                        columnSpacing: Kirigami.Units.smallSpacing
                        rowSpacing: Kirigami.Units.smallSpacing

                        Repeater {
                            model: [
                                { id: "h930", label: "H930 (EU)" },
                                { id: "h930ds", label: "H930DS (Dual-SIM)" },
                                { id: "us998", label: "US998 (NA)" },
                                { id: "h932", label: "H932 (T-Mobile)" }
                            ]
                            delegate: Controls.Button {
                                required property var modelData
                                Layout.fillWidth: true
                                text: modelData.label
                                checkable: true
                                checked: cfg.dtb_variant === modelData.id
                                enabled: !dapBackend.busy
                                onClicked: {
                                    var targetId = modelData.id
                                    var targetLabel = modelData.label
                                    checked = Qt.binding(function() { return cfg.dtb_variant === targetId })
                                    if (cfg.dtb_variant === targetId)
                                        return
                                    root.askConfirm(
                                        "Boot-Device-Tree wechseln?",
                                        "Warnung: Ein unpassender Device Tree kann die WLAN-Kalibrierung oder den Systemstart stören!\n\nWechsle diese Einstellung nur, wenn dein LG V30 tatsächlich ein " + targetLabel + " ist.",
                                        "Auf " + targetId.toUpperCase() + " umstellen",
                                        function() { dapBackend.setVariant(targetId) }
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
