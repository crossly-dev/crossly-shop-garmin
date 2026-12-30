// The state behind every screen: whether the watch is connected, the summary (headline and counts) and the lists.
// One instance for the app. Everything comes from ONE request, so the screens cannot disagree with each other, and
// opening a list or a detail costs no request.
import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

typedef Listener as Method() as Void;

//! Shared state constants.
module State {
    // connection()
    const NO_TOKEN = 0;
    const REJECTED = 1;
    const CONNECTED = 2;

    // Model.state
    const IDLE = 0;
    const LOADING = 1;
    const READY = 2;
    const FAILED = 3;

    //! A loaded answer older than this is reloaded when the first screen is shown again. The api reuses one answer
    //! for two minutes, so asking more often brings nothing new.
    const STALE_AFTER_SECONDS = 120;
}

class Model {
    var state as Number = State.IDLE;
    var failure as Number = Api.SERVER;
    //! The scope a 403 named as missing, when it named one.
    var missingScope as String or Null = null;
    //! The headline and counts on screen (Key.*), from the stored record or from the api. Null before any load.
    var summary as Dictionary or Null = null;
    //! The lists of the last good answer of this run. Null until one arrived.
    var glance as ShopGlance or Null = null;
    //! Unix seconds of the load behind `summary`, 0 when unknown.
    var loadedAt as Number = 0;

    private var _freshAt as Number = 0;
    private var _retryAt as Number = 0;
    private var _token as String = "";
    private var _loader as GlanceLoader or Null = null;
    private var _listener as Listener or Null = null;

    function initialize() {
        _token = Prefs.token();
        loadCached();
    }

    function connection() as Number {
        if (Demo.enabled()) {
            return State.CONNECTED;
        }
        var token = Prefs.token();
        if (token.length() == 0) {
            return State.NO_TOKEN;
        }
        return Cache.isRejected(token) ? State.REJECTED : State.CONNECTED;
    }

    //! Shows the summary of the last good load (this run's, or a background refresh's) until a fresh one arrives.
    function loadCached() as Void {
        var cached = Cache.summary(Prefs.token());
        if (cached != null) {
            summary = cached;
            var at = cached.get(Cache.LOADED_AT);
            loadedAt = at instanceof Number ? at : 0;
        }
    }

    private function forget() as Void {
        summary = null;
        glance = null;
        loadedAt = 0;
        missingScope = null;
        state = State.IDLE;
        _freshAt = 0;
        _retryAt = 0;
        // A response still on its way belongs to the old token: its loader is dropped, and its result is ignored.
        _loader = null;
    }

    //! The settings changed on the phone. A new token (first connect, another account) starts clean.
    function onSettingsChanged() as Void {
        var token = Prefs.token();
        if (!token.equals(_token)) {
            _token = token;
            Cache.clearRejected();
            Cache.remove(Cache.KEY_SUMMARY);
            forget();
        }
        refresh();
        WatchUi.requestUpdate();
    }

    function setListener(listener as Listener or Null) as Void {
        _listener = listener;
    }

    function refreshIfStale() as Void {
        if (Demo.enabled() && summary != null) {
            // A demo build moves to its next answer only when asked to refresh by hand.
            return;
        }
        if (state != State.LOADING && (_freshAt == 0 || Time.now().value() - _freshAt > State.STALE_AFTER_SECONDS)) {
            refresh();
        }
    }

    function refresh() as Void {
        if (connection() != State.CONNECTED || state == State.LOADING) {
            return;
        }
        if (Demo.enabled()) {
            var code = DemoBody.advance();
            onLoaded(code, DemoBody.body());
            return;
        }
        if (Time.now().value() < _retryAt) {
            // The api said when to ask again (a 429). The last answer stays on screen until then.
            state = State.FAILED;
            failure = Api.BUSY;
            WatchUi.requestUpdate();
            return;
        }
        state = State.LOADING;
        var loader = new GlanceLoader(method(:onResponse));
        _loader = loader;
        loader.start();
        WatchUi.requestUpdate();
    }

    function onResponse(code as Number, data as ResponseData) as Void {
        if (_loader == null) {
            return;
        }
        _loader = null;
        onLoaded(code, data);
    }

    //! One answer in, every screen updated. A failed load never hides what is already shown.
    function onLoaded(code as Number, data as ResponseData) as Void {
        var result = Summary.outcome(code, data);
        var now = Time.now().value();
        if (!Demo.enabled()) {
            Cache.persist(result);
        }
        if (Summary.isUnauthorized(result)) {
            // Cache.persist marked the token as rejected: the screen goes back to Not connected.
            forget();
        } else if (Summary.succeeded(result) && data instanceof Dictionary) {
            summary = result;
            glance = ShopData.parse(data);
            loadedAt = now;
            _freshAt = now;
            missingScope = null;
            state = State.READY;
        } else {
            state = State.FAILED;
            failure = Summary.failure(result);
            missingScope = failure == Api.FORBIDDEN ? Summary.requiredScope(data) : null;
            if (failure == Api.BUSY && code == 429) {
                _retryAt = now + Summary.retryAfter(data);
            }
        }
        var listener = _listener;
        if (listener != null) {
            listener.invoke();
        }
        WatchUi.requestUpdate();
    }
}
