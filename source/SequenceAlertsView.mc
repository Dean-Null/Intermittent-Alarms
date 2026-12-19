import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Text formatting for durations and times of day
module WorkdayFormat {
    // Seconds as h:mm, with a leading "-" when negative
    function hm(secs as Number) as String {
        var sign = "";
        if (secs < 0) {
            sign = "-";
            secs = -secs;
        }
        var mins = secs / 60;
        return sign + (mins / 60).format("%d") + ":" + (mins % 60).format("%02d");
    }

    // Seconds as h:mm with an explicit "+" or "-"
    function signedHm(secs as Number) as String {
        if (secs >= 0) {
            return "+" + hm(secs);
        }
        return hm(secs);
    }

    // Seconds as h:mm:ss, or m:ss under an hour
    function clock(secs as Number) as String {
        if (secs < 0) {
            secs = 0;
        }
        var h = secs / 3600;
        var m = (secs % 3600) / 60;
        var s = secs % 60;
        if (h > 0) {
            return h.format("%d") + ":" + m.format("%02d") + ":" + s.format("%02d");
        }
        return m.format("%d") + ":" + s.format("%02d");
    }

    // HHMM number (915) as "9:15"
    function hhmm(value as Number) as String {
        return (value / 100).format("%d") + ":" + (value % 100).format("%02d");
    }
}

// Main screen: current activity, time in this block, daily tallies and time left in the day
class SequenceAlertsView extends WatchUi.View {
    private var _icon;
    private var _iconId;
    private var _icons;
    private var _activityLabel;
    private var _blockLabel;
    private var _tally1;
    private var _tally2;
    private var _timerLabel;
    private var _captionLabel;

    function initialize() {
        View.initialize();

        // Indexed by category
        _icons = [
            Rez.Drawables.ActivityIconWorking,
            Rez.Drawables.ActivityIconRecreation,
            Rez.Drawables.ActivityIconEating,
            Rez.Drawables.ActivityIconWalking,
            Rez.Drawables.ActivityIconThinking
        ];
    }

    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.StartLayout(dc));

        _icon = findDrawableById(constVar.ID_ICON);
        _activityLabel = findDrawableById(constVar.ID_ACTIVITY);
        _blockLabel = findDrawableById(constVar.ID_BLOCK);
        _tally1 = findDrawableById(constVar.ID_TALLY1);
        _tally2 = findDrawableById(constVar.ID_TALLY2);
        _timerLabel = findDrawableById(constVar.ID_TIMER);
        _captionLabel = findDrawableById(constVar.ID_CAPTION);
        _iconId = null;

        refresh(WorkdayRules.nowSec());
    }

    function onShow() as Void {
        getWorkdayApp().onMainViewShown();
    }

    function onUpdate(dc as Dc) as Void {
        View.onUpdate(dc);
    }

    function refresh(now as Number) as Void {
        if (_timerLabel == null) {
            return;
        }

        var day = getWorkdayApp().day;
        if (day == null) {
            showIdle();
        } else if (WorkdayRules.isActive(day)) {
            showActive(day, now);
        } else {
            showDone(day);
        }

        WatchUi.requestUpdate();
    }

    // Before the first day: show the budgets
    private function showIdle() as Void {
        var budgets = constVar.BUDGETS;
        setIcon(Rez.Drawables.ActivityIconPlanning);
        _activityLabel.setText(constVar.TXT_APP);
        setBlock(constVar.TXT_TEN_HOURS, false);
        _tally1.setText("W " + WorkdayFormat.hm(budgets[constVar.CAT_WORK])
            + "  B 2x" + WorkdayFormat.hm(constVar.BLOCK_LIMITS[constVar.CAT_BREAK])
            + "  L " + WorkdayFormat.hm(budgets[constVar.CAT_LUNCH]));
        _tally2.setText("T " + WorkdayFormat.hm(budgets[constVar.CAT_TRAVEL])
            + "  V " + WorkdayFormat.hm(budgets[constVar.CAT_VARIABLE]));
        _timerLabel.setText(WorkdayFormat.clock(constVar.DAY_LENGTH));
        _captionLabel.setText(constVar.TXT_PRESS_START);
    }

    private function showActive(day as Dictionary, now as Number) as Void {
        var end = WorkdayRules.dayEnd(day);
        if (now > end) {
            now = end;
        }
        var cur = day[constVar.KEY_CURRENT] as Number;
        var blockSecs = now - (day[constVar.KEY_BLOCK_START] as Number);
        var limit = constVar.BLOCK_LIMITS[cur];
        var blockText = WorkdayFormat.clock(blockSecs);
        if (limit > 0) {
            blockText += " / " + WorkdayFormat.clock(limit);
        }

        setIcon(_icons[cur]);
        _activityLabel.setText(constVar.CATEGORY_NAMES[cur]);
        setBlock(blockText, limit > 0 && blockSecs > limit);
        _tally1.setText(tally(day, now, constVar.CAT_WORK, false)
            + "  " + tally(day, now, constVar.CAT_BREAK, false)
            + "  " + tally(day, now, constVar.CAT_LUNCH, false));
        _tally2.setText(tally(day, now, constVar.CAT_TRAVEL, false)
            + "  " + tally(day, now, constVar.CAT_VARIABLE, false)
            + "  Pool " + WorkdayFormat.signedHm(WorkdayRules.pool(day, now)));
        _timerLabel.setText(WorkdayFormat.clock(end - now));
        _captionLabel.setText(constVar.TXT_DAY_LEFT);
    }

    // Day over: each category against its budget
    private function showDone(day as Dictionary) as Void {
        var end = WorkdayRules.dayEnd(day);
        var pool = WorkdayRules.pool(day, end);

        setIcon(Rez.Drawables.ActivityIconSleeping);
        _activityLabel.setText(constVar.TXT_DAY_COMPLETE);
        setBlock(tally(day, end, constVar.CAT_VARIABLE, false) + "  Pool " + WorkdayFormat.signedHm(pool), pool < 0);
        _tally1.setText(tally(day, end, constVar.CAT_WORK, true)
            + "  " + tally(day, end, constVar.CAT_BREAK, true));
        _tally2.setText(tally(day, end, constVar.CAT_LUNCH, true)
            + "  " + tally(day, end, constVar.CAT_TRAVEL, true));
        _timerLabel.setText(constVar.TXT_DONE);
        _captionLabel.setText(constVar.TXT_NEW_DAY);
    }

    // "W 3:15", or "W 3:15/7:30" with the budget
    private function tally(day as Dictionary, now as Number, cat as Number, withBudget as Boolean) as String {
        var text = constVar.CATEGORY_SHORT[cat] + " " + WorkdayFormat.hm(WorkdayRules.used(day, cat, now));
        if (withBudget) {
            text += "/" + WorkdayFormat.hm(constVar.BUDGETS[cat]);
        }
        return text;
    }

    private function setBlock(text as String, over as Boolean) as Void {
        _blockLabel.setText(text);
        _blockLabel.setColor(over ? Graphics.COLOR_RED : Graphics.COLOR_LT_GRAY);
    }

    // Only reload the bitmap when it changes
    private function setIcon(id) as Void {
        if (id != _iconId) {
            _iconId = id;
            _icon.setBitmap(id);
        }
    }
}
