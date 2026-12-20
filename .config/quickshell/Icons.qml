pragma Singleton
import Quickshell

// Nerd Font Material Design glyphs; codepoints from nerd-fonts glyphnames.json (v3.4.0)
Singleton {
    readonly property string cpu: String.fromCodePoint(0xF0EE0)
    readonly property string memory: String.fromCodePoint(0xF035B)
    readonly property string thermometer: String.fromCodePoint(0xF050F)
    readonly property string gpu: String.fromCodePoint(0xF08AE)      // expansion-card
    readonly property string harddisk: String.fromCodePoint(0xF02CA)
    readonly property string archLinux: String.fromCodePoint(0xF303)  // nf-linux-archlinux
    readonly property string keyboard: String.fromCodePoint(0xF030C)
    readonly property string powerSaver: String.fromCodePoint(0xF032A)   // leaf
    readonly property string balanced: String.fromCodePoint(0xF05D1)     // scale-balance
    readonly property string performance: String.fromCodePoint(0xF04C5)  // speedometer
    readonly property string coffee: String.fromCodePoint(0xF0176)
    readonly property string coffeeOutline: String.fromCodePoint(0xF06CA)
    readonly property string volume: String.fromCodePoint(0xF057E)
    readonly property string volumeOff: String.fromCodePoint(0xF0581)
    readonly property string ethernet: String.fromCodePoint(0xF0200)
    readonly property string wifiOff: String.fromCodePoint(0xF05AA)
    readonly property var wifiLevels: [0xF091F, 0xF0922, 0xF0925, 0xF0928].map(c => String.fromCodePoint(c))
    readonly property string battery: String.fromCodePoint(0xF0079)
    readonly property string batteryCharging: String.fromCodePoint(0xF0084)
    readonly property string bell: String.fromCodePoint(0xF009A)
    readonly property string bellOff: String.fromCodePoint(0xF009B)
    readonly property string bluetooth: String.fromCodePoint(0xF00AF)
    readonly property string wifi: String.fromCodePoint(0xF05A9)
    readonly property string brightness: String.fromCodePoint(0xF00DF)
    readonly property string play: String.fromCodePoint(0xF040A)
    readonly property string pause: String.fromCodePoint(0xF03E4)
    readonly property string next: String.fromCodePoint(0xF04AD)
    readonly property string previous: String.fromCodePoint(0xF04AE)
    readonly property string lock: String.fromCodePoint(0xF033E)
    readonly property string close: String.fromCodePoint(0xF0156)
    readonly property string clear: String.fromCodePoint(0xF05E9)
    readonly property string windowFloat: String.fromCodePoint(0xF0E57) // picture_in_picture_bottom_right
    readonly property string windowMinimize: String.fromCodePoint(0xF05B0)
    readonly property string windowMaximize: String.fromCodePoint(0xF05AF)
    readonly property string windowClose: String.fromCodePoint(0xF05AD)
    readonly property string trayArrowUp: String.fromCodePoint(0xF011D)

    // Wi-Fi glyph for a link quality of 0..100
    function wifiStrength(quality: int): string {
        return wifiLevels[Math.min(3, Math.floor(quality / 25))];
    }
}
