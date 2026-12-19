import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;

// Runs every few minutes while the app is closed and a day is active.
// When a prompt has come due since the last run, asks the user to reopen the app.
(:background)
class WorkdayServiceDelegate extends System.ServiceDelegate {

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var day = Application.Storage.getValue(constVar.KEY_DAY) as Dictionary?;
        var now = WorkdayRules.nowSec();
        var prompt = WorkdayRules.duePrompt(day, now);

        if (day != null && prompt != null) {
            var dueAt = prompt[:dueAt] as Number;
            var lastFired = day[constVar.KEY_LAST_FIRED] as Number;
            if (dueAt != lastFired && now - dueAt < constVar.BG_WINDOW) {
                Background.requestApplicationWake(constVar.PROMPT_TEXT[prompt[:kind] as Number]);
            }
        }

        Background.exit(null);
    }
}
