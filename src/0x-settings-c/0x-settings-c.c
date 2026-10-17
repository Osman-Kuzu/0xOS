#include <gtk/gtk.h>
#include <stdio.h>
#include <stdlib.h>
static void run_tool(const char *t) {
  char cmd[512];
  snprintf(cmd, sizeof(cmd), "%s &", t);
  system(cmd);
}
static void on_row(GtkListBox *b, GtkListBoxRow *r, gpointer d) {
  const char *cmd = g_object_get_data(G_OBJECT(r), "cmd");
  if (cmd) run_tool(cmd);
}
int main(int argc, char **argv) {
  gtk_init(&argc, &argv);
  GtkWidget *w = gtk_window_new(GTK_WINDOW_TOPLEVEL);
  gtk_window_set_title(GTK_WINDOW(w), "Ayarlar - 0xOS (C)");
  gtk_window_set_default_size(GTK_WINDOW(w), 900, 600);
  GtkWidget *box = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
  GtkWidget *side = gtk_list_box_new();
  const char *names[] = {"WiFi","Bluetooth","Gorunum","Ekran","Ses","Klavye","Cihaz Tahta/PC","OPSEC","Efekt","Guncelle", NULL};
  const char *cmds[] = {"nm-connection-editor","blueman-manager","nwg-look","wdisplays","pavucontrol","xterm -e localectl", "/usr/local/bin/0x-device-choose", "/usr/local/bin/0xopsec status", "cat /etc/0xOS/tier", "/usr/local/bin/0xpm guncelle", NULL};
  for (int i = 0; names[i]; i++) {
    GtkWidget *r = gtk_list_box_row_new();
    GtkWidget *l = gtk_label_new(names[i]);
    gtk_container_add(GTK_CONTAINER(r), l);
    g_object_set_data(G_OBJECT(r), "cmd", (gpointer)cmds[i]);
    gtk_container_add(GTK_CONTAINER(side), r);
  }
  g_signal_connect(side, "row-activated", G_CALLBACK(on_row), NULL);
  gtk_box_pack_start(GTK_BOX(box), side, FALSE, FALSE, 0);
  GtkWidget *info = gtk_label_new("0xOS native C Ayarlar. Tikla ac.");
  gtk_box_pack_start(GTK_BOX(box), info, TRUE, TRUE, 0);
  gtk_container_add(GTK_CONTAINER(w), box);
  g_signal_connect(w, "destroy", G_CALLBACK(gtk_main_quit), NULL);
  gtk_widget_show_all(w);
  gtk_main();
  return 0;
}
