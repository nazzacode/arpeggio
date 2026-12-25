-- short name for the same module: require("arpeggio.apgo") or dofile(".../apgo.lua")(ctx).apply()
return dofile((debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or ".") .. "/init.lua")
