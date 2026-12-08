using Toybox.System;
using Toybox.WatchUi;

class SeizureAlertDelegate extends WatchUi.BehaviorDelegate {
    var view;

    function initialize(targetView) {
        BehaviorDelegate.initialize();
        view = targetView;
    }

    function onKey(event) {
        var key = event.getKey();
        if (view.state.equals("pairing")) {
            if (key == WatchUi.KEY_UP) { view.changePairingDigit(1); return true; }
            if (key == WatchUi.KEY_DOWN) { view.changePairingDigit(-1); return true; }
            if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) { view.acceptPairingDigit(); return true; }
            return false;
        }
        if (view.state.equals("countdown")) {
            if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) { view.sendSos(); return true; }
            // One BACK press only arms the cancel; a second within three
            // seconds cancels. A single stray press used to end the SOS.
            if (key == WatchUi.KEY_ESC) { view.backDuringCountdown(); return true; }
            return true;
        }
        if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            // SELECT starts the SOS countdown straight away; the other
            // actions are on MENU (hold UP) or a tap.
            if (view.canStartSos()) { view.startSosCountdown(); }
            else { showActions(); }
            return true;
        }
        return false;
    }

    function onMenu() {
        if (view.state.equals("countdown") || view.state.equals("pairing")) { return true; }
        showActions();
        return true;
    }

    function onTap(clickEvent) {
        // Ignored during the countdown, so a touch cannot interrupt it.
        if (view.state.equals("countdown")) { return true; }
        showActions();
        return true;
    }

    function showActions() {
        var menu = new WatchUi.Menu2({ :title => "Safety actions" });
        if (view.state.equals("sos")) {
            menu.addItem(new WatchUi.MenuItem("Cancel SOS", null, "cancel", null));
        } else if (view.state.equals("headsUp")) {
            menu.addItem(new WatchUi.MenuItem("I'm safe", null, "checkIn", null));
        } else {
            // SOS off for this user on the phone: no Send SOS here.
            if (!view.isSosOff()) {
                menu.addItem(new WatchUi.MenuItem("Send SOS", null, "sos", null));
            }
            menu.addItem(new WatchUi.MenuItem("Heads Up 10 min", null, "heads10", null));
            menu.addItem(new WatchUi.MenuItem("Heads Up 30 min", null, "heads30", null));
            menu.addItem(new WatchUi.MenuItem("Heads Up 60 min", null, "heads60", null));
            menu.addItem(new WatchUi.MenuItem("Heads Up 120 min", null, "heads120", null));
        }
        menu.addItem(new WatchUi.MenuItem("Refresh", null, "refresh", null));
        WatchUi.pushView(menu, new SeizureAlertMenuDelegate(view), WatchUi.SLIDE_UP);
    }
}

class SeizureAlertMenuDelegate extends WatchUi.Menu2InputDelegate {
    var view;

    function initialize(targetView) {
        Menu2InputDelegate.initialize();
        view = targetView;
    }

    function onSelect(item) {
        var id = item.getId();
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        if (id.equals("sos")) { view.startSosCountdown(); }
        else if (id.equals("cancel")) { view.performAction("cancel", { :alertId => view.alertId }); }
        else if (id.equals("checkIn")) { view.performAction("checkIn", { :headsUpId => view.headsUpId }); }
        else if (id.equals("heads10")) { view.performAction("headsUp", { :durationMinutes => 10 }); }
        else if (id.equals("heads30")) { view.performAction("headsUp", { :durationMinutes => 30 }); }
        else if (id.equals("heads60")) { view.performAction("headsUp", { :durationMinutes => 60 }); }
        else if (id.equals("heads120")) { view.performAction("headsUp", { :durationMinutes => 120 }); }
        else { view.refreshStatus(); }
    }
}
