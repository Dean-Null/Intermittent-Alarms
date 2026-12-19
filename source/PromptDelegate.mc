import Toybox.Lang;
import Toybox.WatchUi;

// Handles the answer to an interval prompt
class PromptDelegate extends WatchUi.ConfirmationDelegate {
    private var _kind as Number;

    function initialize(kind as Number) {
        ConfirmationDelegate.initialize();
        _kind = kind;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        getWorkdayApp().onPromptAnswered(_kind, response == WatchUi.CONFIRM_YES);
        return true;
    }
}

// Runs an action when the user confirms
class ConfirmActionDelegate extends WatchUi.ConfirmationDelegate {
    private var _action;

    function initialize(action as Method) {
        ConfirmationDelegate.initialize();
        _action = action;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            _action.invoke();
        }
        return true;
    }
}
