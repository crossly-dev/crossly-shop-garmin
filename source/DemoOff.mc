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

    //! Moves a demo build to its next answer and returns that answer's response code.
    function advance() as Number {
        return 200;
    }

    //! The body of the answer a demo build shows instead of asking the api.
    function body() as Dictionary or Null {
        return null;
    }
}
