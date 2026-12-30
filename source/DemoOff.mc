// The normal build: no demo data. monkey.demo.jungle swaps this file for the files in demo/.
import Toybox.Lang;

(:live, :glance)
module Demo {

    function enabled() as Boolean {
        return false;
    }

    //! The summary the glance shows in a demo build.
    function summary() as Dictionary {
        return {} as Dictionary;
    }
}

(:live)
module DemoBody {

    //! The glance answer a demo build shows instead of asking the api.
    function body() as Dictionary {
        return {} as Dictionary;
    }
}
