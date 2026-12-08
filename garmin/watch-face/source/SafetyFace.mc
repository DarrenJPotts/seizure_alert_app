using Toybox.Application;
using Toybox.Complications;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.WatchUi;

class SafetyFaceApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [new SafetyFace()];
    }
}

class SafetyFace extends WatchUi.WatchFace {
    var sleeping = false;
    var statusId = null;

    function initialize() {
        WatchFace.initialize();
    }

    function onEnterSleep() {
        sleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() {
        sleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var clock = System.getClockTime();
        var is24Hour = System.getDeviceSettings().is24Hour;
        var hour = is24Hour ? clock.hour : (clock.hour + 11) % 12 + 1;
        var time = Lang.format("$1$:$2$", [
            is24Hour ? hour.format("%02d") : hour.format("%d"),
            clock.min.format("%02d")
        ]);
        var x = dc.getWidth() / 2;
        var h = dc.getHeight();
        var centered = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        if (sleeping) {
            // Keep the lit area small and move it each minute on AMOLED.
            var shift = clock.min % 5 - 2;
            dc.setColor(0x777D87, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + shift * 3, h / 2 + shift * 5,
                Graphics.FONT_MEDIUM, time, centered);
            return;
        }

        var now = Time.now();
        var date = Gregorian.info(now, Time.FORMAT_MEDIUM);
        dc.setColor(0xADB8C9, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, h * 27 / 100, Graphics.FONT_SMALL,
            Lang.format("$1$ $2$", [date.day, date.month]).toUpper(), centered);

        dc.setColor(0xE6EAF0, Graphics.COLOR_TRANSPARENT);
        var timeFont = Graphics.FONT_NUMBER_HOT;
        if (dc.getTextWidthInPixels(time, timeFont) > dc.getWidth() * 82 / 100) {
            timeFont = Graphics.FONT_NUMBER_MEDIUM;
        }
        dc.drawText(x, h * 45 / 100, timeFont, time, centered);

        var status = latestStatus(now.value() / 60);
        var label = "OPEN SEIZURE ALERT";
        var ink = 0xADB8C9;
        switch (status) {
            case 1: label = "LAST SYNC: READY"; break;
            case 2: label = "LAST SYNC: HEADS UP"; ink = 0xFFCF77; break;
            case 3: label = "LAST SYNC: SOS"; ink = 0xFF8884; break;
            case 4: label = "LAST SYNC: SOS OFF"; break;
        }
        dc.setColor(0x262B33, Graphics.COLOR_TRANSPARENT);
        var pillWidth = dc.getTextWidthInPixels(label, Graphics.FONT_XTINY) + 28;
        var pillY = h * 66 / 100;
        var pillHeight = dc.getFontHeight(Graphics.FONT_XTINY) + 12;
        dc.fillRoundedRectangle(x - pillWidth / 2, pillY - pillHeight / 2,
            pillWidth, pillHeight, pillHeight / 2);
        dc.setColor(ink, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, pillY, Graphics.FONT_XTINY, label, centered);
        dc.setColor(0xADB8C9, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, h * 80 / 100, Graphics.FONT_XTINY,
            System.getSystemStats().battery.toNumber().format("%d") + "%", centered);
    }

    function latestStatus(minute) {
        try {
            if (statusId == null) {
                var items = Complications.getComplications();
                var item = items.next();
                while (item != null) {
                    if (item.longLabel.equals("Seizure Alert Safety")) {
                        statusId = item.complicationId;
                        break;
                    }
                    item = items.next();
                }
            }
            if (statusId != null) {
                var snapshot = Complications.getComplication(statusId).value;
                if (snapshot instanceof Lang.Number) {
                    var age = minute - snapshot / 10;
                    if (age >= 0 && age < 2) {
                        return snapshot % 10;
                    }
                }
            }
        } catch (e instanceof Complications.ComplicationNotFoundException) {
            statusId = null;
        }
        return 0;
    }
}
