/* Yamagi Quake II PS4 & PS5 port: opens the savegames.
 *
 * This file is part of the Yamagi Quake II PS4 & PS5 port, and under the same
 * license as Yamagi Quake II: the GNU General Public License, version 2 or (at
 * your option) any later version.
 */

#include <stdio.h>


/* From the game */
FILE *Q_fopen(const char *file, const char *mode);

/* From the client, see sce_main.c. Weak, as elf2self finds it, not the linker */
__attribute__((weak)) char *quake2_getcwd(char *buf, size_t size);


/**
 * The games open their savegames in the working directory, but the kernel does
 * not let packages use relative paths.
 **/
FILE *
sce_fopen(const char *path, const char *mode) {
  char absolute[2048];
  char cwd[1024];

  if(path[0] != '/') {
    snprintf(absolute, sizeof(absolute), "%s/%s",
             quake2_getcwd(cwd, sizeof(cwd)), path);
    path = absolute;
  }

  return Q_fopen(path, mode);
}
