// The app settings edited in the Connect IQ app on the phone (resources/settings).
import Toybox.Application;
import Toybox.Lang;

(:background, :glance)
module Prefs {

    const DEFAULT_API_BASE = "https://crossly.net/api";

    function read(key as String) as String {
        try {
            var value = Application.Properties.getValue(key);
            if (value instanceof String) {
                return value;
            }
        } catch (e) {
            // A key that does not exist: treated as empty.
        }
        return "";
    }

    //! The Crossly Shop token (a Personal Access Token), or "" when none has been pasted yet.
    function token() as String {
        return Txt.cleanToken(read("token"));
    }

    function apiBase() as String {
        return Txt.cleanApiBase(read("apiBase"), DEFAULT_API_BASE);
    }
}
