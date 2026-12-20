import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Settings: prompts on/off, travel times, end the day
class SequenceAlertsSettingsMenu extends WatchUi.Menu2 {

    function initialize(dayActive as Boolean) {
        Menu2.initialize({:title => constVar.TXT_SETTINGS});

        addItem(new WatchUi.ToggleMenuItem(
            constVar.TXT_PROMPTS,
            {:enabled => constVar.TXT_ON, :disabled => constVar.TXT_OFF},
            :prompts,
            WorkdayRules.promptsEnabled(),
            null));
        addItem(new WatchUi.MenuItem(
            constVar.TXT_TRAVEL_OUT,
            WorkdayFormat.hhmm(Application.Properties.getValue(constVar.PROP_TRAVEL_OUT) as Number),
            :travelOut,
            null));
        addItem(new WatchUi.MenuItem(
            constVar.TXT_TRAVEL_HOME,
            WorkdayFormat.hhmm(Application.Properties.getValue(constVar.PROP_TRAVEL_HOME) as Number),
            :travelHome,
            null));
        if (dayActive) {
            addItem(new WatchUi.MenuItem(constVar.TXT_END_DAY, null, :endDay, null));
        }
        addDebugItems();
    }

    (:debug)
    function addDebugItems() as Void {
        addItem(new WatchUi.MenuItem("Skip ahead", "+15 min (debug)", :skip, null));
    }

    (:release)
    function addDebugItems() as Void {
    }
}

// Lists times of day in 15 minute steps between two times (in minutes after midnight)
class TimeMenu extends WatchUi.Menu2 {

    function initialize(title as String, fromMin as Number, toMin as Number, current as Number) {
        Menu2.initialize({:title => title});

        var focus = 0;
        var index = 0;
        for (var m = fromMin; m <= toMin; m += 15) {
            var hhmm = (m / 60) * 100 + m % 60;
            addItem(new WatchUi.MenuItem(WorkdayFormat.hhmm(hhmm), null, hhmm, null));
            if (hhmm == current) {
                focus = index;
            }
            index++;
        }
        setFocus(focus);
    }
}

// Activity picker, with End day as the last item
class CategoryMenu extends WatchUi.Menu2 {

    function initialize(current as Number) {
        Menu2.initialize({:title => constVar.TXT_NOW_DOING});

        for (var cat = 0; cat < constVar.CATEGORY_COUNT; cat++) {
            var subLabel = null;
            if (cat == current) {
                subLabel = constVar.TXT_CURRENT;
            }
            addItem(new WatchUi.MenuItem(constVar.CATEGORY_NAMES[cat], subLabel, cat, null));
        }
        addItem(new WatchUi.MenuItem(constVar.TXT_END_DAY, null, constVar.ITEM_END_DAY, null));
        setFocus(current);
    }
}
