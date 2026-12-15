#include <limits.h>
#include <mach-o/dyld.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "client-update.h"

static int launch_error(const char *message) {
    fprintf(stderr, "ramshoot-client: %s\n", message);
    return 127;
}

int main(int argc, char **argv) {
    char raw_path[PATH_MAX];
    uint32_t raw_size = (uint32_t)sizeof raw_path;
    if (_NSGetExecutablePath(raw_path, &raw_size) != 0) {
        return launch_error("could not locate the installed game");
    }
    char executable[PATH_MAX];
    if (!realpath(raw_path, executable)) {
        perror("ramshoot-client: resolve installed game path");
        return 127;
    }
    // Expected layout: <bundle>/Contents/MacOS/Ramshoot
    char *slash = strrchr(executable, '/');
    if (!slash) {
        return launch_error("could not locate the MacOS bundle directory");
    }
    *slash = '\0';

    char launcher[PATH_MAX];
    char image[PATH_MAX];
    char resources[PATH_MAX];
    int launcher_length = snprintf(launcher, sizeof launcher, "%s/libexec/hirsel", executable);
    int image_length = snprintf(image, sizeof image, "%s/libexec/ramshoot-game", executable);
    if (launcher_length < 0 || (size_t)launcher_length >= sizeof launcher ||
        image_length < 0 || (size_t)image_length >= sizeof image) {
        return launch_error("installation path is too long");
    }

    char *contents_slash = strrchr(executable, '/');
    if (!contents_slash) {
        return launch_error("could not locate the bundle Contents directory");
    }
    *contents_slash = '\0';
    int resources_length = snprintf(resources, sizeof resources, "%s/Resources", executable);
    if (resources_length < 0 || (size_t)resources_length >= sizeof resources) {
        return launch_error("installation path is too long");
    }

    char bundle[PATH_MAX];
    memcpy(bundle, executable, strlen(executable) + 1);
    char *bundle_slash = strrchr(bundle, '/');
    char token[RAMSHOOT_UPDATE_TOKEN_LEN + 1];
    int updater = 0;
    if (bundle_slash && bundle_slash != bundle) {
        *bundle_slash = '\0';
        updater = ramshoot_update_start(bundle, argc, argv, token);
    }

    char **arguments = calloc((size_t)argc + 8, sizeof *arguments);
    if (!arguments) {
        return launch_error("could not allocate launcher arguments");
    }
    size_t out = 0;
    arguments[out++] = launcher;
    arguments[out++] = "launcher";
    arguments[out++] = "run";
    arguments[out++] = image;
    arguments[out++] = "--";
    for (int i = 1; i < argc; ++i) {
        // Finder / LaunchServices can pass a synthetic -psn_<hi>_<lo> argument.
        if (strncmp(argv[i], "-psn_", 5) == 0) {
            continue;
        }
        arguments[out++] = argv[i];
    }
    if (updater) {
        arguments[out++] = "--update-channel";
        arguments[out++] = token;
    }
    arguments[out] = NULL;

    // Hirsel resolves the game's Dir(".") grant at launch, where assets/music.rsopus lives.
    if (chdir(resources) != 0) {
        perror("ramshoot-client: open bundle Resources directory");
        free(arguments);
        return 127;
    }
    execv(launcher, arguments);
    perror("ramshoot-client: start Hirsel launcher");
    free(arguments);
    return 127;
}
