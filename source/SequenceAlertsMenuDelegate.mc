import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Activity picker: switch to the selected category
class CategoryMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        getWorkdayApp().switchCategory(item.getId() as Number);
    }
}

class SequenceAlertsSettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var app = getWorkdayApp();

        if (id == :prompts) {
            Application.Properties.setValue(constVar.PROP_PROMPTS, (item as WatchUi.ToggleMenuItem).isEnabled());
        } else if (id == :travelOut) {
            pushTimeMenu(item, constVar.TXT_TRAVEL_OUT, constVar.PROP_TRAVEL_OUT, 6 * 60, 11 * 60);
        } else if (id == :travelHome) {
            pushTimeMenu(item, constVar.TXT_TRAVEL_HOME, constVar.PROP_TRAVEL_HOME, 13 * 60, 19 * 60);
        } else if (id == :endDay) {
            WatchUi.pushView(
                new WatchUi.Confirmation(constVar.TXT_CONFIRM_END_DAY),
                new ConfirmActionDelegate(app.method(:endDayNow)),
                WatchUi.SLIDE_UP);
        } else if (id == :skip) {
            WorkdayRules.debugSkip(900);
            app.tick();
        }
    }

    private function pushTimeMenu(item as WatchUi.MenuItem, title as String, key as String,
                                  fromMin as Number, toMin as Number) as Void {
        var current = Application.Properties.getValue(key) as Number;
        WatchUi.pushView(new TimeMenu(title, fromMin, toMin, current), new TimeMenuDelegate(key, item), WatchUi.SLIDE_LEFT);
    }
}

// Saves the chosen time and updates the settings item's sub-label
class TimeMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _key as String;
    private var _parentItem as WatchUi.MenuItem;

    function initialize(key as String, parentItem as WatchUi.MenuItem) {
        Menu2InputDelegate.initialize();
        _key = key;
        _parentItem = parentItem;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var hhmm = item.getId() as Number;
        Application.Properties.setValue(_key, hhmm);
        _parentItem.setSubLabel(WorkdayFormat.hhmm(hhmm));
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
