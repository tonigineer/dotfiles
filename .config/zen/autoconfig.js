// Zen reads this from <install dir>/defaults/pref and then runs zen.cfg from
// the install dir. The sandbox is off because registering a stylesheet needs
// the privileged scope.
pref("general.config.filename", "zen.cfg");
pref("general.config.obscure_value", 0);
pref("general.config.sandbox_enabled", false);
