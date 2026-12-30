// These run against the simulator's real Application.Properties and Application.Storage: the same calls the watch
// makes when a token is pasted in the phone app.
import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function prefsReadTheTokenThatWasPasted(logger as Logger) as Boolean {
    Application.Properties.setValue("token", "  Bearer crossly_pat_test123 \n");
    var ok = Check.eq(logger, "cleaned", Prefs.token(), "crossly_pat_test123");
    Application.Properties.setValue("token", "");
    ok = Check.eq(logger, "empty", Prefs.token(), "") && ok;
    return ok;
}

(:test)
function prefsDefaults(logger as Logger) as Boolean {
    Application.Properties.setValue("apiBase", "");
    var ok = Check.eq(logger, "api base", Prefs.apiBase(), "https://crossly.net/api");
    Application.Properties.setValue("apiBase", "https://staging.crossly.net/api/");
    ok = Check.eq(logger, "custom api base", Prefs.apiBase(), "https://staging.crossly.net/api") && ok;
    Application.Properties.setValue("apiBase", "https://crossly.net/api");
    ok = Check.eq(logger, "unknown key", Prefs.read("doesNotExist"), "") && ok;
    ok = Check.eq(logger, "no currency setting: each row carries its own", Prefs.read("currencySymbol"), "") && ok;
    return ok;
}

(:test)
function cacheRemembersARejectedToken(logger as Logger) as Boolean {
    Cache.clearRejected();
    var ok = Check.yes(logger, "not rejected at first", !Cache.isRejected("crossly_pat_old"));
    Cache.markRejected("crossly_pat_old");
    ok = Check.yes(logger, "rejected", Cache.isRejected("crossly_pat_old")) && ok;
    ok = Check.yes(logger, "a new token is not", !Cache.isRejected("crossly_pat_new")) && ok;
    Cache.clearRejected();
    ok = Check.yes(logger, "cleared", !Cache.isRejected("crossly_pat_old")) && ok;
    return ok;
}

(:test)
function cacheKeepsTheSummaryPerToken(logger as Logger) as Boolean {
    Cache.saveSummary("crossly_pat_one", Summary.fromBody(Fixtures.ordersOnly()), 1798653851);
    var cached = Cache.summary("crossly_pat_one");
    if (cached == null) {
        logger.error("nothing cached");
        return false;
    }
    var ok = Check.at(logger, "headline", cached, Key.HEADLINE, "On its way: Le Creuset Dutch oven 5.5 qt, flame");
    ok = Check.at(logger, "orders", cached, Key.ORDERS, 2) && ok;
    ok = Check.yes(logger, "a count that was not readable is not stored", !cached.hasKey(Key.OFFERS)) && ok;
    ok = Check.at(logger, "loaded at", cached, Cache.LOADED_AT, 1798653851) && ok;
    ok = Check.eq(logger, "another token sees nothing", Cache.summary("crossly_pat_two"), null) && ok;
    Cache.markRejected("crossly_pat_one");
    ok = Check.eq(logger, "a rejected token loses its summary", Cache.summary("crossly_pat_one"), null) && ok;
    Cache.clearRejected();
    return ok;
}

//! A failed refresh never replaces the last good answer; a 401 drops it.
(:test)
function cachePersistStoresALoadForTheCurrentToken(logger as Logger) as Boolean {
    Application.Properties.setValue("token", "crossly_pat_persist");
    Cache.clearRejected();
    Cache.remove(Cache.KEY_SUMMARY);
    Cache.persist(Summary.outcome(500, null));
    var ok = Check.eq(logger, "a failed load stores nothing", Cache.summary("crossly_pat_persist"), null);
    Cache.persist(Summary.outcome(200, Fixtures.busy()));
    var cached = Cache.summary("crossly_pat_persist");
    ok = Check.yes(logger, "a good load is stored", cached != null) && ok;
    if (cached != null) {
        ok = Check.at(logger, "orders", cached, Key.ORDERS, 4) && ok;
    }
    Cache.persist(Summary.outcome(404, null));
    Cache.persist(Summary.outcome(429, Fixtures.rateLimited()));
    Cache.persist(Summary.outcome(403, Fixtures.insufficientScope()));
    Cache.persist(Summary.outcome(-104, null));
    cached = Cache.summary("crossly_pat_persist");
    ok = Check.yes(logger, "404, 429, 403 and no phone keep the last answer", cached != null) && ok;
    if (cached != null) {
        ok = Check.at(logger, "and it is the same answer", cached, Key.ORDERS, 4) && ok;
    }
    ok = Check.yes(logger, "and keep the token", !Cache.isRejected("crossly_pat_persist")) && ok;
    Cache.persist(Summary.outcome(401, Fixtures.invalidToken()));
    ok = Check.yes(logger, "a 401 marks the token", Cache.isRejected("crossly_pat_persist")) && ok;
    ok = Check.eq(logger, "and drops its summary", Cache.summary("crossly_pat_persist"), null) && ok;
    Cache.clearRejected();
    Application.Properties.setValue("token", "");
    return ok;
}

(:test)
function cacheRefreshIntervalComesFromTheLastAnswer(logger as Logger) as Boolean {
    Cache.remove(Cache.KEY_SUMMARY);
    var ok = Check.eq(logger, "nothing stored: 15 minutes", Cache.refreshSeconds("crossly_pat_wait"), 900);
    var body = Fixtures.empty();
    body.put("refreshAfterSeconds", 1800);
    Cache.saveSummary("crossly_pat_wait", Summary.fromBody(body), 1798653851);
    ok = Check.eq(logger, "what the answer asked for", Cache.refreshSeconds("crossly_pat_wait"), 1800) && ok;
    ok = Check.eq(logger, "another token", Cache.refreshSeconds("crossly_pat_other"), 900) && ok;
    Cache.remove(Cache.KEY_SUMMARY);
    return ok;
}
