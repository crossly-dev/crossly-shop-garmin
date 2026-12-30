import Toybox.Lang;
import Toybox.Test;

(:test)
function apiClassifyHttpStatuses(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "200", Api.classify(200), Api.OK);
    ok = Check.eq(logger, "204", Api.classify(204), Api.OK) && ok;
    ok = Check.eq(logger, "401", Api.classify(401), Api.UNAUTHORIZED) && ok;
    ok = Check.eq(logger, "403", Api.classify(403), Api.FORBIDDEN) && ok;
    ok = Check.eq(logger, "429", Api.classify(429), Api.BUSY) && ok;
    ok = Check.eq(logger, "400", Api.classify(400), Api.SERVER) && ok;
    ok = Check.eq(logger, "404", Api.classify(404), Api.SERVER) && ok;
    ok = Check.eq(logger, "500", Api.classify(500), Api.SERVER) && ok;
    ok = Check.eq(logger, "503", Api.classify(503), Api.SERVER) && ok;
    ok = Check.eq(logger, "302", Api.classify(302), Api.SERVER) && ok;
    return ok;
}

(:test)
function apiClassifyPhoneErrors(logger as Logger) as Boolean {
    var codes = [-1, -2, -5, -103, -104] as Array<Number>;
    var ok = true;
    for (var i = 0; i < codes.size(); i++) {
        ok = Check.eq(logger, codes[i].toString(), Api.classify(codes[i]), Api.PHONE) && ok;
    }
    return ok;
}

(:test)
function apiClassifyNetworkErrors(logger as Logger) as Boolean {
    var codes = [-3, -4, -300, -1003, -1004] as Array<Number>;
    var ok = true;
    for (var i = 0; i < codes.size(); i++) {
        ok = Check.eq(logger, codes[i].toString(), Api.classify(codes[i]), Api.NETWORK) && ok;
    }
    return ok;
}

(:test)
function apiClassifyTooLargeAndOutOfMemory(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "-402 response too large", Api.classify(-402), Api.TOO_LARGE);
    ok = Check.eq(logger, "-403 out of memory", Api.classify(-403), Api.TOO_LARGE) && ok;
    return ok;
}

(:test)
function apiClassifyOtherGarminErrors(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "-101 queue full", Api.classify(-101), Api.BUSY);
    ok = Check.eq(logger, "-1001 https required", Api.classify(-1001), Api.INSECURE) && ok;
    var server = [0, -102, -200, -201, -202, -400, -401, -1000, -1002, -1005, -1006, -1007, -9999] as Array<Number>;
    for (var i = 0; i < server.size(); i++) {
        ok = Check.eq(logger, server[i].toString(), Api.classify(server[i]), Api.SERVER) && ok;
    }
    return ok;
}

//! Every code the Communications module documents maps to a failure, never to OK.
(:test)
function apiClassifyNeverTreatsAnErrorAsOk(logger as Logger) as Boolean {
    var codes = [0, -1, -2, -3, -4, -5, -101, -102, -103, -104, -200, -201, -202, -300, -400, -401, -402, -403,
        -1000, -1001, -1002, -1003, -1004, -1005, -1006, -1007, 100, 199, 300, 400, 401, 403, 404, 429, 500] as Array<Number>;
    var ok = true;
    for (var i = 0; i < codes.size(); i++) {
        var kind = Api.classify(codes[i]);
        ok = Check.yes(logger, codes[i].toString() + " is a failure", kind != Api.OK && kind >= Api.UNAUTHORIZED && kind <= Api.SERVER) && ok;
    }
    return ok;
}

//! The one request of the app, and the smaller one of the background refresh.
(:test)
function apiGlanceRequest(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "path", Api.GLANCE_PATH, "/v1/buyer/glance");
    var params = Api.glanceParams(5, 3);
    ok = Check.eq(logger, "orders", params.get("orders"), "5") && ok;
    ok = Check.eq(logger, "limit", params.get("limit"), "3") && ok;
    ok = Check.eq(logger, "nothing else is sent", params.size(), 2) && ok;
    var counts = Api.glanceParams(0, 0);
    ok = Check.eq(logger, "counts only: orders", counts.get("orders"), "0") && ok;
    ok = Check.eq(logger, "counts only: limit", counts.get("limit"), "0") && ok;
    return ok;
}

//! Every attempt stays inside the contract's ranges (orders 0 to 10, limit 0 to 5) and asks for less than the last.
(:test)
function planAsksForLessEachTime(logger as Logger) as Boolean {
    var orders = GlancePlan.orders();
    var limits = GlancePlan.limits();
    var ok = Check.eq(logger, "as many limits as orders", limits.size(), orders.size());
    ok = Check.eq(logger, "first: orders", orders[0], 5) && ok;
    ok = Check.eq(logger, "first: limit", limits[0], 3) && ok;
    ok = Check.eq(logger, "last: the counts only", orders[orders.size() - 1] + limits[limits.size() - 1], 0) && ok;
    for (var i = 0; i < orders.size(); i++) {
        ok = Check.yes(logger, "orders in range at " + i, orders[i] >= 0 && orders[i] <= 10) && ok;
        ok = Check.yes(logger, "limit in range at " + i, limits[i] >= 0 && limits[i] <= 5) && ok;
        if (i > 0) {
            ok = Check.yes(logger, "smaller at " + i, orders[i] < orders[i - 1] && limits[i] < limits[i - 1]) && ok;
        }
    }
    return ok;
}

(:test)
function planRetriesOnlyWhenTheAnswerWasTooLarge(logger as Logger) as Boolean {
    var ok = Check.eq(logger, "too large: the next step", GlancePlan.next(0, Api.TOO_LARGE), 1);
    ok = Check.eq(logger, "too large again", GlancePlan.next(1, Api.TOO_LARGE), 2) && ok;
    ok = Check.eq(logger, "too large at the smallest: over", GlancePlan.next(2, Api.TOO_LARGE), -1) && ok;
    ok = Check.eq(logger, "ok: over", GlancePlan.next(0, Api.OK), -1) && ok;
    var kinds = [Api.UNAUTHORIZED, Api.FORBIDDEN, Api.PHONE, Api.NETWORK, Api.BUSY, Api.INSECURE, Api.SERVER, Api.UNREADABLE] as Array<Number>;
    for (var i = 0; i < kinds.size(); i++) {
        ok = Check.eq(logger, "no retry for kind " + kinds[i], GlancePlan.next(0, kinds[i]), -1) && ok;
    }
    return ok;
}
