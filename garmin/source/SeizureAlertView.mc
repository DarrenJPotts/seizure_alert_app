using Toybox.Attention;
using Toybox.Complications;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Math;
using Toybox.System;
using Toybox.Time;
using Toybox.Timer;
using Toybox.WatchUi;

// Dot-matrix watch face: black, a status line at the top, a big red SOS disc
// inside a ring of dots, countdown digits that fill the ring, and an SOS-off
// face when SOS is off for this user on the phone. Button driven: SELECT
// starts the SOS countdown (and sends it early), MENU opens the other
// actions, and BACK twice cancels the countdown.
class SeizureAlertView extends WatchUi.View {
    const COUNTDOWN_SECONDS = 10;
    const RING_DOTS = 36;
    // Pure red: closest to the app's #D71921 on 64-colour MIP screens.
    const SOS_RED = Graphics.COLOR_RED;
    const DOT_OFF = Graphics.COLOR_DK_GRAY;
    const MUTED = Graphics.COLOR_LT_GRAY;

    var state = "loading";
    var detail = "Checking status";
    var alertId = null;
    var headsUpId = null;
    // False only when the server says SOS is off for this user. Missing
    // (older server) means on.
    var sosEnabled = true;
    var pairingDigits = [0, 0, 0, 0, 0, 0];
    var pairingIndex = 0;
    var countdown = 0;
    var countdownTimer = null;
    // When BACK was first pressed during the countdown; a second press
    // within CANCEL_WINDOW_MS cancels.
    var cancelArmedAt = null;
    const CANCEL_WINDOW_MS = 3000;

    function initialize() {
        View.initialize();
    }

    function onShow() {
        publishFaceStatus(0);
        if (!SeizureAlertApi.isPaired()) {
            state = "pairing";
            detail = "Enter the phone code";
            WatchUi.requestUpdate();
            return;
        }
        refreshStatus();
    }

    // SOS is off and nothing is open: the watch shows the SOS-off face and
    // ignores the SOS action.
    function isSosOff() {
        return !sosEnabled && state.equals("ready");
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var width = dc.getWidth();
        var height = dc.getHeight();

        if (state.equals("pairing")) {
            drawHeader(dc, width, height, "SEIZURE ALERT", "PAIR");
            drawPairing(dc, width, height);
            return;
        }
        if (state.equals("countdown")) {
            drawCountdown(dc, width, height);
            return;
        }
        if (state.equals("sos")) {
            drawSent(dc, width, height);
            return;
        }
        if (isSosOff()) {
            drawSosOff(dc, width, height);
            return;
        }
        if (state.equals("ready")) {
            drawReady(dc, width, height);
            return;
        }
        if (state.equals("headsUp")) {
            drawHeader(dc, width, height, "SOS", "HEADS UP");
            drawCentred(dc, width, height * 0.40, Graphics.FONT_MEDIUM, Graphics.COLOR_WHITE, "Heads Up on");
            drawCentred(dc, width, height * 0.58, Graphics.FONT_XTINY, MUTED, "Your circle is waiting");
            drawCentred(dc, width, height * 0.76, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, "SELECT: I'm safe");
            return;
        }
        // loading / offline
        drawHeader(dc, width, height, "SOS", state.equals("offline") ? "CHECK PHONE" : "CHECKING");
        drawCentred(dc, width, height * 0.44, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, detail);
        drawCentred(dc, width, height * 0.76, Graphics.FONT_XTINY, MUTED, "SELECT for actions");
    }

    // "SOS" (or another label) and a status word near the top edge. Round
    // screens clip the corners, so both sit on the centre line.
    function drawHeader(dc, width, height, label, status) {
        // Plain ASCII: watch fonts may not have a middle dot.
        drawCentred(dc, width, height * 0.08, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, label + "  " + status);
    }

    function drawCentred(dc, width, y, font, color, text) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(width / 2, y, font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    // A ring of dots, the first `lit` of them in red, clockwise from the top.
    function drawRing(dc, cx, cy, radius, count, lit, dotRadius) {
        for (var i = 0; i < count; i += 1) {
            var angle = -Math.PI / 2 + (i.toFloat() / count) * Math.PI * 2;
            var x = cx + radius * Math.cos(angle);
            var y = cy + radius * Math.sin(angle);
            dc.setColor(i < lit ? SOS_RED : DOT_OFF, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x.toNumber(), y.toNumber(), dotRadius);
        }
    }

    function ringRadius(width, height) {
        var side = width < height ? width : height;
        return side * 0.36;
    }

    function drawReady(dc, width, height) {
        drawHeader(dc, width, height, "SOS", "READY");
        var cx = width / 2;
        var cy = height * 0.50;
        var r = ringRadius(width, height);
        drawRing(dc, cx, cy, r, RING_DOTS, 0, 2);
        dc.setColor(SOS_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy.toNumber(), (r * 0.80).toNumber());
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, Graphics.FONT_LARGE, "SOS", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        drawCentred(dc, width, height * 0.88, Graphics.FONT_XTINY, MUTED, "SELECT for SOS");
    }

    function drawCountdown(dc, width, height) {
        drawCentred(dc, width, height * 0.08, Graphics.FONT_XTINY, MUTED, "SOS COUNTDOWN");
        var cx = width / 2;
        var cy = height * 0.46;
        var r = ringRadius(width, height) * 0.86;
        var lit = ((COUNTDOWN_SECONDS - countdown) * RING_DOTS) / COUNTDOWN_SECONDS;
        drawRing(dc, cx, cy, r, RING_DOTS, lit, 2);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, Graphics.FONT_NUMBER_HOT, countdown.format("%d"), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        drawCentred(dc, width, height * 0.80, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, cancelArmed() ? "BACK again cancels" : "BACK twice cancels");
        drawCentred(dc, width, height * 0.88, Graphics.FONT_XTINY, MUTED, "SELECT sends now");
    }

    function drawSent(dc, width, height) {
        // Red LED + "SOS SENT"; the server has the alert.
        dc.setColor(SOS_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(width / 2 - 52, (height * 0.08 + 9).toNumber(), 5);
        drawCentred(dc, width, height * 0.08, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, "SOS SENT");
        drawCentred(dc, width, height * 0.20, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, "I'm having");
        drawCentred(dc, width, height * 0.30, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, "a seizure");
        drawCentred(dc, width, height * 0.46, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, "Stay with me, time it");
        drawCentred(dc, width, height * 0.55, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, "Don't hold me down");
        drawCentred(dc, width, height * 0.64, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, "5+ min: call 112");
        drawCentred(dc, width, height * 0.80, Graphics.FONT_SMALL, Graphics.COLOR_WHITE, "SELECT: I'm OK");
    }

    function drawSosOff(dc, width, height) {
        drawHeader(dc, width, height, "ALERT", "SOS OFF");
        var cx = width / 2;
        var cy = height * 0.42;
        var r = ringRadius(width, height) * 0.82;
        drawRing(dc, cx, cy, r, 32, 0, 2);
        dc.setColor(DOT_OFF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawCircle(cx, cy.toNumber(), (r * 0.70).toNumber());
        dc.setPenWidth(1);
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, Graphics.FONT_LARGE, "OFF", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        drawCentred(dc, width, height * 0.72, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, "Alerts still come here");
        drawCentred(dc, width, height * 0.81, Graphics.FONT_XTINY, MUTED, "Turn on SOS in the");
        drawCentred(dc, width, height * 0.88, Graphics.FONT_XTINY, MUTED, "phone app");
    }

    function drawPairing(dc, width, height) {
        var code = "";
        for (var i = 0; i < pairingDigits.size(); i += 1) {
            code += pairingDigits[i].format("%d");
            if (i == pairingIndex) { code += "_"; }
            if (i < pairingDigits.size() - 1) { code += " "; }
        }
        drawCentred(dc, width, height * 0.34, Graphics.FONT_MEDIUM, Graphics.COLOR_WHITE, code);
        drawCentred(dc, width, height * 0.50, Graphics.FONT_XTINY, MUTED, detail);
        drawCentred(dc, width, height * 0.62, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, "UP/DOWN changes digit");
        drawCentred(dc, width, height * 0.72, Graphics.FONT_XTINY, Graphics.COLOR_WHITE, "SELECT confirms");
    }

    function pairingCode() {
        var value = "";
        for (var i = 0; i < pairingDigits.size(); i += 1) {
            value += pairingDigits[i].format("%d");
        }
        return value;
    }

    function changePairingDigit(delta) {
        pairingDigits[pairingIndex] = (pairingDigits[pairingIndex] + delta + 10) % 10;
        WatchUi.requestUpdate();
    }

    function acceptPairingDigit() {
        if (pairingIndex < 5) {
            pairingIndex += 1;
            WatchUi.requestUpdate();
            return;
        }
        state = "loading";
        detail = "Pairing watch";
        WatchUi.requestUpdate();
        SeizureAlertApi.pair(pairingCode(), method(:onPaired));
    }

    function onPaired(code, data) {
        if (code == 200) {
            refreshStatus();
        } else {
            state = "pairing";
            pairingIndex = 0;
            detail = "Code invalid or expired";
            WatchUi.requestUpdate();
        }
    }

    function refreshStatus() {
        state = "loading";
        detail = "Checking status";
        WatchUi.requestUpdate();
        SeizureAlertApi.status(method(:onStatus));
    }

    // JSON responses arrive as a Dictionary with String keys. The older
    // Symbol lookups are kept as a fallback.
    function field(data, name, symbol) {
        var value = data[name];
        return value != null ? value : data[symbol];
    }

    function onStatus(code, data) {
        var faceStatus = 0;
        if (code == 200 && data != null) {
            var next = field(data, "state", :state);
            state = next != null ? next : "offline";
            alertId = field(data, "alertId", :alertId);
            headsUpId = field(data, "headsUpId", :headsUpId);
            // Only an explicit false turns SOS off.
            sosEnabled = field(data, "sosEnabled", :sosEnabled) != false;
            switch (state) {
                case "ready": faceStatus = sosEnabled ? 1 : 4; break;
                case "headsUp": faceStatus = 2; break;
                case "sos": faceStatus = 3; break;
            }
            detail = state.equals("ready") ? "Alerts available" : "Tap SELECT for actions";
        } else {
            state = "offline";
            detail = "Phone service unavailable";
        }
        publishFaceStatus(faceStatus);
        WatchUi.requestUpdate();
    }

    function publishFaceStatus(status) {
        if (Toybox has :Complications && Complications has :updateComplication) {
            // Keep the snapshot timestamp and status in a single private value.
            var snapshot = (Time.now().value() / 60) * 10 + status;
            try {
                Complications.updateComplication(0, { :value => snapshot });
            } catch (e instanceof Lang.OperationNotAllowedException) {
                // The companion still works when the watch cannot publish.
            }
        }
    }

    // SELECT goes straight to the countdown from the ready or offline face.
    // Not while loading: that is also "Sending SOS".
    function canStartSos() {
        return sosEnabled && (state.equals("ready") || state.equals("offline"));
    }

    function backDuringCountdown() {
        var now = System.getTimer();
        if (cancelArmedAt != null && now - cancelArmedAt <= CANCEL_WINDOW_MS) {
            cancelArmedAt = null;
            cancelCountdown();
            return;
        }
        cancelArmedAt = now;
        WatchUi.requestUpdate();
    }

    function cancelArmed() {
        return cancelArmedAt != null && System.getTimer() - cancelArmedAt <= CANCEL_WINDOW_MS;
    }

    function startSosCountdown() {
        if (isSosOff()) { return; }
        state = "countdown";
        cancelArmedAt = null;
        countdown = COUNTDOWN_SECONDS;
        Attention.vibrate([new Attention.VibeProfile(80, 500)]);
        countdownTimer = new Timer.Timer();
        countdownTimer.start(method(:countdownTick), 1000, true);
        WatchUi.requestUpdate();
    }

    function countdownTick() as Void {
        countdown -= 1;
        if (countdown <= 0) { sendSos(); }
        WatchUi.requestUpdate();
    }

    function cancelCountdown() {
        if (countdownTimer != null) { countdownTimer.stop(); }
        refreshStatus();
    }

    function sendSos() {
        if (countdownTimer != null) { countdownTimer.stop(); }
        state = "loading";
        detail = "Sending SOS";
        publishFaceStatus(0);
        WatchUi.requestUpdate();
        SeizureAlertApi.action("sos", {}, method(:onAction));
    }

    function performAction(name, values) {
        state = "loading";
        detail = "Updating";
        publishFaceStatus(0);
        WatchUi.requestUpdate();
        SeizureAlertApi.action(name, values, method(:onAction));
    }

    function onAction(code, data) {
        if (code == 200) {
            Attention.vibrate([new Attention.VibeProfile(120, 800)]);
            refreshStatus();
        } else {
            state = "offline";
            detail = "Action was not sent";
            WatchUi.requestUpdate();
        }
    }
}
