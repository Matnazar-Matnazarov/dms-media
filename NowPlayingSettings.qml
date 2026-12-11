import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "dmsMedia"

    SliderSetting { settingKey: "cardOpacity"; label: "Card opacity"; minimum: 0; maximum: 100; defaultValue: 80; unit: "%" }
    SliderSetting { settingKey: "backdrop"; label: "Cover backdrop"; description: "Blurred cover art behind the card, 0 turns it off"; minimum: 0; maximum: 100; defaultValue: 45; unit: "%" }
    ToggleSetting { settingKey: "showTimes"; label: "Elapsed and total time"; defaultValue: true }
    ToggleSetting { settingKey: "scrollVolume"; label: "Scroll to change volume"; defaultValue: true }
    ToggleSetting { settingKey: "hideWhenIdle"; label: "Hide when nothing plays"; defaultValue: true }
}
