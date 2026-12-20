import Toybox.Application;
import Toybox.Attention;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// Shortcut to the running app for views and delegates
function getWorkdayApp() as SequenceAlertsApp {
    return Application.getApp() as SequenceAlertsApp;
}

// Tracks a 10 hour day. The class is loaded by the background service too,
// so foreground-only work happens in getInitialView, not onStart.
(:background)
class SequenceAlertsApp extends Application.AppBase {
    var day;                        // Dictionary from WorkdayRules.newDay, or null
    var baseView;

    private var _timer;
    private var _isBackground as Boolean = false;
    private var _openPromptKind as Number = -1;
    private var _pendingPicker as Boolean = false;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
        if (_isBackground) {
            return;
        }
        if (_timer != null) {
            _timer.stop();
        }
        // Keep prompting while the app is closed
        if (isActive()) {
            Background.registerForTemporalEvent(new Time.Duration(constVar.BG_INTERVAL));
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        // The app prompts by itself while it is open
        Background.deleteTemporalEvent();

        day = Application.Storage.getValue(constVar.KEY_DAY);
        baseView = new SequenceAlertsView();

        _timer = new Timer.Timer();
        _timer.start(method(:tick), 1000, true);

        return [ baseView, new SequenceAlertsDelegate() ];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        _isBackground = true;
        return [ new WorkdayServiceDelegate() ];
    }

    function isActive() as Boolean {
        return WorkdayRules.isActive(day);
    }

    // Starts a new 10 hour day in Variable time
    function startDay() as Void {
        day = WorkdayRules.newDay(WorkdayRules.nowSec());
        save();
        refresh();
    }

    // Asks before ending the day early (from the activity picker or the settings menu)
    function confirmEndDay() as Void {
        if (!isActive()) {
            return;
        }
        WatchUi.pushView(
            new WatchUi.Confirmation(constVar.TXT_CONFIRM_END_DAY),
            new ConfirmActionDelegate(method(:endDayNow)),
            WatchUi.SLIDE_UP);
    }

    // Ends the day early, once confirmed
    function endDayNow() as Void {
        if (!isActive()) {
            return;
        }
        WorkdayRules.closeDay(day, WorkdayRules.nowSec());
        save();
        refresh();
    }

    function switchCategory(cat as Number) as Void {
        if (!isActive()) {
            return;
        }
        WorkdayRules.applySwitch(day, cat, WorkdayRules.nowSec(), WorkdayRules.travelHomeSec());
        save();
        refresh();
    }

    function showCategoryMenu() as Void {
        if (!isActive()) {
            return;
        }
        WatchUi.pushView(new CategoryMenu(day[constVar.KEY_CURRENT] as Number), new CategoryMenuDelegate(), WatchUi.SLIDE_UP);
    }

    // Runs every second while the app is open
    function tick() as Void {
        if (_pendingPicker) {
            _pendingPicker = false;
            showCategoryMenu();
        }

        var prompt = WorkdayRules.duePrompt(day, WorkdayRules.nowSec());
        if (prompt != null) {
            var dueAt = prompt[:dueAt] as Number;
            if (dueAt != (day[constVar.KEY_LAST_FIRED] as Number)) {
                day[constVar.KEY_LAST_FIRED] = dueAt;
                var kind = prompt[:kind] as Number;
                if (kind == constVar.PROMPT_DAY_END) {
                    WorkdayRules.closeDay(day, dueAt);
                    alert();
                } else {
                    showPrompt(kind);
                }
                save();
            }
        }

        refresh();
    }

    // Called by PromptDelegate with the user's answer
    function onPromptAnswered(kind as Number, yes as Boolean) as Void {
        _openPromptKind = -1;
        if (yes) {
            if (kind == constVar.PROMPT_BACK_TO_WORK) {
                switchCategory(constVar.CAT_WORK);
            } else if (kind == constVar.PROMPT_TRAVEL_OUT || kind == constVar.PROMPT_TRAVEL_HOME) {
                switchCategory(constVar.CAT_TRAVEL);
            } else if (kind == constVar.PROMPT_TAKE_BREAK) {
                switchCategory(constVar.CAT_BREAK);
            }
        } else if (kind == constVar.PROMPT_STILL_TRAVELING) {
            // Ask what they are doing instead; pushed on the next tick,
            // after the confirmation has closed
            _pendingPicker = true;
        }
    }

    // The main view is back on top, so no prompt is showing
    function onMainViewShown() as Void {
        _openPromptKind = -1;
    }

    private function showPrompt(kind as Number) as Void {
        alert();
        // The same question is still on screen: the vibration is the reminder
        if (_openPromptKind == kind) {
            return;
        }
        _openPromptKind = kind;
        WatchUi.pushView(new WatchUi.Confirmation(constVar.PROMPT_TEXT[kind]), new PromptDelegate(kind), WatchUi.SLIDE_UP);
    }

    private function alert() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([
                new Attention.VibeProfile(75, 400),
                new Attention.VibeProfile(0, 200),
                new Attention.VibeProfile(75, 400)
            ]);
        }
    }

    private function save() as Void {
        Application.Storage.setValue(constVar.KEY_DAY, day);
    }

    private function refresh() as Void {
        if (baseView != null) {
            baseView.refresh(WorkdayRules.nowSec());
        }
    }
}
