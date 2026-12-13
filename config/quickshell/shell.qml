//@ pragma UseQApplication

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications
import Quickshell.Networking
import Quickshell.Services.Mpris

ShellRoot {
    Theme { id: theme }

    property color accent: theme.primary
    property color accentDim: theme.primaryContainer
    property color accentGlow: theme.primaryFixed
    property color accentGreen: theme.secondary
    property color accentRed:   theme.error
    property color accentYellow:theme.tertiary
    property color accentTeal:  theme.tertiary
    property color pillBg:      theme.pillBg
    property color surface:     theme.surfaceContainerHigh
    property color textPrimary: theme.textPrimary
    property color textMuted:   theme.textMuted

    Behavior on accent      { ColorAnimation { duration: 800; easing.type: Easing.InOutCubic } }
    Behavior on accentDim   { ColorAnimation { duration: 800; easing.type: Easing.InOutCubic } }
    Behavior on accentGlow  { ColorAnimation { duration: 800; easing.type: Easing.InOutCubic } }
    Behavior on pillBg      { ColorAnimation { duration: 800; easing.type: Easing.InOutCubic } }

    // ── Global state ──────────────────────────────────────────────────────────
    readonly property bool isNiri: {
        let desktop = (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase()
        let session = (Quickshell.env("DESKTOP_SESSION") || "").toLowerCase()
        return desktop === "niri" || session === "niri" || (Quickshell.env("NIRI_SOCKET") || "") !== ""
    }
    readonly property real islandScale: 0.85
    property var niriWorkspaces: []
    property int niriLastFocused: -1
    property bool niriInitialized: false
    readonly property int focusedWorkspaceNumber: {
        if (isNiri) {
            for (let i = 0; i < niriWorkspaces.length; i++) {
                if (niriWorkspaces[i].focused) return niriWorkspaces[i].idx
            }
            return 1
        }
        let ws = Hyprland.focusedWorkspace
        return ws ? ws.id : 1
    }
    property string timeStr: ""
    property string dateStr: ""
    property string notifSummary: ""
    property string notifBody: ""
    property string notifApp: ""
    property string notifIcon: ""
    property real volumeLevel: 0.5
    property real brightness: 0.8
    property bool isMuted: false
    property bool showOsd: false
    property bool osdWindowVisible: false
    property string osdType: ""

    onShowOsdChanged: {
        if (showOsd) {
            osdWindowVisible = true
            osdHideTimer.stop()
        } else {
            osdHideTimer.restart()
        }
    }
    property bool isPlaying: false
    property string mediaTitle: ""
    property string mediaArtist: ""
    property var activePlayer: null
    property string preferredPlayerId: ""
    property real mediaPosition: 0
    property real mediaLength: 0
    property bool mediaCanSeek: false
    property bool mediaSeekDragging: false
    property real mediaSeekPreview: 0
    property string mediaArtUrl: ""
    property bool hovered: false
    property bool hoverLock: false
    property int batteryLevel: -1
    property bool batteryCharging: false
    property bool wifiConnected: false
    property string wifiSSID: ""
    property bool bluetoothOn: false
    property int cpuUsage: 0
    property int memUsage: 0
    property string wallpaperPath: ""
    property var wallpapers: []
    property bool nightLightOn: false
    property bool dndOn: false
    property var notificationList: []
    property bool notifHistoryLoaded: false
    property string schemeType: "scheme-vibrant"
    property string schemeCursor: "scheme-vibrant"
    property string themeMode: "dark"
    property bool matugenRunning: false
    property string pendingWallpaper: ""
    property bool matugenError: false
    property bool autoTheme: true
    property bool slideshowOn: false
    property int slideshowMinutes: 30
    property bool settingsLoaded: false

    readonly property var schemes: [
        { id: "scheme-vibrant", label: "Vibrant" },
        { id: "scheme-tonal-spot", label: "Tonal Spot" },
        { id: "scheme-content", label: "Content" },
        { id: "scheme-expressive", label: "Expressive" },
        { id: "scheme-fidelity", label: "Fidelity" },
        { id: "scheme-neutral", label: "Neutral" },
        { id: "scheme-monochrome", label: "Monochrome" },
        { id: "scheme-rainbow", label: "Rainbow" },
        { id: "scheme-fruit-salad", label: "Fruit Salad" },
        { id: "scheme-smart", label: "Smart" }
    ]

    // ── Theme Automation ──────────────────────────────────────────────────────
    FileView {
        id: settingsFile
        path: (Quickshell.env("HOME") || "") + "/.cache/quickshell/settings.json"
        preload: true
        printErrors: false
        onLoaded: loadSettings()
        onLoadFailed: {
            if (settingsLoaded) return
            settingsLoaded = true
            applyAutoTheme()
        }
    }

    function loadSettings() {
        if (settingsLoaded) return
        settingsLoaded = true
        let data = null
        try {
            let raw = settingsFile.text()
            if (raw && raw.trim() !== "") data = JSON.parse(raw)
        } catch (e) {}
        if (data && typeof data === "object") {
            if (typeof data.autoTheme === "boolean") autoTheme = data.autoTheme
            if (typeof data.slideshowOn === "boolean") slideshowOn = data.slideshowOn
            if (typeof data.slideshowMinutes === "number" && data.slideshowMinutes >= 5)
                slideshowMinutes = Math.round(data.slideshowMinutes)
            if (data.themeMode === "light" || data.themeMode === "dark") themeMode = data.themeMode
        }
        applyAutoTheme()
    }

    function saveSettings() {
        if (!settingsLoaded) return
        try {
            settingsFile.setText(JSON.stringify({
                autoTheme: autoTheme,
                slideshowOn: slideshowOn,
                slideshowMinutes: slideshowMinutes,
                themeMode: themeMode
            }))
        } catch (e) {}
    }

    function autoThemeTarget() {
        let h = new Date().getHours()
        return (h >= 7 && h < 19) ? "light" : "dark"
    }

    function applyAutoTheme(force) {
        if (!autoTheme) return
        let target = autoThemeTarget()
        if (force || target !== themeMode) {
            themeMode = target
            if (wallpaperPath !== "") applyMatugen(wallpaperPath)
        }
        saveSettings()
    }

    function nextSlideshowWallpaper() {
        if (!slideshowOn) return
        let list = wallpapers
        if (!list || list.length < 2) return
        let idx = list.indexOf(wallpaperPath)
        let next = list[(idx + 1) % list.length]
        if (next) selectWallpaperPreset(next)
    }

    Timer {
        id: autoThemeTimer
        interval: 60000
        running: true
        repeat: true
        onTriggered: applyAutoTheme()
    }

    Timer {
        id: slideshowTimer
        interval: Math.max(5, slideshowMinutes) * 60000
        running: slideshowOn
        repeat: true
        onTriggered: nextSlideshowWallpaper()
    }

    Process {
        id: matugenApply
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (exitCode, _exitStatus) => {
            matugenRunning = false
            matugenApply.running = false
            matugenError = exitCode !== 0
            theme.reload()
            if (pendingWallpaper !== "") {
                let p = pendingWallpaper
                pendingWallpaper = ""
                applyMatugen(p)
            }
        }
    }

    function applyMatugen(path) {
        if (!path) return
        if (matugenRunning) { pendingWallpaper = path; return }
        matugenApply.command = ["matugen", "image", path, "--source-color-index", "0", "--mode", themeMode, "--type", schemeType, "--quiet"]
        matugenRunning = true
        matugenApply.running = true
    }

    function selectWallpaperPreset(path) {
        wallpaperPath = path
        wallpaperSetter.exec(["bash", "-c", "PATH=/run/wrappers/bin:/run/current-system/sw/bin:$PATH awww img '" + path.replace(/'/g, "'\\''") + "' --transition-type grow --transition-duration 1 &"])
        applyMatugen(path)
    }

    function setScheme(scheme) {
        schemeType = scheme
        schemeCursor = scheme
        if (wallpaperPath !== "") applyMatugen(wallpaperPath)
    }

    function setMode(mode) {
        if (autoTheme) {
            autoTheme = false
            saveSettings()
        }
        themeMode = mode
        if (wallpaperPath !== "") applyMatugen(wallpaperPath)
        saveSettings()
    }

    Process {
        id: wallpaperQuery
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:/usr/bin:/bin:" + (Quickshell.env("PATH") || "") })
        command: ["bash", "-c", "awww query 2>/dev/null | sed -n 's/.*image: //p' | head -1"]
        stdout: SplitParser { onRead: (line) => {
            let p = line.trim()
            if (p.length > 0) {
                wallpaperPath = p
                applyMatugen(p)
            } else {
                retryTimer.restart()
            }
        }}
        onExited: (_c, _s) => { if (wallpaperPath === "") retryTimer.restart() }
    }

    Timer { id: retryTimer; interval: 1500; repeat: false; onTriggered: wallpaperQuery.running = true }
    Timer { id: osdHideTimer; interval: 220; repeat: false; onTriggered: osdWindowVisible = false }
    Timer { id: hoverReleaseTimer; interval: 380; repeat: false; onTriggered: hoverLock = false }

    Component.onCompleted: {
        wallpaperQuery.running = true
        syncMedia()
    }

    // ── Clock ─────────────────────────────────────────────────────────────────
    function updateTime() {
        let d = new Date(), h = d.getHours(), m = d.getMinutes()
        let ap = h >= 12 ? "PM" : "AM"; h = h%12||12
        timeStr = h + ":" + (m<10?"0"+m:m) + " " + ap
        let days = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"]
        let months = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
        dateStr = days[d.getDay()] + " " + months[d.getMonth()] + " " + d.getDate()
    }
    Timer { interval:1000; running:true; repeat:true; onTriggered:updateTime(); Component.onCompleted:updateTime() }

    // ── Volume Monitor ────────────────────────────────────────────────────────
    Process {
        running: true
        command: ["bash","-c", "P=/run/wrappers/bin:/run/current-system/sw/bin:$PATH; PREV=''; while true; do RAW=$(PATH=$P wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null); [ -z \"$RAW\" ] && V=$(PATH=$P pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | grep -oP '\\d+(?=%)' | head -1) && RAW=\"Volume: $(echo scale=2;$V/100 | bc 2>/dev/null)\"; [ \"$RAW\" != \"$PREV\" ] && [ -n \"$RAW\" ] && echo \"$RAW\" && PREV=$RAW; sleep 0.15; done"]
        stdout: SplitParser { onRead: (line) => {
            isMuted = line.includes("[MUTED]")
            let m = line.match(/\d+\.\d+/)
            if (m) { let v=parseFloat(m[0]); if(!isNaN(v)){ volumeLevel=Math.min(v,1.0); osdType="volume"; showOsd=true; osdTimer.interval=1800; osdTimer.restart() }}
        }}
    }

    // ── Brightness Monitor ────────────────────────────────────────────────────
    Process {
        running: true
        command: ["bash","-c", "BL=$(ls /sys/class/backlight/ 2>/dev/null | head -1); [ -z \"$BL\" ] && exit 0; BPATH=/sys/class/backlight/$BL; PREV=''; while true; do CUR=$(cat $BPATH/brightness 2>/dev/null); [ \"$CUR\" != \"$PREV\" ] && MAX=$(cat $BPATH/max_brightness 2>/dev/null) && echo \"$CUR/$MAX\" && PREV=$CUR; sleep 0.15; done"]
        stdout: SplitParser { onRead: (line) => {
            let p=line.trim().split("/"); if(p.length===2){ let nb=parseInt(p[0])/parseInt(p[1]); if(!isNaN(nb)&&Math.abs(nb-brightness)>0.005){ brightness=nb; if(osdType!=="volume"){osdType="brightness";showOsd=true;osdTimer.interval=1800;osdTimer.restart()} }}
        }}
    }

    // ── System Hardware Status ────────────────────────────────────────────────
    Process {
        running: true
        command: ["bash","-c", "P=/run/wrappers/bin:/run/current-system/sw/bin:$PATH; while true; do BAT=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -1); CHR=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -1); WIFI=$(PATH=$P nmcli -t -f active,ssid dev wifi 2>/dev/null | grep ^yes | cut -d: -f2); BT=$(PATH=$P bluetoothctl show 2>/dev/null | grep -c \"Powered: yes\"); NL=0; if pgrep -x hyprsunset >/dev/null; then if PATH=$P hyprctl hyprsunset profile &>/dev/null; then [ -f /tmp/hyprsunset_active ] && NL=1; else NL=1; fi; elif pgrep -x gammastep >/dev/null || pgrep -x wlsunset >/dev/null; then NL=1; fi; [ -z \"$BAT\" ] && BAT=-1; [ -z \"$CHR\" ] && CHR=Unknown; [ -z \"$BT\" ] && BT=0; printf '%s|%s|%s|%s|%s\\n' $BAT $CHR \"$WIFI\" $BT $NL; sleep 5; done"]
        stdout: SplitParser { onRead: (line) => {
            let p=line.trim().split("|"); if(p.length>=5){ batteryLevel=parseInt(p[0])||-1; batteryCharging=p[1].trim()==="Charging"; wifiSSID=p[2].trim(); wifiConnected=wifiSSID!==""; bluetoothOn=p[3].trim()==="1"; nightLightOn=p[4].trim()==="1" }
        }}
    }

    // ── Performance Monitor ───────────────────────────────────────────────────
    Process {
        running: true
        command: ["bash","-c", "read -r _ u n s idle iow irq sirq st _ < /proc/stat; pi=$((idle+iow)); pt=$((u+n+s+idle+iow+irq+sirq+st)); while true; do sleep 3; read -r _ u n s idle iow irq sirq st _ < /proc/stat; i2=$((idle+iow)); t2=$((u+n+s+idle+iow+irq+sirq+st)); dt=$((t2-pt)); di=$((i2-pi)); [ $dt -le 0 ] && dt=1; CPU=$(( (100*(dt-di))/dt )); MEM=$(free | awk '/^Mem/{printf \"%d\",$3/$2*100}'); echo \"$CPU|$MEM\"; pi=$i2; pt=$t2; done"]
        stdout: SplitParser { onRead: (line) => {
            let p=line.trim().split("|"); if(p.length===2){ cpuUsage=parseInt(p[0])||0; memUsage=parseInt(p[1])||0 }
        }}
    }

    // ── Image Scanner ─────────────────────────────────────────────────────────
    function refreshWallpapers() {
        wallpapers = []
        wallpaperScanner.exec(wallpaperScanner.command)
    }

    Process {
        id: wallpaperScanner
        running: true
        command: ["bash","-c", "find $HOME/Pictures -maxdepth 3 -not -path '*/Screenshots/*' -not -path '*/screenshots/*' -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | head -40"]
        stdout: SplitParser { onRead: (line) => {
            let p = line.trim()
            if (p.length > 0 && wallpapers.indexOf(p) === -1) {
                let a = wallpapers.slice()
                a.push(p)
                wallpapers = a
            }
        }}
    }

    Process {
        id: wallpaperSetter
        running: false
        onExited: (_c,_s) => { wallpaperSetter.running=false }
    }

    // ── Media (MPRIS) ─────────────────────────────────────────────────────────
    function pickPlayer() {
        let ps = Mpris.players.values
        if (!ps || ps.length === 0) return null
        if (preferredPlayerId !== "") {
            for (let i = 0; i < ps.length; i++)
                if (ps[i].dbusName === preferredPlayerId || ps[i].uniqueId === preferredPlayerId)
                    return ps[i]
        }
        for (let i = 0; i < ps.length; i++)
            if (ps[i].isPlaying) return ps[i]
        return ps[0]
    }

    function syncMedia() {
        let p = pickPlayer()
        activePlayer = p
        if (!p) {
            isPlaying = false; mediaTitle = ""; mediaArtist = ""; mediaArtUrl = ""
            mediaPosition = 0; mediaLength = 0; mediaCanSeek = false
            return
        }
        isPlaying = !!p.isPlaying
        mediaTitle = p.trackTitle || ""
        mediaArtist = p.trackArtist || ""
        mediaArtUrl = p.trackArtUrl || ""
        mediaLength = p.length || 0
        mediaCanSeek = !!p.canSeek
        if (!mediaSeekDragging) mediaPosition = p.position || 0
    }

    function mediaTogglePlay() { if (activePlayer && activePlayer.canControl) activePlayer.togglePlaying() }
    function mediaPrevTrack() { if (activePlayer && activePlayer.canControl) activePlayer.previous() }
    function mediaNextTrack() { if (activePlayer && activePlayer.canControl) activePlayer.next() }
    function mediaSeekTo(v) {
        if (!activePlayer || !activePlayer.canSeek) return
        let t = Math.max(0, Math.min(mediaLength, v))
        activePlayer.position = t
        mediaPosition = t
    }
    function fmtTime(s) {
        if (!s || isNaN(s) || s < 0) return "0:00"
        let t = Math.floor(s), m = Math.floor(t / 60), sec = t % 60
        return m + ":" + (sec < 10 ? "0" + sec : sec)
    }
    Timer { interval: 500; running: true; repeat: true; onTriggered: syncMedia() }

    Process { id: volSet; running: false; onExited: (_c,_s)=>{ volSet.running=false } }
    Process { id: brightSet; running: false; onExited: (_c,_s)=>{ brightSet.running=false } }
    Process {
        id: volMute
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c,_s) => { volMute.running = false }
    }

    // ── IPC ───────────────────────────────────────────────────────────────────
    IpcHandler {
        target: "shell"

        function control(): void {
            hovered = false
            returnTimer.stop()
            pill.mode = "control"
        }

        function wallpapers(): void {
            hovered = false
            returnTimer.stop()
            pill.mode = "wallpapers"
        }


        function clipboard(): void {
            hovered = false
            runClipboard()
        }

        function power(): void {
            hovered = false
            returnTimer.stop()
            pill.mode = "power"
            powerContent.open()
        }

        function media(): void {
            hovered = false
            returnTimer.stop()
            pill.mode = "media"
        }

        function themes(): void {
            hovered = false
            returnTimer.stop()
            schemeCursor = schemeType
            pill.mode = "scheme"
        }

        function close(): void {
            if (pill.mode !== "idle") win.closePanel()
        }
    }

    // ── Rofi ──────────────────────────────────────────────────────────────────
    Process {
        id: rofi
        running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c,_s) => { rofi.running = false }
    }

    function runRofi() {
        if (rofi.running) return;
        let rofiTheme = (Quickshell.env("HOME") || "") + "/.config/rofi/type-2/style-15.rasi"
        rofi.command = [ "rofi", "-show", "drun", "-theme", rofiTheme, "-prompt", "🔍" ]
        rofi.running = true
    }

    // ── Clipboard ────────────────────────────────────────────────────────────
    function runClipboard() {
        hovered = false
        returnTimer.stop()
        pill.mode = "clipboard"
        clipboardContent.open()
    }

    function toggleWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled
    }

    // ── Bluetooth Toggler ────────────────────────────────────────────────────
    Process {
        id: btToggleProcess; running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c,_s) => { btToggleProcess.running = false }
    }
    function toggleBluetooth() {
        btToggleProcess.command = ["bluetoothctl", "power", bluetoothOn ? "off" : "on"]
        btToggleProcess.running = true
    }

    // ── Night Light Controls ──────────────────────────────────────────────────
    Process {
        id: nightLightToggleProcess; running: false
        environment: ({ PATH: "/run/wrappers/bin:/run/current-system/sw/bin:" + (Quickshell.env("PATH") || "") })
        onExited: (_c,_s) => { nightLightToggleProcess.running = false }
    }

    function toggleNightLight() {
        if (nightLightOn) {
            nightLightToggleProcess.command = ["bash", "-c", "killall -q hyprsunset || killall -q gammastep || killall -q wlsunset || true"]
            nightLightOn = false
        } else {
            nightLightToggleProcess.command = ["bash", "-c", "if command -v hyprsunset >/dev/null 2>&1; then hyprsunset -t 4500 &>/dev/null & elif command -v gammastep >/dev/null 2>&1; then gammastep -O 4500 &>/dev/null & elif command -v wlsunset >/dev/null 2>&1; then wlsunset -t 4500 &>/dev/null & fi"]
            nightLightOn = true
        }
        nightLightToggleProcess.running = true
    }


    // ── Notifications ─────────────────────────────────────────────────────────
    FileView {
        id: notifHistory
        path: (Quickshell.env("HOME") || "") + "/.cache/quickshell/notification-history.json"
        preload: true
        printErrors: false
        onLoaded: loadNotifHistory()
        onLoadFailed: notifHistoryLoaded = true
    }

    function resolveIcon(icon) {
        if (!icon) return ""
        if (icon.startsWith("/")) return "file://" + icon
        if (icon.startsWith("file://") || icon.startsWith("image://") || icon.startsWith("http")) return icon
        let p = Quickshell.iconPath(icon, true)
        return p || ""
    }

    function loadNotifHistory() {
        if (notifHistoryLoaded) return
        notifHistoryLoaded = true
        let pending = notificationList.filter(e => e && e.n)
        let data = []
        try {
            let raw = notifHistory.text()
            if (raw && raw.trim() !== "") {
                let parsed = JSON.parse(raw)
                if (Array.isArray(parsed)) data = parsed
            }
        } catch (e) {}
        let loaded = data.map(e => ({
            summary: e.summary || "",
            body: e.body || "",
            time: e.time || "",
            appName: e.appName || "",
            appIcon: e.appIcon || "",
            urgency: e.urgency || 0,
            count: e.count || 1,
            actions: [],
            n: null
        }))
        notificationList = pending.concat(loaded).slice(0, 20)
        if (pending.length > 0) persistNotifications()
    }

    function persistNotifications() {
        try {
            let plain = notificationList.slice(0, 20).map(e => ({
                summary: e.summary || "",
                body: e.body || "",
                time: e.time || "",
                appName: e.appName || "",
                appIcon: e.appIcon || "",
                urgency: e.urgency || 0,
                count: e.count || 1
            }))
            notifHistory.setText(JSON.stringify(plain))
        } catch (e) {}
    }

    function dismissNotif(i) {
        let l = notificationList.slice()
        let e = l[i]
        if (e && e.n) { try { e.n.dismiss() } catch (err) {} }
        l.splice(i, 1)
        notificationList = l
        persistNotifications()
    }

    function clearNotifications() {
        for (let i = 0; i < notificationList.length; i++) {
            let n = notificationList[i].n
            if (n) { try { n.dismiss() } catch (err) {} }
        }
        notificationList = []
        persistNotifications()
    }

    NotificationServer {
        keepOnReload: false
        actionsSupported: true
        actionIconsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        onNotification: (n) => {
            n.tracked = true
            notifSummary = n.summary || ""
            notifBody = n.body || ""
            notifApp = n.appName || ""
            notifIcon = n.appIcon || n.image || ""
            let acts = []
            for (let i = 0; i < n.actions.length; i++)
                acts.push({ identifier: n.actions[i].identifier, text: n.actions[i].text, action: n.actions[i] })
            let entry = {
                summary: notifSummary, body: notifBody, time: Qt.formatTime(new Date(), "hh:mm"),
                appName: notifApp, appIcon: notifIcon, urgency: n.urgency || 0,
                count: 1, actions: acts, n: n
            }
            let list = notificationList.slice()
            if (list.length > 0 && notifApp !== "" && (list[0].appName || "") === notifApp) {
                let prev = list[0]
                prev.summary = entry.summary
                prev.body = entry.body
                prev.time = entry.time
                prev.appIcon = entry.appIcon
                prev.urgency = entry.urgency
                prev.actions = entry.actions
                prev.n = entry.n
                prev.count = (prev.count || 1) + 1
                list[0] = prev
            } else {
                list.unshift(entry)
            }
            notificationList = list.slice(0, 20)
            persistNotifications()
            if (!dndOn) {
                pill.mode = "notification"
                returnTimer.interval = 4000
                returnTimer.restart()
            }
        }
    }

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            if (isNiri) return
            if(pill.mode!=="notification"&&pill.mode!=="control"&&pill.mode!=="dashboard"&&pill.mode!=="wallpapers"&&pill.mode!=="scheme"){
                pill.mode="workspace"
                returnTimer.interval=1200
                returnTimer.restart()
            }
        }
    }

    PanelWindow {
        id: win
        readonly property real baseW: 430
        readonly property real baseH: 120
        property real surfaceW: baseW * islandScale + 2
        property real surfaceH: baseH * islandScale + 4
        implicitWidth: surfaceW
        implicitHeight: surfaceH
        anchors { top:true; left:false; right:false }
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "dynamic-island"
        WlrLayershell.keyboardFocus: (pill.mode==="control"||pill.mode==="dashboard"||pill.mode==="wallpapers"||pill.mode==="scheme"||pill.mode==="clipboard"||pill.mode==="power") ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        mask: Region {
            x: (win.width - pill.width * islandScale) / 2
            y: 2
            width: pill.width * islandScale
            height: pill.height * islandScale
            radius: pill.radius * islandScale
        }
        BackgroundEffect.blurRegion: Region {
            x: (win.width - pill.width * islandScale) / 2
            y: 2
            width: pill.width * islandScale
            height: pill.height * islandScale
            radius: pill.radius * islandScale
        }
        HyprlandWindow.visibleMask: Region {
            x: (win.width - pill.width * islandScale) / 2
            y: 2
            width: pill.width * islandScale
            height: pill.height * islandScale
            radius: pill.radius * islandScale
        }

        Connections {
            target: pill
            function onTargetWChanged() { win.growSurface() }
            function onTargetHChanged() { win.growSurface() }
        }

        Timer {
            id: surfaceSettle
            interval: 340
            repeat: false
            onTriggered: win.settleSurface()
        }

        function growSurface() {
            let w = Math.max(pill.width, pill.targetW) * islandScale + 2
            let h = Math.max(pill.height, pill.targetH) * islandScale + 4
            if (w > surfaceW) surfaceW = w
            if (h > surfaceH) surfaceH = h
            surfaceSettle.restart()
        }

        function settleSurface() {
            let w = Math.max(pill.width, baseW) * islandScale + 2
            let h = Math.max(pill.height, baseH) * islandScale + 4
            if (w !== surfaceW) surfaceW = w
            if (h !== surfaceH) surfaceH = h
        }

        function closePanel() {
            hovered = false
            pill.mode = "idle"
            returnTimer.stop()
        }

        HyprlandFocusGrab {
            id: focusGrab
            active: !isNiri && pill.mode !== "idle"
            windows: [win]
            onCleared: { if (pill.mode !== "idle") win.closePanel() }
        }

        Timer {
            id: returnTimer
            repeat: false
            onTriggered: {
                pill.mode = "idle"
            }
        }

        function showNiriWorkspacePill() {
            if (pill.mode!=="notification"&&pill.mode!=="control"&&pill.mode!=="dashboard"&&pill.mode!=="wallpapers"&&pill.mode!=="scheme"&&pill.mode!=="clipboard"&&pill.mode!=="power") {
                pill.mode = "workspace"
                returnTimer.interval = 1200
                returnTimer.restart()
            }
        }

        function applyNiriWorkspaces(raw) {
            let list = []
            for (let i = 0; i < raw.length; i++) {
                let w = raw[i]
                list.push({
                    id: w.id,
                    idx: w.idx !== undefined ? w.idx : w.id,
                    output: w.output !== undefined ? w.output : "",
                    name: w.name === null || w.name === undefined ? "" : String(w.name),
                    focused: !!w.is_focused,
                    active: !!w.is_active
                })
            }
            list.sort((a, b) => a.idx - b.idx)
            niriWorkspaces = list
            let focus = null
            for (let i = 0; i < list.length; i++) {
                if (list[i].focused) { focus = list[i]; break }
            }
            if (!niriInitialized) {
                niriInitialized = true
                niriLastFocused = focus ? focus.id : -1
            } else if (focus && focus.id !== niriLastFocused) {
                niriLastFocused = focus.id
                win.showNiriWorkspacePill()
            }
        }

        function activateNiriWorkspace(id, focused) {
            let list = niriWorkspaces.slice()
            let target = null
            for (let i = 0; i < list.length; i++) {
                if (list[i].id === id) { target = list[i]; break }
            }
            if (!target) return
            let changed = false
            for (let i = 0; i < list.length; i++) {
                let w = list[i]
                let nextActive = w.id === id ? true : (w.output === target.output ? false : w.active)
                let nextFocused = focused ? (w.id === id) : w.focused
                if (w.active !== nextActive || w.focused !== nextFocused) {
                    list[i] = { id: w.id, idx: w.idx, output: w.output, name: w.name, focused: nextFocused, active: nextActive }
                    changed = true
                }
            }
            if (changed) niriWorkspaces = list
            if (focused && id !== niriLastFocused) {
                niriLastFocused = id
                win.showNiriWorkspacePill()
            }
        }

        Process {
            id: niriEventStream
            running: isNiri
            command: ["niri", "msg", "--json", "event-stream"]
            onExited: (_c, _s) => {
                if (isNiri) {
                    niriEventRestart.interval = 2000
                    niriEventRestart.restart()
                }
            }
            stdout: SplitParser { onRead: (line) => {
                try {
                    let event = JSON.parse(line)
                    if (event.WorkspacesChanged) {
                        win.applyNiriWorkspaces(event.WorkspacesChanged.workspaces)
                    } else if (event.WorkspaceActivated) {
                        win.activateNiriWorkspace(event.WorkspaceActivated.id, event.WorkspaceActivated.focused)
                    }
                } catch (e) {}
            }}
        }

        Timer {
            id: niriEventRestart
            repeat: false
            onTriggered: { if (isNiri) niriEventStream.running = true }
        }
        Timer { id:osdTimer; repeat:false; onTriggered: { showOsd=false; osdType="" } }

        // ── Main UI Pill Container ────────────────────────────────────────────
        Rectangle {
            id: pill
            property string mode: "idle"
            property real ccContentH: 0
            property color glassTop: Qt.lighter(pillBg, 1.28)
            property color glassBottom: Qt.darker(pillBg, 1.16)
            property real targetW: {
                if (mode==="notification") return 420
                if (mode==="workspace") return 150
                if (mode==="media") return 420
                if (mode==="control") return 360
                if (mode==="dashboard") return 520
                if (mode==="wallpapers") return 520
                if (mode==="scheme") return 520
                if (mode==="clipboard") return 520
                if (mode==="power") return 460
                if (hovered) return 430
                if (isPlaying) return 310
                return 150
            }
            property real targetH: {
                if (mode==="notification") return 90
                if (mode==="workspace") return 44
                if (mode==="media") return 120
                if (mode==="control") return ccContentH + 32
                if (mode==="dashboard") return 360
                if (mode==="wallpapers") return 320
                if (mode==="scheme") return 232
                if (mode==="clipboard") return 320
                if (mode==="power") return 170
                return 36
            }
            property real targetR: {
                if (mode==="control"||mode==="dashboard"||mode==="wallpapers"||mode==="scheme"||mode==="themes"||mode==="clipboard"||mode==="power") return 24
                if (mode==="notification"||mode==="media") return 22
                return targetH/2
            }
            width: Math.max(targetW, 150)
            height: Math.max(targetH, 36)
            radius: targetR
            scale: islandScale
            transformOrigin: Item.Top
            Behavior on width { NumberAnimation { duration:300; easing.type:Easing.InOutCubic } }
            Behavior on height { NumberAnimation { duration:300; easing.type:Easing.InOutCubic } }
            Behavior on radius { NumberAnimation { duration:220 } }
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 2
            gradient: Gradient {
                GradientStop { position:0;    color: Qt.rgba(pill.glassTop.r, pill.glassTop.g, pill.glassTop.b, 0.68) }
                GradientStop { position:0.45; color: Qt.rgba(pillBg.r, pillBg.g, pillBg.b, 0.55) }
                GradientStop { position:1;    color: Qt.rgba(pill.glassBottom.r, pill.glassBottom.g, pill.glassBottom.b, 0.5) }
            }
            border.color: Qt.rgba(accent.r, accent.g, accent.b, hovered?0.4:0.22)
            border.width: 1
            clip: true

            Rectangle {
                anchors.fill:parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop { position:0;    color: Qt.rgba(1,1,1,0.16) }
                    GradientStop { position:0.32; color: Qt.rgba(1,1,1,0.035) }
                    GradientStop { position:0.68; color: Qt.rgba(1,1,1,0) }
                    GradientStop { position:1;    color: Qt.rgba(0,0,0,0.10) }
                }
            }
            Rectangle {
                anchors.fill:parent
                anchors.margins:1
                radius: Math.max(1, parent.radius-1)
                color:"transparent"
                border.color: Qt.rgba(1,1,1,hovered?0.28:0.16)
                border.width:1
            }
            Rectangle {
                z:10
                height:2
                radius:1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position:0;   color: Qt.rgba(1,1,1,0) }
                    GradientStop { position:0.5; color: Qt.rgba(1,1,1,hovered?0.5:0.34) }
                    GradientStop { position:1;   color: Qt.rgba(1,1,1,0) }
                }
                anchors {
                    top:parent.top
                    left:parent.left
                    right:parent.right
                    topMargin:1
                    leftMargin:parent.radius*0.55
                    rightMargin:parent.radius*0.55
                }
            }
            Rectangle {
                z:10
                height:1
                radius:1
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position:0;   color: Qt.rgba(0,0,0,0) }
                    GradientStop { position:0.5; color: Qt.rgba(0,0,0,0.14) }
                    GradientStop { position:1;   color: Qt.rgba(0,0,0,0) }
                }
                anchors {
                    bottom:parent.bottom
                    left:parent.left
                    right:parent.right
                    bottomMargin:1
                    leftMargin:parent.radius*0.55
                    rightMargin:parent.radius*0.55
                }
            }
            MouseArea {
                anchors.fill:parent
                hoverEnabled:true
                acceptedButtons:Qt.NoButton
                onEntered: { if (!hoverLock) hovered = true }
                onExited: { hovered = false; hoverLock = true; hoverReleaseTimer.restart() }
            }

            // ── IDLE LAYOUT ───────────────────────────────────────────────────
            Item {
                anchors.fill:parent
                opacity: pill.mode==="idle" && !hovered ? 1 : 0
                visible: opacity>0
                Behavior on opacity {
                    NumberAnimation { duration: 240; easing.type: Easing.InOutCubic }
                }
                Row {
                    anchors.centerIn:parent
                    spacing:0
                    Row {
                        id:eqRow
                        spacing:3
                        visible:isPlaying
                        anchors.verticalCenter:parent.verticalCenter
                        
                        // Expanded 8-Bar colorful visualizer matching active theme
                        Repeater {
                            model:8
                            delegate: Rectangle {
                                width:4
                                radius:2
                                color: {
                                    let colors = [accent, accentTeal, accentGreen, accentYellow, accentRed, accentGlow, accentTeal, accent]
                                    return colors[index % colors.length]
                                }
                                anchors.verticalCenter:parent.verticalCenter
                                height:4
                                SequentialAnimation on height {
                                    running:isPlaying
                                    loops:Animation.Infinite
                                    NumberAnimation {
                                        to:6 + (index * 5 + 3) % 20
                                        duration:120 + (index * 60 + 25) % 200
                                        easing.type:Easing.InOutSine
                                    }
                                    NumberAnimation {
                                        to:3
                                        duration:100 + (index * 50 + 15) % 180
                                        easing.type:Easing.InOutSine
                                    }
                                }
                            }
                        }
                    }
                    Item {
                        width:8
                        height:1
                        visible:isPlaying
                    }
                    Rectangle {
                        width:1
                        height:16
                        color:Qt.rgba(theme.outlineVariant.r,theme.outlineVariant.g,theme.outlineVariant.b,0.18)
                        anchors.verticalCenter:parent.verticalCenter
                        visible:isPlaying
                    }
                    Item {
                        width:8
                        height:1
                        visible:isPlaying
                    }
                    Text {
                        text:timeStr
                        color:textPrimary
                        font.pixelSize:15
                        font.bold:true
                        anchors.verticalCenter:parent.verticalCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked: { if(isPlaying){ pill.mode="media"; returnTimer.stop() } }
                        }
                    }
                    Item {
                        width:8
                        height:1
                        visible:isPlaying
                    }
                    Rectangle {
                        width:1
                        height:16
                        color:Qt.rgba(theme.outlineVariant.r,theme.outlineVariant.g,theme.outlineVariant.b,0.18)
                        anchors.verticalCenter:parent.verticalCenter
                        visible:isPlaying
                    }
                    Item {
                        width:8
                        height:1
                        visible:isPlaying
                    }
                    Row {
                        id:eqRow2
                        spacing:3
                        visible:isPlaying
                        anchors.verticalCenter:parent.verticalCenter
                        Repeater {
                            model:8
                            delegate: Rectangle {
                                width:4
                                radius:2
                                color: {
                                    let colors = [accent, accentTeal, accentGreen, accentYellow, accentRed, accentGlow, accentTeal, accent]
                                    return colors[index % colors.length]
                                }
                                anchors.verticalCenter:parent.verticalCenter
                                height:4
                                SequentialAnimation on height {
                                    running:isPlaying
                                    loops:Animation.Infinite
                                    NumberAnimation {
                                        to:6 + (index * 5 + 3) % 20
                                        duration:120 + (index * 60 + 25) % 200
                                        easing.type:Easing.InOutSine
                                    }
                                    NumberAnimation {
                                        to:3
                                        duration:100 + (index * 50 + 15) % 180
                                        easing.type:Easing.InOutSine
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── HOVER MENU LAYOUT ─────────────────────────────────────────────
            Item {
                anchors.fill:parent
                opacity: pill.mode==="idle" && hovered ? 1 : 0
                visible: opacity>0
                Behavior on opacity {
                    NumberAnimation { duration: 240; easing.type: Easing.InOutCubic }
                }
                z:5
                Row {
                    anchors.centerIn:parent
                    spacing:10
                    Text {
                        text:"🔍"
                        color:accent
                        font.pixelSize:15
                        font.bold:true
                        anchors.verticalCenter:parent.verticalCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                hovered=false
                                runRofi()
                            }
                        }
                    }
                    Text {
                        text:"📋"
                        color:accent
                        font.pixelSize:15
                        font.bold:true
                        anchors.verticalCenter:parent.verticalCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                hovered=false
                                runClipboard()
                            }
                        }
                    }
                    Rectangle {
                        width:1
                        height:14
                        color:Qt.rgba(theme.outlineVariant.r,theme.outlineVariant.g,theme.outlineVariant.b,0.15)
                        anchors.verticalCenter:parent.verticalCenter
                    }
                    Text {
                        text:timeStr
                        color:textPrimary
                        font.pixelSize:13
                        font.bold:true
                        anchors.verticalCenter:parent.verticalCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                hovered=false
                                pill.mode="dashboard"
                                returnTimer.stop()
                            }
                        }
                    }
                    Rectangle {
                        width:1
                        height:14
                        color:Qt.rgba(theme.outlineVariant.r,theme.outlineVariant.g,theme.outlineVariant.b,0.15)
                        anchors.verticalCenter:parent.verticalCenter
                    }
                    Text {
                        text:wifiConnected?"󰤨":"󰤭"
                        font.pixelSize:14
                        color:wifiConnected?accentGreen:textMuted
                        anchors.verticalCenter:parent.verticalCenter
                    }
                    Row {
                        spacing:3
                        anchors.verticalCenter:parent.verticalCenter
                        visible:batteryLevel>=0
                        Text {
                            font.pixelSize:14
                            anchors.verticalCenter:parent.verticalCenter
                            color:batteryLevel>20?textPrimary:accentRed
                            text:batteryCharging?"󰂄":batteryLevel>80?"󰁹":batteryLevel>60?"󰂀":batteryLevel>40?"󰁾":batteryLevel>20?"󰁼":"󰁺"
                        }
                        Text {
                            text:batteryLevel+"%"
                            font.pixelSize:11
                            color:batteryLevel>20?textMuted:accentRed
                            anchors.verticalCenter:parent.verticalCenter
                        }
                    }
                    Text {
                        text:"󰂯"
                        font.pixelSize:14
                        color:bluetoothOn?accent:textMuted
                        anchors.verticalCenter:parent.verticalCenter
                    }
                    Rectangle {
                        width:1
                        height:14
                        color:Qt.rgba(theme.outlineVariant.r,theme.outlineVariant.g,theme.outlineVariant.b,0.15)
                        anchors.verticalCenter:parent.verticalCenter
                    }
                    Text {
                        text:"⚙"
                        color:accent
                        font.pixelSize:15
                        font.bold:true
                        anchors.verticalCenter:parent.verticalCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                hovered=false
                                pill.mode="control"
                                returnTimer.stop()
                            }
                        }
                    }
                    Text {
                        text:"󰸉"
                        color:accent
                        font.pixelSize:15
                        anchors.verticalCenter:parent.verticalCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                hovered=false
                                pill.mode="wallpapers"
                                returnTimer.stop()
                            }
                        }
                    }
                    Text {
                        text:"🎨"
                        color:accent
                        font.pixelSize:15
                        anchors.verticalCenter:parent.verticalCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                hovered=false
                                schemeCursor=schemeType
                                pill.mode="scheme"
                                returnTimer.stop()
                            }
                        }
                    }
                }
            }

            // ── WORKSPACE VIEW ────────────────────────────────────────────────
            Item {
                anchors.fill:parent
                opacity: pill.mode==="workspace"?1:0
                visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "workspace") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "workspace") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                RowLayout {
                    anchors.centerIn:parent
                    spacing:6
                    Rectangle {
                        width:26
                        height:26
                        radius:13
                        color:accent
                        Text {
                            anchors.centerIn:parent
                            text:focusedWorkspaceNumber
                            color:textPrimary
                            font.pixelSize:13
                            font.bold:true
                        }
                    }
                }
            }

            // ── NOTIFICATION FLASH VIEW ───────────────────────────────────────
            Item {
                anchors.fill:parent
                opacity: pill.mode==="notification"?1:0
                visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "notification") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "notification") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                RowLayout {
                    anchors.fill:parent
                    anchors.margins:12
                    spacing:12
                    Rectangle {
                        width:44
                        height:44
                        radius:12
                        color:Qt.rgba(accent.r,accent.g,accent.b,0.18)
                        border.width:1
                        border.color:Qt.rgba(accent.r,accent.g,accent.b,0.35)
                        Layout.alignment:Qt.AlignVCenter
                        Image {
                            anchors.fill:parent
                            anchors.margins:7
                            visible: resolveIcon(notifIcon) !== ""
                            source: resolveIcon(notifIcon)
                            fillMode:Image.PreserveAspectFit
                            asynchronous:true
                        }
                        Text {
                            anchors.centerIn:parent
                            visible: resolveIcon(notifIcon) === ""
                            text:"🔔"
                            font.pixelSize:20
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth:true
                        spacing:3
                        Text {
                            Layout.fillWidth:true
                            visible: notifApp !== ""
                            text:notifApp
                            color:accent
                            font.pixelSize:9
                            font.bold:true
                            elide:Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth:true
                            text:notifSummary
                            color:textPrimary
                            font.pixelSize:13
                            font.bold:true
                            elide:Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth:true
                            text:notifBody
                            color:textMuted
                            font.pixelSize:11
                            elide:Text.ElideRight
                            maximumLineCount:2
                            wrapMode:Text.WordWrap
                        }
                    }
                    Text {
                        text:"✕"
                        color:textMuted
                        font.pixelSize:12
                        Layout.alignment:Qt.AlignVCenter
                        MouseArea {
                            anchors.fill:parent
                            cursorShape:Qt.PointingHandCursor
                            onClicked:{
                                pill.mode="idle"
                                returnTimer.stop()
                            }
                        }
                    }
                }
            }

            // ── MEDIA CONTROLLER VIEW ─────────────────────────────────────────
            Item {
                anchors.fill:parent
                opacity: pill.mode==="media"?1:0
                visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "media") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "media") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                RowLayout {
                    anchors.fill:parent
                    anchors.margins:12
                    spacing:12

                    Rectangle {
                        width:70
                        height:70
                        radius:14
                        Layout.alignment:Qt.AlignVCenter
                        color:Qt.rgba(accent.r, accent.g, accent.b, 0.14)
                        border.color:Qt.rgba(accent.r, accent.g, accent.b, 0.3)
                        border.width:1
                        clip:true

                        Image {
                            anchors.fill:parent
                            anchors.margins:2
                            visible: mediaArtUrl !== ""
                            source: mediaArtUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            sourceSize: Qt.size(140, 140)
                        }
                        Row {
                            visible: mediaArtUrl === ""
                            anchors.centerIn:parent
                            spacing:3
                            Repeater {
                                model:8
                                delegate: Rectangle {
                                    width:4
                                    radius:2
                                    color: {
                                        let colors = [accent, accentTeal, accentGreen, accentYellow, accentRed, accentGlow, accentTeal, accent]
                                        return colors[index % colors.length]
                                    }
                                    anchors.verticalCenter:parent.verticalCenter
                                    height:4
                                    SequentialAnimation on height {
                                        running:isPlaying
                                        loops:Animation.Infinite
                                        NumberAnimation {
                                            to:5+(index*5+3)%20
                                            duration:120+(index*60+25)%200
                                            easing.type:Easing.InOutSine
                                        }
                                        NumberAnimation {
                                            to:3
                                            duration:100+(index*50+15)%180
                                            easing.type:Easing.InOutSine
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth:true
                        spacing:3
                        Text {
                            Layout.fillWidth:true
                            text:mediaTitle||"Nothing playing"
                            color:textPrimary
                            font.pixelSize:13
                            font.bold:true
                            elide:Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth:true
                            text:mediaArtist
                            color:textMuted
                            font.pixelSize:10
                            elide:Text.ElideRight
                            visible: mediaArtist !== ""
                        }

                        RowLayout {
                            Layout.fillWidth:true
                            spacing:6
                            visible: mediaCanSeek && mediaLength > 0
                            Text {
                                text: fmtTime(mediaSeekDragging ? mediaSeekPreview * mediaLength : mediaPosition)
                                color:textMuted
                                font.pixelSize:8
                            }
                            Rectangle {
                                id: seekTrack
                                Layout.fillWidth:true
                                height:4
                                radius:2
                                color:theme.surfaceContainerLowest
                                Rectangle {
                                    width: parent.width * (mediaLength > 0 ? Math.max(0, Math.min(1, (mediaSeekDragging ? mediaSeekPreview : mediaPosition) / mediaLength)) : 0)
                                    height: parent.height
                                    radius: parent.radius
                                    color: accent
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.topMargin: -7
                                    anchors.bottomMargin: -7
                                    cursorShape: Qt.SizeHorCursor
                                    function applySeek(mx) {
                                        mediaSeekPreview = Math.max(0, Math.min(1, mx / seekTrack.width))
                                        mediaSeekDragging = true
                                    }
                                    onPressed: (m) => applySeek(m.x)
                                    onPositionChanged: (m) => { if (pressed) applySeek(m.x) }
                                    onReleased: {
                                        mediaSeekTo(mediaSeekPreview * mediaLength)
                                        mediaSeekDragging = false
                                    }
                                }
                            }
                            Text {
                                text: fmtTime(mediaLength)
                                color:textMuted
                                font.pixelSize:8
                            }
                        }

                        Row {
                            spacing:4
                            visible: Mpris.players.values.length > 1
                            Repeater {
                                model: Mpris.players
                                delegate: Rectangle {
                                    required property var modelData
                                    height:14
                                    radius:7
                                    width: playerLabel.implicitWidth + 12
                                    color: modelData.dbusName === (activePlayer ? activePlayer.dbusName : "") ? Qt.rgba(accent.r,accent.g,accent.b,0.22) : "transparent"
                                    border.width:1
                                    border.color: modelData.dbusName === (activePlayer ? activePlayer.dbusName : "") ? accent : theme.outlineVariant
                                    Text {
                                        id: playerLabel
                                        anchors.centerIn: parent
                                        text: (modelData.identity || "player").slice(0, 12)
                                        color: modelData.dbusName === (activePlayer ? activePlayer.dbusName : "") ? accent : textMuted
                                        font.pixelSize:7
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: { preferredPlayerId = modelData.dbusName; syncMedia() }
                                    }
                                }
                            }
                        }
                    }

                    Row {
                        spacing:14
                        Layout.alignment:Qt.AlignVCenter
                        Text {
                            text:"⏮"
                            font.pixelSize:16
                            color:textPrimary
                            MouseArea {
                                anchors.fill:parent
                                cursorShape:Qt.PointingHandCursor
                                onClicked: mediaPrevTrack()
                            }
                        }
                        Text {
                            text:isPlaying?"⏸":"▶"
                            font.pixelSize:18
                            color:accent
                            MouseArea {
                                anchors.fill:parent
                                cursorShape:Qt.PointingHandCursor
                                onClicked: mediaTogglePlay()
                            }
                        }
                        Text {
                            text:"⏭"
                            font.pixelSize:16
                            color:textPrimary
                            MouseArea {
                                anchors.fill:parent
                                cursorShape:Qt.PointingHandCursor
                                onClicked: mediaNextTrack()
                            }
                        }
                        Text {
                            text:"✕"
                            font.pixelSize:12
                            color:textMuted
                            MouseArea {
                                anchors.fill:parent
                                cursorShape:Qt.PointingHandCursor
                                onClicked:{
                                    pill.mode="idle"
                                    returnTimer.stop()
                                }
                            }
                        }
                    }
                }
            }

            // ── CONTROL CENTER PANEL ──────────────────────────────────────────
            Item {
                anchors.fill:parent; opacity: pill.mode==="control"?1:0; visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "control") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "control") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                ColumnLayout {
                    id: ccLayout
                    anchors.fill:parent; anchors.margins:16; spacing:12
                    onImplicitHeightChanged: pill.ccContentH = implicitHeight

                    // ── header ──
                    RowLayout {
                        Layout.fillWidth:true; spacing:8
                        ColumnLayout {
                            spacing:1
                            Text { text:"Control Center"; color:textPrimary; font.pixelSize:13; font.bold:true }
                            Text { text:dateStr; color:textMuted; font.pixelSize:9 }
                        }
                        Item { Layout.fillWidth:true }
                        Rectangle {
                            visible: batteryLevel >= 0
                            implicitWidth: battRow.implicitWidth + 16
                            implicitHeight: 22
                            radius: 11
                            color: Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.45)
                            border.width: 1
                            border.color: batteryLevel <= 20 ? Qt.rgba(accentRed.r, accentRed.g, accentRed.b, 0.5) : Qt.rgba(theme.outlineVariant.r, theme.outlineVariant.g, theme.outlineVariant.b, 0.25)
                            Row {
                                id: battRow
                                anchors.centerIn: parent
                                spacing: 4
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: batteryCharging ? "󰂄" : batteryLevel > 80 ? "󰁹" : batteryLevel > 60 ? "󰂀" : batteryLevel > 40 ? "󰁾" : batteryLevel > 20 ? "󰁼" : "󰁺"
                                    color: batteryLevel <= 20 ? accentRed : textMuted
                                    font.pixelSize: 11
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: batteryLevel + "%"
                                    color: batteryLevel <= 20 ? accentRed : textPrimary
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            }
                        }
                        Rectangle {
                            width: 22; height: 22; radius: 11
                            color: ccCloseHover.hovered ? Qt.rgba(accent.r, accent.g, accent.b, 0.16) : "transparent"
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Text {
                                anchors.centerIn: parent
                                text: "✕"
                                color: ccCloseHover.hovered ? accent : textMuted
                                font.pixelSize: 11
                                font.bold: true
                            }
                            HoverHandler { id: ccCloseHover }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pill.mode = "idle" }
                        }
                    }

                    // ── quick toggles ──
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 8
                        rowSpacing: 8
                        Repeater {
                            model: [
                                { icon:"󰤨", offIcon:"󰤭", label:"Wi-Fi", sub: wifiConnected ? wifiSSID : (Networking.wifiEnabled ? "On" : "Off"), on: Networking.wifiEnabled },
                                { icon:"󰂯", offIcon:"󰂯", label:"Bluetooth", sub: bluetoothOn ? "On" : "Off", on: bluetoothOn },
                                { icon:"󰃞", offIcon:"󰃞", label:"Night Light", sub: nightLightOn ? "Warm 4500K" : "Off", on: nightLightOn },
                                { icon:"🔕", offIcon:"🔔", label:"Do Not Disturb", sub: dndOn ? "Silenced" : "Off", on: dndOn }
                            ]
                            delegate: Rectangle {
                                id: ccTile
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredWidth: (ccLayout.width - 8) / 2
                                Layout.preferredHeight: 52
                                radius: 13
                                color: modelData.on
                                    ? (ccTileHover.hovered ? Qt.rgba(accent.r, accent.g, accent.b, 0.26) : Qt.rgba(accent.r, accent.g, accent.b, 0.15))
                                    : (ccTileHover.hovered ? Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.6) : Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.3))
                                border.width: 1
                                border.color: modelData.on ? Qt.rgba(accent.r, accent.g, accent.b, 0.45) : "transparent"
                                scale: ccTileMouse.pressed ? 0.96 : 1.0
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutQuad } }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: parent.radius
                                    gradient: Gradient {
                                        GradientStop { position:0;   color: Qt.rgba(1,1,1,0.10) }
                                        GradientStop { position:0.6; color: Qt.rgba(1,1,1,0.015) }
                                        GradientStop { position:1;   color: Qt.rgba(0,0,0,0.06) }
                                    }
                                }

                                HoverHandler { id: ccTileHover }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 9
                                    Rectangle {
                                        width: 28; height: 28; radius: 9
                                        color: modelData.on ? Qt.rgba(accent.r, accent.g, accent.b, 0.25) : Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.7)
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.on ? modelData.icon : modelData.offIcon
                                            color: modelData.on ? accent : textMuted
                                            font.pixelSize: modelData.label === "Do Not Disturb" ? 12 : 14
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.label
                                            color: modelData.on ? textPrimary : textMuted
                                            font.pixelSize: 10
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.sub
                                            color: textMuted
                                            font.pixelSize: 8
                                            elide: Text.ElideRight
                                        }
                                    }
                                    Rectangle {
                                        width: 6; height: 6; radius: 3
                                        color: modelData.on ? accent : "transparent"
                                        border.width: modelData.on ? 0 : 1
                                        border.color: theme.outlineVariant
                                    }
                                }
                                MouseArea {
                                    id: ccTileMouse
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: (m) => {
                                        if (m.button === Qt.RightButton) {
                                            if (index === 0) connectivityPanel.openSection("wifi")
                                            else if (index === 1) connectivityPanel.openSection("bt")
                                            return
                                        }
                                        if (index === 0) toggleWifi()
                                        else if (index === 1) toggleBluetooth()
                                        else if (index === 2) toggleNightLight()
                                        else dndOn = !dndOn
                                    }
                                }
                            }
                        }
                    }

                    // ── connectivity managers ──
                    ConnectivityPanel {
                        id: connectivityPanel
                        active: pill.mode === "control"
                        accent: accent
                        textPrimary: textPrimary
                        textMuted: textMuted
                        trackColor: theme.surfaceContainerHighest
                        outlineColor: theme.outlineVariant
                        bgColor: theme.surfaceContainerLowest
                        dangerColor: accentRed
                        successColor: accentGreen
                    }

                    // ── sliders ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 9

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Rectangle {
                                width: 24; height: 24; radius: 8
                                color: volIconHover.hovered ? Qt.rgba(accent.r, accent.g, accent.b, 0.16) : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: isMuted ? "🔇" : "🔊"
                                    font.pixelSize: 12
                                    opacity: isMuted ? 0.65 : 1.0
                                }
                                HoverHandler { id: volIconHover }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        volMute.command = ["bash", "-c", "PATH=/run/wrappers/bin:/run/current-system/sw/bin:$PATH wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"]
                                        volMute.running = true
                                    }
                                }
                            }
                            Rectangle {
                                id: volTrack
                                Layout.fillWidth: true
                                implicitHeight: 8
                                radius: 4
                                color: theme.surfaceContainerLowest
                                border.width: 1
                                border.color: Qt.rgba(theme.outlineVariant.r, theme.outlineVariant.g, theme.outlineVariant.b, 0.2)
                                Rectangle {
                                    width: Math.max(0, volTrack.width * (isMuted ? 0 : volumeLevel))
                                    height: parent.height
                                    radius: parent.radius
                                    color: isMuted ? theme.outline : accent
                                    Behavior on width { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                                }
                                Rectangle {
                                    visible: !isMuted
                                    width: 12; height: 12; radius: 6
                                    color: accent
                                    border.width: 2
                                    border.color: theme.surfaceContainerLowest
                                    x: Math.max(-6, Math.min(volTrack.width - 6, volTrack.width * volumeLevel - 6))
                                    anchors.verticalCenter: parent.verticalCenter
                                    Behavior on x { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.topMargin: -8
                                    anchors.bottomMargin: -8
                                    cursorShape: Qt.SizeHorCursor
                                    function apply(mx) {
                                        let v = Math.max(0, Math.min(1, mx / volTrack.width))
                                        volumeLevel = v
                                        volSet.command = ["bash", "-c", "PATH=/run/wrappers/bin:/run/current-system/sw/bin:$PATH wpctl set-volume @DEFAULT_AUDIO_SINK@ " + Math.round(v * 100) + "%"]
                                        volSet.running = true
                                    }
                                    onPressed: (m) => apply(m.x)
                                    onPositionChanged: (m) => { if (pressed) apply(m.x) }
                                }
                            }
                            Text {
                                Layout.preferredWidth: 34
                                horizontalAlignment: Text.AlignRight
                                text: isMuted ? "muted" : Math.round(volumeLevel * 100) + "%"
                                color: isMuted ? textMuted : accent
                                font.pixelSize: 9
                                font.bold: true
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Rectangle {
                                width: 24; height: 24; radius: 8
                                color: brightIconHover.hovered ? Qt.rgba(accentYellow.r, accentYellow.g, accentYellow.b, 0.16) : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Text {
                                    anchors.centerIn: parent
                                    text: "☀️"
                                    font.pixelSize: 12
                                }
                                HoverHandler { id: brightIconHover }
                            }
                            Rectangle {
                                id: brightTrack
                                Layout.fillWidth: true
                                implicitHeight: 8
                                radius: 4
                                color: theme.surfaceContainerLowest
                                border.width: 1
                                border.color: Qt.rgba(theme.outlineVariant.r, theme.outlineVariant.g, theme.outlineVariant.b, 0.2)
                                Rectangle {
                                    width: Math.max(0, brightTrack.width * brightness)
                                    height: parent.height
                                    radius: parent.radius
                                    color: accentYellow
                                    Behavior on width { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                                }
                                Rectangle {
                                    width: 12; height: 12; radius: 6
                                    color: accentYellow
                                    border.width: 2
                                    border.color: theme.surfaceContainerLowest
                                    x: Math.max(-6, Math.min(brightTrack.width - 6, brightTrack.width * brightness - 6))
                                    anchors.verticalCenter: parent.verticalCenter
                                    Behavior on x { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.topMargin: -8
                                    anchors.bottomMargin: -8
                                    cursorShape: Qt.SizeHorCursor
                                    function apply(mx) {
                                        let v = Math.max(0.01, Math.min(1, mx / brightTrack.width))
                                        brightness = v
                                        brightSet.command = ["bash", "-c", "PATH=/run/wrappers/bin:/run/current-system/sw/bin:$PATH brightnessctl set " + Math.round(v * 100) + "%"]
                                        brightSet.running = true
                                    }
                                    onPressed: (m) => apply(m.x)
                                    onPositionChanged: (m) => { if (pressed) apply(m.x) }
                                }
                            }
                            Text {
                                Layout.preferredWidth: 34
                                horizontalAlignment: Text.AlignRight
                                text: Math.round(brightness * 100) + "%"
                                color: accentYellow
                                font.pixelSize: 9
                                font.bold: true
                            }
                        }
                    }

                    AudioExtras {
                        accent: accent
                        textPrimary: textPrimary
                        textMuted: textMuted
                        trackColor: theme.surfaceContainerHighest
                        outlineColor: theme.outlineVariant
                        bgColor: theme.surfaceContainerLowest
                    }

                    // ── media card ──
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: mediaTitle !== "" ? 54 : 0
                        visible: mediaTitle !== ""
                        radius: 14
                        color: Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.35)
                        border.width: 1
                        border.color: Qt.rgba(accent.r, accent.g, accent.b, 0.18)
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 9
                            spacing: 9
                            Rectangle {
                                width: 34; height: 34; radius: 10
                                color: Qt.rgba(accent.r, accent.g, accent.b, 0.18)
                                clip: true
                                Image {
                                    anchors.fill: parent
                                    visible: mediaArtUrl !== ""
                                    source: mediaArtUrl
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    sourceSize: Qt.size(68, 68)
                                }
                                Row {
                                    anchors.centerIn: parent
                                    spacing: 2
                                    visible: mediaArtUrl === ""
                                    Repeater {
                                        model: 3
                                        delegate: Rectangle {
                                            width: 3
                                            radius: 1.5
                                            color: accent
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: isPlaying ? 5 : 4
                                            SequentialAnimation on height {
                                                running: isPlaying
                                                loops: Animation.Infinite
                                                NumberAnimation { to: 4 + (index * 4 + 3) % 8; duration: 140 + (index * 60 + 25) % 160; easing.type: Easing.InOutSine }
                                                NumberAnimation { to: 3; duration: 120 + (index * 50 + 15) % 140; easing.type: Easing.InOutSine }
                                            }
                                        }
                                    }
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Text {
                                    Layout.fillWidth: true
                                    text: mediaTitle
                                    color: textPrimary
                                    font.pixelSize: 11
                                    font.bold: true
                                    elide: Text.ElideRight
                                }
                                Text {
                                    Layout.fillWidth: true
                                    visible: mediaArtist !== ""
                                    text: mediaArtist
                                    color: textMuted
                                    font.pixelSize: 9
                                    elide: Text.ElideRight
                                }
                            }
                            Row {
                                spacing: 2
                                Layout.alignment: Qt.AlignVCenter
                                Rectangle {
                                    width: 24; height: 24; radius: 12
                                    color: mPrevHover.hovered ? Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.7) : "transparent"
                                    Behavior on color { ColorAnimation { duration: 100 } }
                                    Text { anchors.centerIn: parent; text: "⏮"; color: textPrimary; font.pixelSize: 10 }
                                    HoverHandler { id: mPrevHover }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mediaPrevTrack() }
                                }
                                Rectangle {
                                    width: 28; height: 28; radius: 14
                                    color: mPlayHover.hovered ? Qt.rgba(accent.r, accent.g, accent.b, 0.9) : accent
                                    Behavior on color { ColorAnimation { duration: 100 } }
                                    Text { anchors.centerIn: parent; text: isPlaying ? "⏸" : "▶"; color: theme.surfaceContainerLowest; font.pixelSize: 11; font.bold: true }
                                    HoverHandler { id: mPlayHover }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mediaTogglePlay() }
                                }
                                Rectangle {
                                    width: 24; height: 24; radius: 12
                                    color: mNextHover.hovered ? Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.7) : "transparent"
                                    Behavior on color { ColorAnimation { duration: 100 } }
                                    Text { anchors.centerIn: parent; text: "⏭"; color: textPrimary; font.pixelSize: 10 }
                                    HoverHandler { id: mNextHover }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: mediaNextTrack() }
                                }
                            }
                        }
                    }

                    // ── system stats (when nothing playing) ──
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        visible: mediaTitle === ""
                        Repeater {
                            model: [
                                { l:"CPU", v:cpuUsage, c:accentRed },
                                { l:"RAM", v:memUsage, c:accentTeal },
                                { l:"BAT", v:Math.max(0, batteryLevel), c:accentGreen }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: (ccLayout.width - 16) / 3
                                Layout.preferredHeight: 44
                                radius: 12
                                color: Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.3)
                                border.width: 1
                                border.color: Qt.rgba(theme.outlineVariant.r, theme.outlineVariant.g, theme.outlineVariant.b, 0.18)
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 9
                                    spacing: 3
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 4
                                        Text { Layout.fillWidth: true; text: modelData.l; color: textMuted; font.pixelSize: 8; font.bold: true }
                                        Text {
                                            text: (modelData.l === "BAT" && batteryLevel < 0) ? "—" : modelData.v + "%"
                                            color: modelData.c
                                            font.pixelSize: 9
                                            font.bold: true
                                        }
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 4
                                        radius: 2
                                        color: theme.surfaceContainerLowest
                                        Rectangle {
                                            width: parent.width * ((modelData.l === "BAT" && batteryLevel < 0) ? 0 : Math.min(1, modelData.v / 100))
                                            height: parent.height
                                            radius: 2
                                            color: modelData.c
                                            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── notifications ──
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { text: "Notifications"; color: textPrimary; font.pixelSize: 10; font.bold: true }
                            Rectangle {
                                visible: notificationList.length > 0
                                width: 16; height: 16; radius: 8
                                color: Qt.rgba(accent.r, accent.g, accent.b, 0.15)
                                Text { anchors.centerIn: parent; text: notificationList.length; color: accent; font.pixelSize: 8; font.bold: true }
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                visible: notificationList.length > 0
                                implicitWidth: clearLabel.implicitWidth + 16
                                implicitHeight: 20
                                radius: 10
                                color: clearHover.hovered ? Qt.rgba(accentRed.r, accentRed.g, accentRed.b, 0.22) : Qt.rgba(accentRed.r, accentRed.g, accentRed.b, 0.12)
                                Behavior on color { ColorAnimation { duration: 120 } }
                                Text { id: clearLabel; anchors.centerIn: parent; text: "Clear all"; color: accentRed; font.pixelSize: 8; font.bold: true }
                                HoverHandler { id: clearHover }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: clearNotifications() }
                            }
                        }
                        Repeater {
                            model: notificationList.slice(0, 2)
                            delegate: Rectangle {
                                id: notifDelegate
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.preferredHeight: modelData.actions && modelData.actions.length > 0 ? 64 : (modelData.body ? 48 : 40)
                                radius: 11
                                color: notifHover.hovered ? Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.6) : Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.3)
                                border.width: 1
                                border.color: modelData.urgency >= 2 ? Qt.rgba(accentRed.r, accentRed.g, accentRed.b, 0.45) : Qt.rgba(accent.r, accent.g, accent.b, 0.12)
                                Behavior on color { ColorAnimation { duration: 120 } }
                                HoverHandler { id: notifHover }
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 8
                                    Rectangle {
                                        width: 26; height: 26; radius: 8
                                        color: Qt.rgba(accent.r, accent.g, accent.b, 0.16)
                                        Image {
                                            anchors.fill: parent; anchors.margins: 4
                                            visible: resolveIcon(modelData.appIcon) !== ""
                                            source: resolveIcon(modelData.appIcon)
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            visible: resolveIcon(modelData.appIcon) === ""
                                            text: "🔔"; font.pixelSize: 10
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text {
                                                Layout.fillWidth: true
                                                text: (modelData.appName ? modelData.appName + " · " : "") + (modelData.summary || "Notification")
                                                color: modelData.urgency >= 2 ? accentRed : textPrimary
                                                font.pixelSize: 9
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }
                                            Rectangle {
                                                visible: (modelData.count || 1) > 1
                                                implicitWidth: countLabel.implicitWidth + 8
                                                height: 12
                                                radius: 6
                                                color: Qt.rgba(accent.r, accent.g, accent.b, 0.15)
                                                Text { id: countLabel; anchors.centerIn: parent; text: "×" + modelData.count; color: accent; font.pixelSize: 7; font.bold: true }
                                            }
                                            Text {
                                                visible: !!modelData.time
                                                text: modelData.time || ""
                                                color: textMuted
                                                font.pixelSize: 7
                                            }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            visible: (modelData.body || "") !== ""
                                            text: modelData.body || ""
                                            color: textMuted
                                            font.pixelSize: 8
                                            elide: Text.ElideRight
                                        }
                                        Row {
                                            spacing: 4
                                            visible: modelData.actions && modelData.actions.length > 0
                                            Repeater {
                                                model: modelData.actions || []
                                                delegate: Rectangle {
                                                    required property var modelData
                                                    height: 16
                                                    radius: 8
                                                    width: actionLabel.implicitWidth + 12
                                                    color: Qt.rgba(accent.r, accent.g, accent.b, 0.16)
                                                    border.width: 1
                                                    border.color: Qt.rgba(accent.r, accent.g, accent.b, 0.35)
                                                    Text { id: actionLabel; anchors.centerIn: parent; text: modelData.text || "Action"; color: accent; font.pixelSize: 7; font.bold: true }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            try { modelData.action.invoke() } catch (e) {}
                                                            dismissNotif(notifDelegate.index)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    Rectangle {
                                        width: 20; height: 20; radius: 10
                                        color: dismissHover.hovered ? Qt.rgba(accentRed.r, accentRed.g, accentRed.b, 0.2) : "transparent"
                                        Behavior on color { ColorAnimation { duration: 100 } }
                                        Text { anchors.centerIn: parent; text: "✕"; color: dismissHover.hovered ? accentRed : textMuted; font.pixelSize: 9 }
                                        HoverHandler { id: dismissHover }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: dismissNotif(notifDelegate.index)
                                        }
                                    }
                                }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: notificationList.length === 0 ? 40 : 0
                            visible: notificationList.length === 0
                            radius: 11
                            color: Qt.rgba(theme.surfaceContainerHighest.r, theme.surfaceContainerHighest.g, theme.surfaceContainerHighest.b, 0.22)
                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                Text { text: "🔔"; font.pixelSize: 10; opacity: 0.5 }
                                Text { text: "You're all caught up"; color: textMuted; font.pixelSize: 9 }
                            }
                        }
                    }
                }
            }

            // ── DASHBOARD PANEL ───────────────────────────────────────────────
            Item {
                anchors.fill:parent; opacity: pill.mode==="dashboard"?1:0; visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "dashboard") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "dashboard") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                ColumnLayout {
                    anchors.fill:parent; anchors.margins:16; spacing:10
                    RowLayout {
                        Layout.fillWidth:true
                        ColumnLayout {
                            spacing:2
                            Text {
                                text:timeStr
                                color:textPrimary
                                font.pixelSize:36
                                font.bold:true
                            }
                            Text {
                                text:dateStr
                                color:accent
                                font.pixelSize:12
                            }
                        }
                        Item { Layout.fillWidth:true }
                        ColumnLayout {
                            spacing:4
                            Repeater {
                                model:[
                                    {l:"CPU", v:cpuUsage, c:accentRed},
                                    {l:"RAM", v:memUsage, c:accentTeal},
                                    {l:"BAT", v:Math.max(0,batteryLevel), c:accentGreen}
                                ]
                                delegate: Row {
                                    required property var modelData; spacing:6; Text { text:modelData.l; color:textMuted; font.pixelSize:9; width:22 }
                                    Rectangle { width:80; height:4; radius:2; color:theme.surfaceContainerLowest; anchors.verticalCenter:parent.verticalCenter; Rectangle { width:parent.width*Math.min(1,modelData.v/100); height:parent.height; radius:parent.radius; color:modelData.c } }
                                    Text { text:modelData.v+"%"; color:textMuted; font.pixelSize:9; width:26 }
                                }
                            }
                            Row {
                                spacing:6
                                Text { text:wifiConnected?"󰤨":"󰤭"; font.pixelSize:12; color:wifiConnected?accentGreen:textMuted }
                                Text { text:wifiConnected?wifiSSID:"Off"; color:textMuted; font.pixelSize:9; anchors.verticalCenter:parent.verticalCenter }
                            }
                        }
                        Text {
                            text:"✕"
                            color:textMuted
                            font.pixelSize:12
                            MouseArea { anchors.fill:parent; cursorShape:Qt.PointingHandCursor; onClicked:pill.mode="idle" }
                        }
                    }
                    Item {
                        Layout.fillWidth:true
                        Layout.fillHeight:true
                        ColumnLayout {
                            anchors.fill:parent
                            spacing:4
                            Row {
                                spacing:0
                                Layout.fillWidth:true
                                Repeater {
                                    model:["Su","Mo","Tu","We","Th","Fr","Sa"]
                                    delegate: Text { width:(pill.targetW-32)/7; text:modelData; color:textMuted; font.pixelSize:9; horizontalAlignment:Text.AlignHCenter }
                                }
                            }
                            Grid {
                                columns:7; spacing:0; Layout.fillWidth:true; property int dispMonth: new Date().getMonth(); property int dispYear: new Date().getFullYear()
                                property var calDays: { let arr=[]; let d=new Date(dispYear,dispMonth,1); let last=new Date(dispYear,dispMonth+1,0).getDate(); for(let i=0;i<d.getDay();i++) arr.push(0); for(let i=1;i<=last;i++) arr.push(i); return arr }
                                Repeater {
                                    model: parent.calDays
                                    delegate: Rectangle {
                                        required property int modelData; required property int index; width:(pill.targetW-32)/7; height:24; radius:5; color: isToday?"transparent":"transparent"
                                        property bool isToday: { let t=new Date(); return modelData===t.getDate() && parent.dispMonth===t.getMonth() && parent.dispYear===t.getFullYear(); }
                                        Text { anchors.centerIn:parent; text:modelData>0?modelData:""; color:parent.isToday?accent:textPrimary; font.pixelSize:10; font.bold:parent.isToday }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── WALLPAPERS PANEL ──────────────────────────────────────────────
            Item {
                anchors.fill:parent; opacity: pill.mode==="wallpapers"?1:0; visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "wallpapers") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "wallpapers") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                ColumnLayout {
                    anchors.fill:parent; anchors.margins:14; spacing:10
                    RowLayout {
                        Layout.fillWidth:true
                        Text { text:"Wallpapers"; color:textPrimary; font.pixelSize:13; font.bold:true; Layout.fillWidth:true }
                        Rectangle {
                            implicitWidth: 28; implicitHeight: 28; radius: 8
                            color: theme.surfaceContainerHighest; border.width: 1; border.color: theme.outlineVariant
                            MouseArea { anchors.fill:parent; cursorShape:Qt.PointingHandCursor; onClicked: refreshWallpapers() }
                            Text { anchors.centerIn:parent; text:"↻"; color:textPrimary; font.pixelSize:12; font.bold:true }
                        }
                        Text { text:"✕"; color:textMuted; font.pixelSize:12; MouseArea { anchors.fill:parent; cursorShape:Qt.PointingHandCursor; onClicked:pill.mode="idle" } }
                    }
                    GridView {
                        Layout.fillWidth:true; Layout.fillHeight:true; cellWidth:90; cellHeight:70; clip:true; model:wallpapers
                        delegate: Rectangle {
                            required property string modelData; required property int index; width:86; height:66; radius:10; clip:true; border.color:wallpaperPath===modelData?accent:"transparent"; border.width:2
                            Image {
                                anchors.fill:parent
                                anchors.margins:2
                                source: "file://" + encodeURI(modelData).replace(/%2F/g,"/")
                                fillMode:Image.PreserveAspectCrop
                                smooth:false
                                asynchronous:true
                                cache:false
                                sourceSize: Qt.size(172, 132)
                            }
                            MouseArea { anchors.fill:parent; cursorShape:Qt.PointingHandCursor; onClicked: { selectWallpaperPreset(modelData) } }
                        }
                    }
                }
            }

            Item {
                id: clipboardPanel
                anchors.fill:parent; opacity: pill.mode==="clipboard"?1:0; visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "clipboard") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "clipboard") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                focus: pill.mode==="clipboard"
                Keys.onPressed: (e) => clipboardContent.handleKey(e)

                ClipboardPanel {
                    id: clipboardContent
                    anchors.fill: parent
                    accent: accent
                    textPrimary: textPrimary
                    textMuted: textMuted
                    surfaceColor: surface
                    trackColor: theme.surfaceContainerHighest
                    outlineColor: theme.outlineVariant
                    onCloseRequested: { pill.mode = "idle"; returnTimer.stop() }
                }
            }

            Item {
                id: powerPanel
                anchors.fill:parent; opacity: pill.mode==="power"?1:0; visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "power") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "power") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                focus: pill.mode==="power"
                Keys.onPressed: (e) => powerContent.handleKey(e)

                PowerMenu {
                    id: powerContent
                    anchors.fill: parent
                    accent: accent
                    textPrimary: textPrimary
                    textMuted: textMuted
                    surfaceColor: surface
                    trackColor: theme.surfaceContainerHighest
                    outlineColor: theme.outlineVariant
                    dangerColor: accentRed
                    onCloseRequested: { pill.mode = "idle"; returnTimer.stop() }
                }
            }

            Item {
                id: schemePanel
                anchors.fill:parent; opacity: pill.mode==="scheme"?1:0; visible:opacity>0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: (pill.mode === "scheme") ? 80 : 0 }
                        NumberAnimation {
                            duration: (pill.mode === "scheme") ? 220 : 120
                            easing.type: Easing.OutCubic
                        }
                    }
                }
                focus: pill.mode==="scheme"

                function moveCursor(dir) {
                    let idx = 0
                    for (let i = 0; i < schemes.length; i++) if (schemes[i].id === schemeCursor) { idx = i; break }
                    idx = (idx + dir + schemes.length) % schemes.length
                    schemeCursor = schemes[idx].id
                    schemeListView.positionViewAtIndex(idx, ListView.Center)
                }

                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Left || e.key === Qt.Key_Up || e.key === Qt.Key_H) {
                        moveCursor(-1); e.accepted = true
                    } else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down || e.key === Qt.Key_L) {
                        moveCursor(1); e.accepted = true
                    } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) {
                        setScheme(schemeCursor); e.accepted = true
                    } else if (e.key === Qt.Key_Tab) {
                        setMode(themeMode === "dark" ? "light" : "dark"); e.accepted = true
                    } else if (e.key === Qt.Key_A) {
                        autoTheme = !autoTheme
                        if (autoTheme) applyAutoTheme(true)
                        saveSettings()
                        e.accepted = true
                    } else if (e.key === Qt.Key_S) {
                        slideshowOn = !slideshowOn
                        saveSettings()
                        e.accepted = true
                    } else if (e.key === Qt.Key_Escape) {
                        pill.mode = "idle"; e.accepted = true
                    }
                }

                ColumnLayout {
                    anchors.fill:parent; anchors.margins:14; spacing:10
                    RowLayout {
                        Layout.fillWidth:true
                        Text { text:"Matugen scheme"; color:textPrimary; font.pixelSize:13; font.bold:true; Layout.fillWidth:true }
                        Text { text:"✕"; color:textMuted; font.pixelSize:12; MouseArea { anchors.fill:parent; cursorShape:Qt.PointingHandCursor; onClicked:pill.mode="idle" } }
                    }
                    Row {
                        spacing:8; Layout.fillWidth:true
                        Rectangle {
                            width:(pill.targetW-28-8)/2; height:28; radius:8
                            color:themeMode==="light"?Qt.rgba(accent.r,accent.g,accent.b,0.22):surface
                            border.color:themeMode==="light"?accent:theme.outlineVariant; border.width:1
                            Text { anchors.centerIn:parent; text:"Light"; color:themeMode==="light"?accent:textMuted; font.pixelSize:11; font.bold:true }
                            MouseArea { anchors.fill:parent; cursorShape:Qt.PointingHandCursor; onClicked:setMode("light") }
                        }
                        Rectangle {
                            width:(pill.targetW-28-8)/2; height:28; radius:8
                            color:themeMode==="dark"?Qt.rgba(accent.r,accent.g,accent.b,0.22):surface
                            border.color:themeMode==="dark"?accent:theme.outlineVariant; border.width:1
                            Text { anchors.centerIn:parent; text:"Dark"; color:themeMode==="dark"?accent:textMuted; font.pixelSize:11; font.bold:true }
                            MouseArea { anchors.fill:parent; cursorShape:Qt.PointingHandCursor; onClicked:setMode("dark") }
                        }
                    }
                    RowLayout {
                        spacing: 8; Layout.fillWidth: true
                        Rectangle {
                            Layout.fillWidth: true; height: 24; radius: 8
                            color: autoTheme ? Qt.rgba(accent.r, accent.g, accent.b, 0.22) : surface
                            border.color: autoTheme ? accent : theme.outlineVariant; border.width: 1
                            Row {
                                anchors.centerIn: parent; spacing: 4
                                Text { text: "🕒"; font.pixelSize: 9 }
                                Text { text: "Auto 07–19"; color: autoTheme ? accent : textMuted; font.pixelSize: 8; font.bold: true }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    autoTheme = !autoTheme
                                    if (autoTheme) applyAutoTheme(true)
                                    saveSettings()
                                }
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true; height: 24; radius: 8
                            color: slideshowOn ? Qt.rgba(accent.r, accent.g, accent.b, 0.22) : surface
                            border.color: slideshowOn ? accent : theme.outlineVariant; border.width: 1
                            Row {
                                anchors.centerIn: parent; spacing: 4
                                Text { text: "🖼"; font.pixelSize: 9 }
                                Text { text: "Slideshow"; color: slideshowOn ? accent : textMuted; font.pixelSize: 8; font.bold: true }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { slideshowOn = !slideshowOn; saveSettings() }
                            }
                        }
                        Rectangle {
                            visible: slideshowOn
                            width: 44; height: 24; radius: 8
                            color: Qt.rgba(accent.r, accent.g, accent.b, 0.12)
                            border.color: Qt.rgba(accent.r, accent.g, accent.b, 0.35); border.width: 1
                            Text { anchors.centerIn: parent; text: slideshowMinutes + "m"; color: accent; font.pixelSize: 8; font.bold: true }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    let opts = [15, 30, 60, 120]
                                    let i = opts.indexOf(slideshowMinutes)
                                    slideshowMinutes = opts[(i + 1) % opts.length]
                                    saveSettings()
                                }
                            }
                        }
                    }

                    ListView {
                        id: schemeListView; Layout.fillWidth: true; Layout.fillHeight: true; orientation: ListView.Horizontal; spacing: 8; clip: true; model: schemes
                        delegate: Rectangle {
                            required property var modelData
                            width: 92; height: 68; radius: 12
                            property bool isApplied: schemeType === modelData.id
                            property bool isCursor: schemeCursor === modelData.id
                            color: isApplied ? Qt.rgba(accent.r,accent.g,accent.b,0.22)
                                 : isCursor ? Qt.rgba(accent.r,accent.g,accent.b,0.10)
                                 : surface
                            border.color: isCursor ? accent : isApplied ? Qt.rgba(accent.r,accent.g,accent.b,0.45) : theme.outlineVariant
                            border.width: isCursor ? 2 : 1
                            Behavior on color { ColorAnimation { duration: 120 } }
                            Behavior on border.color { ColorAnimation { duration: 120 } }
                            ColumnLayout {
                                anchors.fill: parent; anchors.margins: 8; spacing: 6
                                Row {
                                    spacing: 4; Layout.alignment: Qt.AlignHCenter
                                    Rectangle { width: 12; height: 12; radius: 6; color: accent }
                                    Rectangle { width: 12; height: 12; radius: 6; color: accentDim }
                                    Rectangle { width: 12; height: 12; radius: 6; color: accentGlow }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label + (isApplied ? "  ✓" : "")
                                    color: isApplied ? accent : textPrimary
                                    font.pixelSize: 9
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { schemeCursor = modelData.id; setScheme(modelData.id) }
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "← → select · Enter apply · Tab light/dark · A auto · S slides · Esc close"
                        color: textMuted
                        font.pixelSize: 8
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }
        }
    }

    // ── SYSTEM TRAY NOTCH ─────────────────────────────────────────────────────
    TrayNotch {
        accent: accent
        textPrimary: textPrimary
        textMuted: textMuted
        bgColor: pillBg
        outlineColor: theme.outlineVariant
    }

    // ── STANDALONE OSD ────────────────────────────────────────────────────────
    PanelWindow {
        id: osdWin
        visible: osdWindowVisible && pill.mode === "idle" && !hovered
        implicitWidth: 230
        implicitHeight: 46
        anchors { top: false; left: false; right: false; bottom: true }
        margins.bottom: 48
        color: "transparent"

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "quickshell-osd"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
        BackgroundEffect.blurRegion: Region {
            item: osdCard
            radius: osdCard.radius
        }

        Osd {
            id: osdCard
            anchors.fill: parent
            opacity: showOsd ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            muted: isMuted
            isBrightness: osdType === "brightness"
            level: osdType === "brightness" ? brightness : volumeLevel
            accentColor: accent
            warnColor: accentYellow
            trackColor: theme.surfaceContainerHighest
            bgColor: theme.surfaceContainerHigh
            fgColor: textPrimary
            mutedColor: textMuted
        }
    }
}
