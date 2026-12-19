import Toybox.Lang;
import Toybox.Test;

// Unit tests for WorkdayRules. Run with: monkeyc --unit-test ... then monkeydo <prg> venu2 /t

// Times on a fixed day (local midnight = tAt(0, 0)), so the tests don't depend on the time zone
(:test)
function tAt(h as Number, m as Number) as Number {
    return 1765843200 + h * 3600 + m * 60;
}

// Travel out 9:00 and travel home 15:00, in seconds after midnight
(:test)
function tOut() as Number {
    return 9 * 3600;
}

(:test)
function tHome() as Number {
    return 15 * 3600;
}

// A day started at 8:30 in Variable time
(:test)
function tNewDay() as Dictionary {
    var day = WorkdayRules.newDay(tAt(8, 30));
    day[constVar.KEY_MIDNIGHT] = tAt(0, 0);
    return day;
}

(:test)
function tSwitch(day as Dictionary, cat as Number, at as Number) as Void {
    WorkdayRules.applySwitch(day, cat, at, tHome());
}

(:test)
function tDue(day as Dictionary, now as Number) as Dictionary? {
    return WorkdayRules.duePromptWith(day, now, true, tOut(), tHome());
}

(:test)
function tIs(prompt as Dictionary?, kind as Number, dueAt as Number) as Boolean {
    return prompt != null && (prompt[:kind] as Number) == kind && (prompt[:dueAt] as Number) == dueAt;
}

(:test)
function testTravelOutPromptRepeatsUntilStarted(logger as Logger) as Boolean {
    var day = tNewDay();
    Test.assert(tDue(day, tAt(8, 59)) == null);
    Test.assert(tIs(tDue(day, tAt(9, 0)), constVar.PROMPT_TRAVEL_OUT, tAt(9, 0)));
    Test.assert(tIs(tDue(day, tAt(9, 20)), constVar.PROMPT_TRAVEL_OUT, tAt(9, 15)));
    tSwitch(day, constVar.CAT_TRAVEL, tAt(9, 20));
    tSwitch(day, constVar.CAT_WORK, tAt(9, 45));
    Test.assert(tDue(day, tAt(10, 0)) == null);
    return true;
}

(:test)
function testStillTravelingAfter30Minutes(logger as Logger) as Boolean {
    var day = tNewDay();
    tSwitch(day, constVar.CAT_TRAVEL, tAt(9, 0));
    Test.assert(tDue(day, tAt(9, 29)) == null);
    Test.assert(tIs(tDue(day, tAt(9, 30)), constVar.PROMPT_STILL_TRAVELING, tAt(9, 30)));
    Test.assert(tIs(tDue(day, tAt(9, 50)), constVar.PROMPT_STILL_TRAVELING, tAt(9, 45)));
    return true;
}

(:test)
function testBreakPromptAfterWorkStartAndLunchEnd(logger as Logger) as Boolean {
    var day = tNewDay();
    tSwitch(day, constVar.CAT_TRAVEL, tAt(9, 0));
    tSwitch(day, constVar.CAT_WORK, tAt(9, 30));
    Test.assert(tDue(day, tAt(11, 29)) == null);
    Test.assert(tIs(tDue(day, tAt(11, 30)), constVar.PROMPT_TAKE_BREAK, tAt(11, 30)));
    Test.assert(tIs(tDue(day, tAt(11, 47)), constVar.PROMPT_TAKE_BREAK, tAt(11, 45)));

    // After a break, no more break prompts until lunch ends
    tSwitch(day, constVar.CAT_BREAK, tAt(11, 50));
    tSwitch(day, constVar.CAT_WORK, tAt(12, 5));
    Test.assert(tDue(day, tAt(12, 20)) == null);

    // Lunch ends at 12:45, so the next break prompt is 2h later
    tSwitch(day, constVar.CAT_LUNCH, tAt(12, 20));
    tSwitch(day, constVar.CAT_WORK, tAt(12, 45));
    Test.assert(tDue(day, tAt(14, 44)) == null);
    Test.assert(tIs(tDue(day, tAt(14, 45)), constVar.PROMPT_TAKE_BREAK, tAt(14, 45)));
    return true;
}

(:test)
function testBreakAndLunchOverrunEvery5Minutes(logger as Logger) as Boolean {
    var day = tNewDay();
    tSwitch(day, constVar.CAT_TRAVEL, tAt(9, 0));
    tSwitch(day, constVar.CAT_BREAK, tAt(9, 30));
    Test.assert(tDue(day, tAt(9, 44)) == null);
    Test.assert(tIs(tDue(day, tAt(9, 45)), constVar.PROMPT_BACK_TO_WORK, tAt(9, 45)));
    Test.assert(tIs(tDue(day, tAt(9, 51)), constVar.PROMPT_BACK_TO_WORK, tAt(9, 50)));

    tSwitch(day, constVar.CAT_LUNCH, tAt(12, 0));
    Test.assert(tDue(day, tAt(12, 29)) == null);
    Test.assert(tIs(tDue(day, tAt(12, 30)), constVar.PROMPT_BACK_TO_WORK, tAt(12, 30)));
    return true;
}

(:test)
function testTravelHomeBeatsBreakPrompt(logger as Logger) as Boolean {
    var day = tNewDay();
    tSwitch(day, constVar.CAT_TRAVEL, tAt(9, 0));
    tSwitch(day, constVar.CAT_LUNCH, tAt(12, 30));
    tSwitch(day, constVar.CAT_WORK, tAt(13, 0));
    // Break (13:00 + 2h) and travel home are both due at 15:00
    Test.assert(tIs(tDue(day, tAt(15, 0)), constVar.PROMPT_TRAVEL_HOME, tAt(15, 0)));
    Test.assert(tIs(tDue(day, tAt(15, 20)), constVar.PROMPT_TRAVEL_HOME, tAt(15, 15)));

    tSwitch(day, constVar.CAT_TRAVEL, tAt(15, 20));
    Test.assert(day[constVar.KEY_HOME_STARTED] as Boolean);
    Test.assert(tIs(tDue(day, tAt(15, 50)), constVar.PROMPT_STILL_TRAVELING, tAt(15, 50)));
    return true;
}

(:test)
function testDayEndIgnoresPromptToggle(logger as Logger) as Boolean {
    var day = tNewDay();
    Test.assert(WorkdayRules.duePromptWith(day, tAt(9, 0), false, tOut(), tHome()) == null);
    var prompt = WorkdayRules.duePromptWith(day, tAt(18, 40), false, tOut(), tHome());
    Test.assert(tIs(prompt, constVar.PROMPT_DAY_END, tAt(18, 30)));

    WorkdayRules.closeDay(day, tAt(18, 30));
    Test.assert(!WorkdayRules.isActive(day));
    Test.assert(tDue(day, tAt(18, 40)) == null);
    Test.assertEqual(constVar.DAY_LENGTH, WorkdayRules.used(day, constVar.CAT_VARIABLE, tAt(20, 0)));
    return true;
}

(:test)
function testPoolAbsorbsOverruns(logger as Logger) as Boolean {
    var day = tNewDay();
    tSwitch(day, constVar.CAT_WORK, tAt(8, 40));                // 10m variable
    tSwitch(day, constVar.CAT_BREAK, tAt(8, 40) + 27600);       // 7h40 work: 10m over
    var now = tAt(8, 40) + 27600 + 900;                         // 15m break: on budget
    Test.assertEqual(27600, WorkdayRules.used(day, constVar.CAT_WORK, now));
    Test.assertEqual(900, WorkdayRules.used(day, constVar.CAT_BREAK, now));
    Test.assertEqual(1800 - 600 - 600, WorkdayRules.pool(day, now));
    return true;
}
