import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Workday state and prompt rules, shared by the app and the background service.
// The day is a Dictionary (see newDay) so it can be saved in Application.Storage.
(:background)
module WorkdayRules {

    // ---- Clock ----

    // Current time in epoch seconds (plus the skip-ahead offset in debug builds)
    function nowSec() as Number {
        return Time.now().value() + debugOffset();
    }

    (:debug)
    function debugOffset() as Number {
        var offset = Application.Storage.getValue(constVar.KEY_DEBUG_OFFSET);
        if (offset == null) {
            return 0;
        }
        return offset as Number;
    }

    (:release)
    function debugOffset() as Number {
        return 0;
    }

    // Moves the clock forward for testing prompts in the simulator
    (:debug)
    function debugSkip(secs as Number) as Void {
        Application.Storage.setValue(constVar.KEY_DEBUG_OFFSET, debugOffset() + secs);
    }

    (:release)
    function debugSkip(secs as Number) as Void {
    }

    // Local midnight at or before the given time
    function midnightOf(now as Number) as Number {
        var info = Gregorian.info(new Time.Moment(now), Time.FORMAT_SHORT);
        return now - ((info.hour as Number) * 3600 + (info.min as Number) * 60 + (info.sec as Number));
    }

    // ---- Settings ----

    function promptsEnabled() as Boolean {
        return Application.Properties.getValue(constVar.PROP_PROMPTS) as Boolean;
    }

    // Travel times are stored as HHMM numbers (900 = 9:00); these return seconds after midnight
    function travelOutSec() as Number {
        return hhmmToSec(Application.Properties.getValue(constVar.PROP_TRAVEL_OUT) as Number);
    }

    function travelHomeSec() as Number {
        return hhmmToSec(Application.Properties.getValue(constVar.PROP_TRAVEL_HOME) as Number);
    }

    function hhmmToSec(hhmm as Number) as Number {
        return (hhmm / 100) * 3600 + (hhmm % 100) * 60;
    }

    // ---- Day state ----

    // A new day starts in Variable time
    function newDay(now as Number) as Dictionary {
        return {
            constVar.KEY_DAY_START => now,
            constVar.KEY_MIDNIGHT => midnightOf(now),
            constVar.KEY_CURRENT => constVar.CAT_VARIABLE,
            constVar.KEY_BLOCK_START => now,
            constVar.KEY_TOTALS => [0, 0, 0, 0, 0],
            constVar.KEY_WORK_ANCHOR => -1,
            constVar.KEY_BREAK_SINCE_ANCHOR => false,
            constVar.KEY_OUT_STARTED => false,
            constVar.KEY_HOME_STARTED => false,
            constVar.KEY_LAST_FIRED => -1,
            constVar.KEY_ENDED => false
        };
    }

    function isActive(day as Dictionary?) as Boolean {
        return day != null && !(day[constVar.KEY_ENDED] as Boolean);
    }

    function dayEnd(day as Dictionary) as Number {
        return (day[constVar.KEY_DAY_START] as Number) + constVar.DAY_LENGTH;
    }

    // Closes the open block into the totals and switches to a new category
    function applySwitch(day as Dictionary, cat as Number, now as Number, homeSec as Number) as Void {
        var prev = day[constVar.KEY_CURRENT] as Number;
        if (cat == prev) {
            return;
        }
        var end = dayEnd(day);
        if (now > end) {
            now = end;
        }

        var totals = day[constVar.KEY_TOTALS] as Array<Number>;
        totals[prev] = totals[prev] + (now - (day[constVar.KEY_BLOCK_START] as Number));

        // Break prompts count from the end of lunch...
        if (prev == constVar.CAT_LUNCH) {
            day[constVar.KEY_WORK_ANCHOR] = now;
            day[constVar.KEY_BREAK_SINCE_ANCHOR] = false;
        }
        // ...and from the first work block of the day
        if (cat == constVar.CAT_WORK && (day[constVar.KEY_WORK_ANCHOR] as Number) < 0) {
            day[constVar.KEY_WORK_ANCHOR] = now;
            day[constVar.KEY_BREAK_SINCE_ANCHOR] = false;
        }
        if (cat == constVar.CAT_BREAK) {
            day[constVar.KEY_BREAK_SINCE_ANCHOR] = true;
        }
        // Travel before the home time is the trip out; from the home time on it is the trip home
        if (cat == constVar.CAT_TRAVEL) {
            day[constVar.KEY_OUT_STARTED] = true;
            if (now >= (day[constVar.KEY_MIDNIGHT] as Number) + homeSec) {
                day[constVar.KEY_HOME_STARTED] = true;
            }
        }

        day[constVar.KEY_CURRENT] = cat;
        day[constVar.KEY_BLOCK_START] = now;
    }

    // Ends the day at the given time
    function closeDay(day as Dictionary, at as Number) as Void {
        var end = dayEnd(day);
        if (at > end) {
            at = end;
        }
        var cur = day[constVar.KEY_CURRENT] as Number;
        var totals = day[constVar.KEY_TOTALS] as Array<Number>;
        totals[cur] = totals[cur] + (at - (day[constVar.KEY_BLOCK_START] as Number));
        day[constVar.KEY_BLOCK_START] = at;
        day[constVar.KEY_ENDED] = true;
    }

    // Seconds spent in a category, including the open block
    function used(day as Dictionary, cat as Number, now as Number) as Number {
        var secs = (day[constVar.KEY_TOTALS] as Array<Number>)[cat];
        if (isActive(day) && (day[constVar.KEY_CURRENT] as Number) == cat) {
            var end = dayEnd(day);
            if (now > end) {
                now = end;
            }
            secs += now - (day[constVar.KEY_BLOCK_START] as Number);
        }
        return secs;
    }

    // Variable time left: the variable budget minus variable time used
    // and minus any overrun in the other categories. Can go negative.
    function pool(day as Dictionary, now as Number) as Number {
        var left = constVar.BUDGETS[constVar.CAT_VARIABLE] - used(day, constVar.CAT_VARIABLE, now);
        for (var cat = 0; cat < constVar.CAT_VARIABLE; cat++) {
            var over = used(day, cat, now) - constVar.BUDGETS[cat];
            if (over > 0) {
                left -= over;
            }
        }
        return left;
    }

    // ---- Prompts ----

    // Latest prompt time <= now of a prompt first due at t0 and repeating every interval
    function occurrence(t0 as Number, interval as Number, now as Number) as Number? {
        if (now < t0) {
            return null;
        }
        return t0 + ((now - t0) / interval) * interval;
    }

    // The highest priority prompt due now, read with the saved settings
    function duePrompt(day as Dictionary?, now as Number) as Dictionary? {
        return duePromptWith(day, now, promptsEnabled(), travelOutSec(), travelHomeSec());
    }

    // Returns { :kind => PROMPT_*, :dueAt => epoch seconds } or null.
    // The day end is reported even when prompts are turned off.
    function duePromptWith(day as Dictionary?, now as Number, promptsOn as Boolean,
                           outSec as Number, homeSec as Number) as Dictionary? {
        if (day == null || !isActive(day)) {
            return null;
        }

        var end = dayEnd(day);
        if (now >= end) {
            return makePrompt(constVar.PROMPT_DAY_END, end);
        }
        if (!promptsOn) {
            return null;
        }

        var cur = day[constVar.KEY_CURRENT] as Number;
        var blockStart = day[constVar.KEY_BLOCK_START] as Number;
        var due;

        // Break or lunch running past its budget
        if (cur == constVar.CAT_BREAK || cur == constVar.CAT_LUNCH) {
            due = occurrence(blockStart + constVar.BLOCK_LIMITS[cur], constVar.OVERRUN_INTERVAL, now);
            if (due != null) {
                return makePrompt(constVar.PROMPT_BACK_TO_WORK, due);
            }
        }

        if (cur == constVar.CAT_TRAVEL) {
            // Check in on long travel
            due = occurrence(blockStart + constVar.TRAVEL_CHECK_AFTER, constVar.REPEAT_INTERVAL, now);
            if (due != null) {
                return makePrompt(constVar.PROMPT_STILL_TRAVELING, due);
            }
        } else {
            // Travel not yet started at the set times
            var midnight = day[constVar.KEY_MIDNIGHT] as Number;
            if (!(day[constVar.KEY_HOME_STARTED] as Boolean)) {
                due = occurrence(midnight + homeSec, constVar.REPEAT_INTERVAL, now);
                if (due != null) {
                    return makePrompt(constVar.PROMPT_TRAVEL_HOME, due);
                }
            }
            if (!(day[constVar.KEY_OUT_STARTED] as Boolean)) {
                due = occurrence(midnight + outSec, constVar.REPEAT_INTERVAL, now);
                if (due != null) {
                    return makePrompt(constVar.PROMPT_TRAVEL_OUT, due);
                }
            }
        }

        // Break due 2h after work start or lunch end
        if (cur == constVar.CAT_WORK && !(day[constVar.KEY_BREAK_SINCE_ANCHOR] as Boolean)) {
            var anchor = day[constVar.KEY_WORK_ANCHOR] as Number;
            if (anchor >= 0) {
                due = occurrence(anchor + constVar.BREAK_AFTER, constVar.REPEAT_INTERVAL, now);
                if (due != null) {
                    return makePrompt(constVar.PROMPT_TAKE_BREAK, due);
                }
            }
        }

        return null;
    }

    function makePrompt(kind as Number, dueAt as Number) as Dictionary {
        return { :kind => kind, :dueAt => dueAt };
    }
}
