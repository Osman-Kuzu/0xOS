/* 0xpm v3 - 0xOS package manager (C + libalpm)
 *
 * Same engine as pacman (libalpm): same repos, same DB, same solver.
 * 0xpm adds a bilingual interface + catalog + queue + edition sets.
 *
 * v3 scope: search, info (read-only) + install, remove, update
 * (transaction engine: prepare/commit, --noconfirm equivalent).
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <inttypes.h>
#include <sys/utsname.h>
#include <unistd.h>
#include <alpm.h>
#include <alpm_list.h>

#define S(x) ((x) ? (x) : "-")

static alpm_handle_t *g_h = NULL;

/* ---------- pacman.conf parsing (Server + Include) ---------- */

#define MAX_REPOS 32
#define MAX_SERVERS 16

typedef struct {
  char name[64];
  char *servers[MAX_SERVERS];
  int nservers;
} Repo;

static Repo repos[MAX_REPOS];
static int nrepos = 0;
static char arch[128] = "x86_64";

static char *trim(char *s) {
  while (*s && isspace((unsigned char)*s))
    s++;
  char *e = s + strlen(s);
  while (e > s && isspace((unsigned char)*(e - 1)))
    *--e = '\0';
  return s;
}

/* expand $repo / $arch variables */
static char *expand_vars(const char *templ, const char *repo) {
  size_t len = strlen(templ) + strlen(repo) + strlen(arch) + 1;
  char *out = malloc(len);
  char *p = out;
  if (!out)
    return NULL;
  for (const char *s = templ; *s; s++) {
    if (s[0] == '$' && strncmp(s, "$repo", 5) == 0) {
      strcpy(p, repo);
      p += strlen(repo);
      s += 4;
    } else if (s[0] == '$' && strncmp(s, "$arch", 5) == 0) {
      strcpy(p, arch);
      p += strlen(arch);
      s += 4;
    } else {
      *p++ = *s;
    }
  }
  *p = '\0';
  return out;
}

static Repo *find_repo(const char *name) {
  for (int i = 0; i < nrepos; i++)
    if (strcmp(repos[i].name, name) == 0)
      return &repos[i];
  if (nrepos >= MAX_REPOS || strcmp(name, "options") == 0)
    return NULL;
  Repo *r = &repos[nrepos++];
  snprintf(r->name, sizeof(r->name), "%s", name);
  r->nservers = 0;
  return r;
}

static void add_server(Repo *r, const char *raw, const char *repo_name) {
  if (r->nservers >= MAX_SERVERS)
    return;
  char *u = expand_vars(raw, repo_name);
  if (u)
    r->servers[r->nservers++] = u;
}

static int parse_file(const char *path, Repo **active, int depth) {
  if (depth > 4)
    return 0;
  FILE *f = fopen(path, "r");
  if (!f)
    return -1;
  char line[1024];
  while (fgets(line, sizeof(line), f)) {
    char *s = trim(line);
    if (*s == '\0' || *s == '#')
      continue;
    if (s[0] == '[') {
      char *k = strchr(s, ']');
      if (!k)
        continue;
      *k = '\0';
      *active = find_repo(trim(s + 1));
      continue;
    }
    if (!*active)
      continue;
    char *eq = strchr(s, '=');
    if (!eq)
      continue;
    *eq = '\0';
    char *key = trim(s);
    char *val = trim(eq + 1);
    if (strcmp(key, "Server") == 0) {
      add_server(*active, val, (*active)->name);
    } else if (strcmp(key, "Include") == 0) {
      parse_file(val, active, depth + 1);
    }
  }
  fclose(f);
  return 0;
}

static int read_conf(void) {
  struct utsname u;
  if (uname(&u) == 0)
    snprintf(arch, sizeof(arch), "%s", u.machine);
  Repo *active = NULL;
  if (parse_file("/etc/pacman.conf", &active, 0) != 0) {
    fprintf(stderr, "0xpm ERROR: cannot read /etc/pacman.conf.\n");
    return -1;
  }
  return 0;
}

/* ---------- alpm ---------- */

static int pm_init(void) {
  alpm_errno_t e = 0;
  g_h = alpm_initialize("/", "/var/lib/pacman", &e);
  if (!g_h) {
    fprintf(stderr, "0xpm ERROR: alpm init failed: %s\n", alpm_strerror(e));
    return -1;
  }
  return 0;
}

static int register_repos(void) {
  for (int i = 0; i < nrepos; i++) {
    alpm_db_t *db = alpm_register_syncdb(g_h, repos[i].name, ALPM_SIG_USE_DEFAULT);
    if (!db) {
      fprintf(stderr, "0xpm warning: '%s' not registered: %s\n",
              repos[i].name, alpm_strerror(alpm_errno(g_h)));
      continue;
    }
    for (int j = 0; j < repos[i].nservers; j++) {
      if (alpm_db_add_server(db, repos[i].servers[j]) != 0)
        fprintf(stderr, "0xpm warning: cannot add server '%s': %s\n",
                repos[i].servers[j], alpm_strerror(alpm_errno(g_h)));
    }
    if (alpm_db_set_usage(db, ALPM_DB_USAGE_ALL) != 0)
      fprintf(stderr, "0xpm warning: cannot set usage for '%s'.\n", repos[i].name);
  }
  return 0;
}

/* ---------- commands ---------- */

/* escape regex specials: plain-text search ("c++" must work) */
static char *escape_regex(const char *s) {
  const char *special = ".+*?()|[]{}^$\\";
  size_t len = 1;
  for (const char *p = s; *p; p++)
    len += (strchr(special, *p) ? 2 : 1);
  char *out = malloc(len);
  char *q = out;
  if (!out)
    return NULL;
  for (const char *p = s; *p; p++) {
    if (strchr(special, *p))
      *q++ = '\\';
    *q++ = *p;
  }
  *q = '\0';
  return out;
}

static int search_one_db(alpm_db_t *db, alpm_list_t *needles, int *n) {
  alpm_list_t *res = NULL;
  if (alpm_db_search(db, needles, &res) != 0)
    return -1;
  for (alpm_list_t *j = res; j; j = alpm_list_next(j)) {
    alpm_pkg_t *p = (alpm_pkg_t *)j->data;
    const char *name = alpm_pkg_get_name(p);
    int installed = alpm_db_get_pkg(alpm_get_localdb(g_h), name) ? 1 : 0;
    printf("%s/%s %s%s\n    %s\n", S(alpm_db_get_name(db)), S(name),
           S(alpm_pkg_get_version(p)), installed ? " [installed]" : "",
           S(alpm_pkg_get_desc(p)));
    (*n)++;
  }
  alpm_list_free(res);
  return 0;
}

static int cmd_search(const char *term) {
  char *esc = escape_regex(term);
  if (!esc)
    return 1;
  alpm_list_t *needles = alpm_list_add(NULL, esc);
  int n = 0;
  for (alpm_list_t *i = alpm_get_syncdbs(g_h); i; i = alpm_list_next(i)) {
    alpm_db_t *db = (alpm_db_t *)i->data;
    if (search_one_db(db, needles, &n) != 0)
      fprintf(stderr, "0xpm warning: '%s' search failed.\n", S(alpm_db_get_name(db)));
  }
  if (search_one_db(alpm_get_localdb(g_h), needles, &n) != 0)
    fprintf(stderr, "0xpm warning: installed packages search failed.\n");
  free(esc);
  alpm_list_free(needles);
  if (!n)
    printf("0xpm: '%s' not found.\n", term);
  return 0;
}

static void print_package(alpm_pkg_t *p, const char *src, int installed) {
  printf("Repo       : %s\n", src);
  printf("Name       : %s\n", S(alpm_pkg_get_name(p)));
  printf("Version    : %s\n", S(alpm_pkg_get_version(p)));
  printf("Description: %s\n", S(alpm_pkg_get_desc(p)));
  printf("URL        : %s\n", S(alpm_pkg_get_url(p)));
  printf("Arch       : %s\n", S(alpm_pkg_get_arch(p)));
  printf("Size       : %" PRIdMAX " bytes\n", (intmax_t)alpm_pkg_get_isize(p));
  if (installed) {
    printf("Status     : installed (%s)\n",
           alpm_pkg_get_reason(p) == ALPM_PKG_REASON_EXPLICIT ? "explicit" : "dependency");
  }
  alpm_list_t *d = alpm_pkg_get_depends(p);
  if (d) {
    printf("Depends    :");
    for (alpm_list_t *i = d; i; i = alpm_list_next(i)) {
      alpm_depend_t *dep = (alpm_depend_t *)i->data;
      printf(" %s", dep->name);
    }
    printf("\n");
  }
}

static int cmd_info(const char *name) {
  alpm_list_t *i;
  for (i = alpm_get_syncdbs(g_h); i; i = alpm_list_next(i)) {
    alpm_db_t *db = (alpm_db_t *)i->data;
    alpm_pkg_t *p = alpm_db_get_pkg(db, name);
    if (p) {
      print_package(p, S(alpm_db_get_name(db)), 0);
      return 0;
    }
  }
  alpm_pkg_t *p = alpm_db_get_pkg(alpm_get_localdb(g_h), name);
  if (p) {
    print_package(p, "installed", 1);
    return 0;
  }
  fprintf(stderr, "0xpm ERROR: '%s' not in repos or system. Try '0xpm update' first.\n", name);
  return 1;
}

/* ---------- transactions (need root, --noconfirm equivalent) ---------- */

static int need_root(void) {
  if (geteuid() != 0) {
    fprintf(stderr, "0xpm ERROR: this command needs root: sudo 0xpm ...\n");
    return 0;
  }
  return 1;
}

static void on_event(void *ctx, alpm_event_t *ev) {
  (void)ctx;
  if (!ev)
    return;
  switch (ev->type) {
  case ALPM_EVENT_CHECKDEPS_START:
    printf("[1/4] checking dependencies...\n");
    break;
  case ALPM_EVENT_RESOLVEDEPS_START:
    printf("[2/4] resolving dependencies...\n");
    break;
  case ALPM_EVENT_INTERCONFLICTS_START:
    printf("[3/4] checking conflicts...\n");
    break;
  case ALPM_EVENT_TRANSACTION_START:
    printf("[4/4] applying...\n");
    break;
  case ALPM_EVENT_DB_RETRIEVE_START:
    printf("syncing databases...\n");
    break;
  case ALPM_EVENT_PKG_RETRIEVE_START:
    printf("downloading packages...\n");
    break;
  default:
    break;
  }
}

static void on_question(void *ctx, alpm_question_t *q) {
  /* unattended installs: answer yes (pacman --noconfirm equivalent) */
  (void)ctx;
  if (!q)
    return;
  fprintf(stderr, "0xpm: question auto-yes (type %d)\n", q->type);
  ((alpm_question_any_t *)q)->answer = 1;
}

static void on_progress(void *ctx, alpm_progress_t goal, const char *name, int percent,
                        size_t n, size_t t) {
  (void)ctx;
  (void)n;
  (void)t;
  static int last = -1;
  int bucket = percent / 10;
  if ((goal == ALPM_PROGRESS_ADD_START || goal == ALPM_PROGRESS_UPGRADE_START ||
       goal == ALPM_PROGRESS_DOWNGRADE_START || goal == ALPM_PROGRESS_REINSTALL_START ||
       goal == ALPM_PROGRESS_REMOVE_START) && bucket != last) {
    last = bucket;
    printf("\rprogress: %s %d%%", S(name), percent);
    if (percent >= 100)
      printf("\n");
    fflush(stdout);
  }
}

static int tx_abort(const char *where) {
  fprintf(stderr, "0xpm ERROR: %s: %s\n", where, alpm_strerror(alpm_errno(g_h)));
  alpm_trans_release(g_h);
  return 1;
}

/* run a prepared transaction */
static int run_transaction(void) {
  alpm_list_t *data = NULL;
  if (alpm_trans_prepare(g_h, &data) != 0)
    return tx_abort("prepare");
  alpm_list_free(data);
  data = NULL;
  if (alpm_trans_commit(g_h, &data) != 0)
    return tx_abort("commit");
  return 0;
}

static void install_callbacks(void) {
  alpm_option_set_eventcb(g_h, on_event, NULL);
  alpm_option_set_questioncb(g_h, on_question, NULL);
  alpm_option_set_progresscb(g_h, on_progress, NULL);
}

static int sync_dbs(int force) {
  alpm_list_t *dbs = NULL;
  for (alpm_list_t *i = alpm_get_syncdbs(g_h); i; i = alpm_list_next(i))
    dbs = alpm_list_add(dbs, i->data);
  int rc = alpm_db_update(g_h, dbs, force);
  alpm_list_free(dbs);
  if (rc < 0) {
    fprintf(stderr, "0xpm warning: databases not synced (offline?).\n");
    return 1;
  }
  return 0;
}

static int cmd_install(int n, char **names) {
  if (!need_root())
    return 1;
  sync_dbs(0);
  alpm_list_t *syncs = alpm_get_syncdbs(g_h);
  if (alpm_trans_init(g_h, ALPM_TRANS_FLAG_NEEDED) != 0)
    return tx_abort("init");
  for (int k = 0; k < n; k++) {
    alpm_pkg_t *sp = alpm_find_dbs_satisfier(g_h, syncs, names[k]);
    if (!sp) {
      fprintf(stderr, "0xpm ERROR: '%s' not found. Try '0xpm update' first.\n", names[k]);
      return tx_abort("lookup");
    }
    if (alpm_add_pkg(g_h, sp) != 0)
      return tx_abort("add");
  }
  return run_transaction();
}

static int cmd_remove(int n, char **names) {
  if (!need_root())
    return 1;
  alpm_db_t *local = alpm_get_localdb(g_h);
  if (alpm_trans_init(g_h, 0) != 0)
    return tx_abort("init");
  for (int k = 0; k < n; k++) {
    alpm_pkg_t *lp = alpm_db_get_pkg(local, names[k]);
    if (!lp) {
      fprintf(stderr, "0xpm ERROR: '%s' is not installed.\n", names[k]);
      return tx_abort("lookup");
    }
    if (alpm_remove_pkg(g_h, lp) != 0)
      return tx_abort("remove");
  }
  return run_transaction();
}

static int cmd_update(void) {
  if (!need_root())
    return 1;
  sync_dbs(1);
  if (alpm_trans_init(g_h, 0) != 0)
    return tx_abort("init");
  int avail = alpm_sync_sysupgrade(g_h, 0);
  if (avail < 0)
    return tx_abort("query");
  if (avail == 0) {
    printf("0xpm: system is up to date.\n");
    alpm_trans_release(g_h);
    return 0;
  }
  return run_transaction();
}

static int streq_any(const char *s, const char *a, const char *b) {
  return strcmp(s, a) == 0 || strcmp(s, b) == 0;
}

static int cmd_install_file(int n, char **files) {
  if (!need_root())
    return 1;
  if (alpm_trans_init(g_h, ALPM_TRANS_FLAG_NEEDED) != 0)
    return tx_abort("init");
  for (int k = 0; k < n; k++) {
    alpm_pkg_t *sp = NULL;
    if (alpm_pkg_load(g_h, files[k], 1, ALPM_SIG_USE_DEFAULT, &sp) != 0 || !sp) {
      fprintf(stderr, "0xpm ERROR: '%s' yuklenemedi.\n", files[k]);
      return tx_abort("dosya");
    }
    if (alpm_add_pkg(g_h, sp) != 0)
      return tx_abort("ekleme");
  }
  return run_transaction();
}

static void help(void) {
  printf("0xpm v3 - 0xOS package manager (C + libalpm)\n"
         "  search <term>     search repos       (alias: ara)\n"
         "  info <package>    show version/deps  (alias: bilgi)\n"
         "  install <pkgs...> install (root)     (alias: kur)\n"
         "  install-file <f...> local file install (alias: dosya-kur)\n"
         "  remove <pkgs...>  remove (root)      (alias: sil)\n"
         "  update            upgrade system     (alias: guncelle)\n"
         "  help              this text          (alias: yardim)\n");
}

int main(int argc, char **argv) {
  if (argc < 2) {
    help();
    return 0;
  }
  if (pm_init() != 0)
    return 1;
  if (read_conf() != 0) {
    alpm_release(g_h);
    return 1;
  }
  register_repos();
  install_callbacks();

  int rc = 0;
  if (streq_any(argv[1], "search", "ara")) {
    if (argc < 3) {
      fprintf(stderr, "0xpm ERROR: usage: 0xpm search <term>\n");
      rc = 1;
    } else {
      for (int i = 2; i < argc; i++)
        rc |= cmd_search(argv[i]);
    }
  } else if (streq_any(argv[1], "info", "bilgi")) {
    if (argc != 3) {
      fprintf(stderr, "0xpm ERROR: usage: 0xpm info <package>\n");
      rc = 1;
    } else {
      rc = cmd_info(argv[2]);
    }
  } else if (streq_any(argv[1], "install", "kur")) {
    if (argc < 3) {
      fprintf(stderr, "0xpm ERROR: usage: 0xpm install <packages...>\n");
      rc = 1;
    } else {
      rc = cmd_install(argc - 2, argv + 2);
    }
  } else if (streq_any(argv[1], "install-file", "dosya-kur")) {
    if (argc < 3) {
      fprintf(stderr, "0xpm ERROR: usage: 0xpm install-file <files...>\n");
      rc = 1;
    } else {
      rc = cmd_install_file(argc - 2, argv + 2);
    }
  } else if (streq_any(argv[1], "remove", "sil")) {
    if (argc < 3) {
      fprintf(stderr, "0xpm ERROR: usage: 0xpm remove <packages...>\n");
      rc = 1;
    } else {
      rc = cmd_remove(argc - 2, argv + 2);
    }
  } else if (streq_any(argv[1], "update", "guncelle")) {
    rc = cmd_update();
  } else if (streq_any(argv[1], "help", "yardim") || strcmp(argv[1], "-h") == 0 ||
             strcmp(argv[1], "--help") == 0) {
    help();
  } else {
    fprintf(stderr, "0xpm ERROR: unknown command '%s' (search|info|install|install-file|remove|update|help)\n",
            argv[1]);
    rc = 1;
  }
  alpm_release(g_h);
  for (int i = 0; i < nrepos; i++)
    for (int j = 0; j < repos[i].nservers; j++)
      free(repos[i].servers[j]);
  return rc;
}
