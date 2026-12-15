#ifndef RAMSHOOT_CLIENT_UPDATE_H
#define RAMSHOOT_CLIENT_UPDATE_H

#define RAMSHOOT_UPDATE_TOKEN_LEN 32

// Starts the built-in updater beside an interactive launch of the installed game at install
// (the bundle directory on Linux, Ramshoot.app on macOS). It creates the private channel
// /tmp/ramshoot-update-<token>, forks a helper that outlives the exec into the Hirsel
// launcher, and writes the token the game takes as --update-channel. Returns 0 and runs no
// helper for help, headless and capture runs, or when the channel cannot be created.
int ramshoot_update_start(const char *install, int argc, char **argv,
                          char token[RAMSHOOT_UPDATE_TOKEN_LEN + 1]);

#endif
