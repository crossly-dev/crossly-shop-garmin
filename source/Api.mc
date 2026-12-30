// The read-only client for the Crossly Buyer API: GET <apiBase>/v1/buyer/glance with "Authorization: Bearer <token>".
// Requests go through the Garmin Connect app on the paired phone (Communications.makeWebRequest).
// The token is never logged and is sent to the api base only.
import Toybox.Communications;
import Toybox.Lang;
import Toybox.PersistedContent;

typedef ResponseData as Dictionary or String or PersistedContent.Iterator or Null;
typedef ResponseCallback as Method(responseCode as Number, data as ResponseData) as Void;

(:background)
module Api {

    // What a response means to the app. Every HTTP status and every Communications error maps to one of these.
    const OK = 0;
    const UNAUTHORIZED = 1; // 401: the token is wrong, revoked or expired
    const FORBIDDEN = 2;    // 403: the token holds none of the four read scopes
    const PHONE = 3;        // the watch cannot talk to the phone
    const NETWORK = 4;      // the phone could not reach Crossly
    const TOO_LARGE = 5;    // the response does not fit in this watch's memory
    const BUSY = 6;         // rate limited, or too many requests queued
    const INSECURE = 7;     // the api address is not https
    const SERVER = 8;       // anything else (a 404 or 5xx included): try again later
    const UNREADABLE = 9;   // a 200 whose body is not a glance

    const GLANCE_PATH = "/v1/buyer/glance";

    //! Maps makeWebRequest's response code (an HTTP status, or a negative Communications error) to a kind above.
    function classify(code as Number) as Number {
        if (code >= 200 && code < 300) {
            return OK;
        }
        switch (code) {
            case 401:
                return UNAUTHORIZED;
            case 403:
                return FORBIDDEN;
            case 429:  // Too Many Requests
            case -101: // BLE_QUEUE_FULL
                return BUSY;
            case -1:   // BLE_ERROR
            case -2:   // BLE_HOST_TIMEOUT
            case -5:   // BLE_REQUEST_CANCELLED
            case -103: // BLE_UNKNOWN_SEND_ERROR
            case -104: // BLE_CONNECTION_UNAVAILABLE
                return PHONE;
            case -3:    // BLE_SERVER_TIMEOUT
            case -4:    // BLE_NO_DATA
            case -300:  // NETWORK_REQUEST_TIMED_OUT
            case -1003: // REQUEST_CANCELLED
            case -1004: // REQUEST_CONNECTION_DROPPED
                return NETWORK;
            case -402: // NETWORK_RESPONSE_TOO_LARGE
            case -403: // NETWORK_RESPONSE_OUT_OF_MEMORY
                return TOO_LARGE;
            case -1001: // SECURE_CONNECTION_REQUIRED
                return INSECURE;
            default:
                // 0 UNKNOWN_ERROR, -102 BLE_REQUEST_TOO_LARGE, -200..-202 invalid request, -400 and -401 invalid
                // response (not JSON: a proxy or captive portal page), -1000 STORAGE_FULL, -1002 unsupported content
                // type, -1005..-1007 media errors, and every other HTTP status.
                return SERVER;
        }
    }

    //! The query of the one request: how many orders to list, and how many offers and price drops (each).
    function glanceParams(orders as Number, limit as Number) as Dictionary<Object, Object> {
        return { "orders" => orders.toString(), "limit" => limit.toString() } as Dictionary<Object, Object>;
    }

    //! GET <apiBase>/v1/buyer/glance?orders=&limit= : everything the watch shows, in one answer.
    function glance(orders as Number, limit as Number, callback as ResponseCallback) as Void {
        get(GLANCE_PATH, glanceParams(orders, limit), callback);
    }

    //! GET <apiBase><path>. The parameters are appended to the URL by the system (do not URL encode them).
    function get(path as String, params as Dictionary<Object, Object> or Null, callback as ResponseCallback) as Void {
        var options = {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => {
                "Authorization" => "Bearer " + Prefs.token(),
                "Accept" => "application/json"
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };
        Communications.makeWebRequest(Prefs.apiBase() + path, params, options, callback);
    }
}
