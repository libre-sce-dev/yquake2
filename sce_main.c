/* Yamagi Quake II PS4 & PS5 port: starts the game on the console.
 *
 * This file is part of the Yamagi Quake II PS4 & PS5 port, and under the same
 * license as Yamagi Quake II: the GNU General Public License, version 2 or (at
 * your option) any later version.
 */

#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <unistd.h>

#include <SDL3/SDL_main.h>


/* The main() of Yamagi Quake II, see sce.cmake */
int quake2_main(int argc, char **argv);


/* The kernel does not let packages use relative paths, and does not always know
 * the working directory. The game sets it to open a savegame, see sce_fopen.c */
static char workdir[1024];


uid_t
quake2_getuid(void) {
  return 1;
}


int
quake2_chdir(const char *path) {
  if(access(path, F_OK)) {
    return -1;
  }

  strlcpy(workdir, path, sizeof(workdir));
  return 0;
}


__attribute__((visibility("default"))) char *
quake2_getcwd(char *buf, size_t size) {
  strlcpy(buf, workdir, size);
  return buf;
}


typedef struct {
  char data[17];
  char padding[3];
} entitlement_label_t;

typedef struct {
  entitlement_label_t label;
  unsigned int status;
} addcont_info_t;

typedef struct {
  char data[16];
} mount_point_t;

int sceAppContentInitialize(const void *init, void *boot);
int sceAppContentGetAddcontInfoList(unsigned int service, addcont_info_t *list,
                                    unsigned int size, unsigned int *count);
int sceAppContentAddcontMount(unsigned int service,
                              const entitlement_label_t *label,
                              mount_point_t *mount_point);


/**
 * Mount the add-on content. The game has two search paths to spare: datadir,
 * which comes before the demo, for the full game, and cddir for one other.
 **/
static void
mount_addcont(const char **datadir, const char **cddir) {
  static mount_point_t dirs[64];
  addcont_info_t list[64];
  unsigned char init[32] = {0};
  unsigned char boot[40] = {0};
  unsigned int count = 0;
  char path[64];
  int err;

  sceAppContentInitialize(init, boot);

  if((err=sceAppContentGetAddcontInfoList(0, list, 64, &count)) < 0) {
    printf("Couldn't list the add-on content: 0x%08x\n", err);
    return;
  }

  /* The list may have content that is not installed, which does not mount */
  for(unsigned int i=0; i<count && i<64; i++) {
    if((err=sceAppContentAddcontMount(0, &list[i].label, &dirs[i])) < 0) {
      printf("Couldn't mount add-on content %.17s: 0x%08x\n",
             list[i].label.data, err);
      continue;
    }

    snprintf(path, sizeof(path), "%.16s/baseq2/pak0.pak", dirs[i].data);
    if(!access(path, F_OK)) {
      *datadir = dirs[i].data;
    } else {
      *cddir = dirs[i].data;
    }
  }
}


int
main(int argc, char **argv) {
  const char *datadir = "/app0";
  const char *cddir = 0;
  int fd;

  /* The game's console goes to the kernel log */
  if((fd=open("/dev/console", O_WRONLY)) >= 0) {
    dup2(fd, STDOUT_FILENO);
    dup2(fd, STDERR_FILENO);
    close(fd);
  }

  /* The game looks for its files here, as it can't find its own path */
  chdir("/app0");
  quake2_chdir("/app0");

  /* The game needs it, but uses XDG_DATA_HOME, which SDL sets */
  setenv("HOME", "/", 0);

  /* On a PS4 with a 4K screen, the console upscales. The PS5 is always in 4K. */
  setenv("VIDEOOUT_RESOLUTION", "1080", 0);

  mount_addcont(&datadir, &cddir);

  const char *args[] = {argv[0], "-datadir", datadir, "+set", "cddir", cddir, 0};

  return quake2_main(cddir ? 6 : 3, (char **)args);
}
