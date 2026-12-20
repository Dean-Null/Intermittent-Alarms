import Toybox.Lang;

// Constants shared by the app and the background service
(:background)
module constVar {
    // Length of a tracked day in seconds (10 hours)
    const DAY_LENGTH as Number = 36000;

    // Categories: index into the arrays below. Variable must stay last.
    const CAT_WORK as Number = 0;
    const CAT_BREAK as Number = 1;
    const CAT_LUNCH as Number = 2;
    const CAT_TRAVEL as Number = 3;
    const CAT_VARIABLE as Number = 4;
    const CATEGORY_COUNT as Number = 5;
    const CATEGORY_NAMES as Array<String> = ["Work", "Break", "Lunch", "Travel", "Variable"];
    const CATEGORY_SHORT as Array<String> = ["W", "B", "L", "T", "V"];

    // Daily budget per category in seconds: 7h30 work, 2x15m breaks,
    // 30m lunch, 1h travel, and the remaining 30m as variable time
    const BUDGETS as Array<Number> = [27000, 1800, 1800, 3600, 1800];

    // Expected length of a single block in seconds, 0 when open ended
    const BLOCK_LIMITS as Array<Number> = [0, 900, 1800, 1800, 0];

    // Prompt timing in seconds
    const BREAK_AFTER as Number = 7200;         // work start / lunch end -> first break prompt
    const TRAVEL_CHECK_AFTER as Number = 1800;  // travel start -> first "still traveling?"
    const REPEAT_INTERVAL as Number = 900;      // travel and break prompts repeat every 15m
    const OVERRUN_INTERVAL as Number = 300;     // break/lunch overrun prompts repeat every 5m

    // Prompt kinds, highest priority first
    const PROMPT_DAY_END as Number = 0;
    const PROMPT_BACK_TO_WORK as Number = 1;
    const PROMPT_STILL_TRAVELING as Number = 2;
    const PROMPT_TRAVEL_OUT as Number = 3;
    const PROMPT_TRAVEL_HOME as Number = 4;
    const PROMPT_TAKE_BREAK as Number = 5;
    const PROMPT_TEXT as Array<String> = [
        "Workday complete",
        "Back to work?",
        "Still traveling?",
        "Start travel?",
        "Travel home?",
        "Take a break?"
    ];

    // Background service: run every 5 minutes, wake for prompts due since the last run
    const BG_INTERVAL as Number = 300;
    const BG_WINDOW as Number = 330;

    // Storage keys
    const KEY_DAY as String = "day";
    const KEY_DEBUG_OFFSET as String = "debugOffset";

    // Keys inside the stored day dictionary
    const KEY_DAY_START as String = "dayStart";
    const KEY_MIDNIGHT as String = "midnight";
    const KEY_CURRENT as String = "current";
    const KEY_BLOCK_START as String = "blockStart";
    const KEY_TOTALS as String = "totals";
    const KEY_WORK_ANCHOR as String = "workAnchor";
    const KEY_BREAK_SINCE_ANCHOR as String = "breakSinceAnchor";
    const KEY_OUT_STARTED as String = "travelOutStarted";
    const KEY_HOME_STARTED as String = "travelHomeStarted";
    const KEY_LAST_FIRED as String = "lastFiredDueAt";
    const KEY_ENDED as String = "ended";

    // Property keys (resources/settings/properties.xml)
    const PROP_PROMPTS as String = "promptsEnabled";
    const PROP_TRAVEL_OUT as String = "travelOutTime";
    const PROP_TRAVEL_HOME as String = "travelHomeTime";

    // Layout ids
    const ID_ICON as String = "ImageCenter";
    const ID_ACTIVITY as String = "LabelActivity";
    const ID_BLOCK as String = "LabelBlock";
    const ID_TALLY1 as String = "LabelTally1";
    const ID_TALLY2 as String = "LabelTally2";
    const ID_TIMER as String = "LabelTimer";
    const ID_CAPTION as String = "LabelCaption";

    // Menu item id of "End day" in the activity picker, where the other ids are categories
    const ITEM_END_DAY as Number = -1;

    // UI text
    const TXT_APP as String = "Workday";
    const TXT_TEN_HOURS as String = "10 hour day";
    const TXT_PRESS_START as String = "Press Start";
    const TXT_DAY_LEFT as String = "day left";
    const TXT_DONE as String = "Done!";
    const TXT_DAY_COMPLETE as String = "Day complete";
    const TXT_NEW_DAY as String = "Start for new day";
    const TXT_NOW_DOING as String = "Now doing";
    const TXT_CURRENT as String = "current";
    const TXT_SETTINGS as String = "Settings";
    const TXT_PROMPTS as String = "Prompts";
    const TXT_ON as String = "On";
    const TXT_OFF as String = "Off";
    const TXT_TRAVEL_OUT as String = "Travel out";
    const TXT_TRAVEL_HOME as String = "Travel home";
    const TXT_END_DAY as String = "End day";
    const TXT_CONFIRM_END_DAY as String = "End the day now?";
    const TXT_CONFIRM_NEW_DAY as String = "Start a new day?";
}
