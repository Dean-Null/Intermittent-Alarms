# Workday

## Table of Contents
- [Overview](#overview)
- [Installation](#installation)
- [Usage](#usage)
- [Features](#features)
- [Diagrams](#diagrams)
- [License](#license)

## Overview
Workday is a watch app that tracks a 10 hour day. Pressing Start begins the 10 hours. You tell the watch what you are doing, and it adds up the time against a budget for each part of the day:

| Category | Budget |
|----------|--------|
| Work | 7h30 |
| Break | 2 × 15m |
| Lunch | 30m |
| Travel | 1h (out and home) |
| Variable | the remaining 30m |

The day starts in Variable time. Optional prompts vibrate to check what you are doing, and they keep coming while the app is closed.

## Installation
Open the Garmin Connect application on your mobile device or navigate to garmin using your preferred browser.

### Deploying Watch App app
1. Run build for Device on Venu2,
2. Move the PRG to Windows OS,
3. Move the .prg file into the garmin/app folder,
4. Disconnect device and allow for the app to be verified.

### Available for select devices
* Venu 2

## Usage
1. Open the app and press Start (top button) or tap the screen to begin the 10 hour day.
2. Press Start or tap again to choose what you are doing now: Work, Break, Lunch, Travel or Variable.
3. Answer the prompts as they come. "Yes" switches to the suggested activity.
4. To stop the workday early, choose **End day** at the bottom of the activity list and confirm. It is also in Settings.
5. Hold the bottom button for Settings: prompts on/off, travel times, and End day.

You can leave the app at any time. The day keeps running, and reopening the app picks up where it left off.

### Main screen
- Icon and name of the current activity
- Time in the current block, against its expected length for Break (15m), Lunch (30m) and Travel (30m). It turns red when over.
- Time used today in each category, and the **Pool**: variable time left after any overruns. It can go negative.
- Time left in the 10 hour day

### Prompts
| When | Prompt | Repeats | "Yes" |
|------|--------|---------|-------|
| Travel out time (default 9:00) and travel not started | Start travel? | every 15m until started | Travel |
| Travel home time (default 15:00) and home travel not started | Travel home? | every 15m until started | Travel |
| 30m into travel | Still traveling? | every 15m | stay ("No" opens the activity list) |
| 2h after the first work block starts, and 2h after lunch ends, with no break since | Take a break? | every 15m until a break | Break |
| Break past 15m or lunch past 30m | Back to work? | every 5m | Work |
| 10h after the start | Day ends and shows the summary | once | |

Lunch is started by hand and has no prompt to start it. Prompts can be turned off in Settings; the day end still happens.

While the app is closed, a background check runs about every 5 minutes. When a prompt is due, the watch asks you to reopen the app.

### Settings
Travel out and travel home times can be set on the watch (15 minute steps) or in the Garmin Connect app as HHMM numbers (900 = 9:00, 1500 = 15:00).

## Features
| Feature | Description | Status |
|---------|-------------|--------|
| 10 hour day | Start begins a 10 hour day in Variable time | ✅ |
| Activity switching | Work, Break, Lunch, Travel, Variable, with daily tallies against budgets | ✅ |
| Prompts | Travel, break and overrun prompts with vibration | ✅ |
| Background prompts | Wakes the app for prompts while it is closed | ✅ |
| Settings | Prompts on/off, travel times, end day | ✅ |
| Summary | Each category against its budget at the end of the day | ✅ |

## Diagrams
Activity flow and prompts:

```mermaid
stateDiagram-v2
    [*] --> Variable: Start
    Variable --> Travel: Start travel? (9:00)
    Travel --> Work
    Work --> Break: Take a break? (2h after work start / lunch end)
    Break --> Work: Back to work? (after 15m)
    Work --> Lunch: by hand
    Lunch --> Work: Back to work? (after 30m)
    Work --> Travel: Travel home? (15:00)
    Travel --> Variable
    Variable --> [*]: 10h after start, or End day
```

## Definitions
Block
: One continuous stretch of a single activity

Pool
: The 30m of variable time, minus variable time used and any time over budget in the other categories

## Development
Unit tests for the day and prompt rules are in `source/WorkdayRulesTest.mc`:

```
monkeyc --unit-test -d venu2 -f monkey.jungle -o bin/test.prg -y <developer_key>
monkeydo bin/test.prg venu2 /t
```

Debug builds add **Skip ahead** (+15 min) to Settings, so prompts can be tried in the simulator without waiting.

## Task Lists
- [x] Create the project
- [ ] Deploy sample application to watch
- [ ] Research testing

## License
This project is licensed under the [MIT License](https://opensource.org/licenses/MIT).

## Contact
- Email: [example@example.com](mailto:example@example.com)

---

<center>© 2025 Workday. All rights reserved.</center>

---
