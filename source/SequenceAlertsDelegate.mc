import Toybox.Lang;
import Toybox.WatchUi;

// Main screen input: Start/tap switches activity, holding the bottom button opens Settings
class SequenceAlertsDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        var app = getWorkdayApp();
        if (app.isActive()) {
            app.showCategoryMenu();
        } else if (app.day == null) {
            app.startDay();
        } else {
            // Yesterday's summary is on screen: confirm before replacing it
            WatchUi.pushView(
                new WatchUi.Confirmation(constVar.TXT_CONFIRM_NEW_DAY),
                new ConfirmActionDelegate(app.method(:startDay)),
                WatchUi.SLIDE_UP);
        }
        return true;
    }

    function onMenu() as Boolean {
        WatchUi.pushView(
            new SequenceAlertsSettingsMenu(getWorkdayApp().isActive()),
            new SequenceAlertsSettingsMenuDelegate(),
            WatchUi.SLIDE_UP);
        return true;
    }
}
