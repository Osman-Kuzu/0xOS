import St from 'gi://St';
import Gio from 'gi://Gio';
import Clutter from 'gi://Clutter';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import { Extension } from 'resource:///org/gnome/shell/extensions/extension.js';
import { QuickToggle, SystemIndicator } from 'resource:///org/gnome/shell/ui/quickSettings.js';

const IFACE_ID = 'org.gnome.desktop.interface';
let _iface = null;
function iface() {
    if (!_iface)
        _iface = new Gio.Settings({ schema_id: IFACE_ID });
    return _iface;
}
function isDark() {
    try {
        return iface().get_string('color-scheme') !== 'default';
    } catch (e) { return true; }
}

// kenardan kenara gecis animasyonu: tam ekran perde soldan saga srar,
// tema tam perdenin ortasinda degisir
function wipeAnimate(switchFn) {
    const mon = Main.layoutManager.primaryMonitor;
    if (!mon) { switchFn(); return; }
    const W = mon.width, H = mon.height, X = mon.x, Y = mon.y;
    let stage = null;
    try {
        stage = new St.Widget({
            style_class: 'ox-wipe',
            x: X - W, y: Y, width: W, height: H,
            reactive: false, track_hover: false,
        });
        Main.uiGroup.add_child(stage);
    } catch (e) { switchFn(); return; }
    let switched = false;
    try {
        stage.ease({
            x: X + W,
            duration: 550,
            mode: Clutter.AnimationMode.EASE_IN_OUT_QUAD,
            onUpdate: (actor, progress) => {
                if (!switched && progress >= 0.45) {
                    switched = true;
                    try { switchFn(); } catch (e) {}
                }
            },
            onComplete: () => {
                try { stage.destroy(); } catch (e) {}
            },
        });
    } catch (e) {
        if (!switched) { try { switchFn(); } catch (err) {} }
        try { stage.destroy(); } catch (err) {}
    }
}

class OxThemeToggle extends QuickToggle {
    constructor() {
        super({
            title: 'Tema',
            iconName: 'weather-clear-night-symbolic',
            toggleMode: true,
        });
        this._sync();
        try {
            iface().connect('changed::color-scheme', () => this._sync());
        } catch (e) {}
        this.connect('clicked', () => {
            const targetDark = !isDark();
            wipeAnimate(() => {
                try {
                    iface().set_string('color-scheme', targetDark ? 'prefer-dark' : 'default');
                    // SADECE color-scheme yetmez: gschema gtk-theme'i Adwaita-dark'a
                    // cakiliyordu, dugme basiyordu ama gozle bir sey degismiyordu.
                    iface().set_string('gtk-theme', targetDark ? 'Adwaita-dark' : 'Adwaita');
                } catch (e) {}
                this._sync();
            });
        });
    }
    _sync() {
        const dark = isDark();
        this.checked = dark;
        this.subtitle = dark ? 'Karanlık' : 'Aydınlık';
        this.iconName = dark ? 'weather-clear-night-symbolic' : 'weather-clear-symbolic';
    }
}

export default class OxThemeExtension extends Extension {
    enable() {
        this._indicator = new SystemIndicator();
        this._toggle = new OxThemeToggle();
        this._indicator.quickSettingsItems.push(this._toggle);
        try {
            Main.panel.statusArea.quickSettings.addExternalIndicator(this._indicator);
        } catch (e) {
            this._toggle.destroy();
            this._indicator.destroy();
            this._toggle = null;
            this._indicator = null;
        }
    }
    disable() {
        try { this._toggle?.destroy(); } catch (e) {}
        try { this._indicator?.destroy(); } catch (e) {}
        this._toggle = null;
        this._indicator = null;
    }
}
