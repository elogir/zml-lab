#include "file_drop.h"

#include <gtk/gtk.h>

namespace {

FlMethodChannel* channel;

// The drag over the view, null when there's none: GTK has no signal for one
// coming in, only for it moving and leaving.
GdkDragContext* over = nullptr;

// Whether Flutter takes the files that are or were just over the view (its
// answer to `enter`): GTK has a drag leave before it drops.
bool takes_files = false;

// Tells the drag whether it can drop here.
void show_whether_taken(guint time) {
  gdk_drag_status(over,
                  takes_files ? GDK_ACTION_COPY : static_cast<GdkDragAction>(0),
                  time);
}

void on_answer(GObject* object, GAsyncResult* result, gpointer) {
  g_autoptr(FlMethodResponse) response = fl_method_channel_invoke_method_finish(
      FL_METHOD_CHANNEL(object), result, nullptr);
  FlValue* takes = response == nullptr
                       ? nullptr
                       : fl_method_response_get_result(response, nullptr);
  takes_files = takes != nullptr &&
                fl_value_get_type(takes) == FL_VALUE_TYPE_BOOL &&
                fl_value_get_bool(takes);
  // The pointer may be resting: no other motion would say so.
  if (over != nullptr) {
    show_whether_taken(GDK_CURRENT_TIME);
  }
}

gboolean on_motion(GtkWidget* widget, GdkDragContext* context, gint, gint,
                   guint time, gpointer) {
  if (gtk_drag_dest_find_target(widget, context, nullptr) == GDK_NONE) {
    return FALSE;
  }
  if (over == nullptr) {
    g_set_object(&over, context);
    takes_files = false;
    fl_method_channel_invoke_method(channel, "enter", nullptr, nullptr,
                                    on_answer, nullptr);
  }
  // Refused until Flutter answers, a few milliseconds later.
  show_whether_taken(time);
  return TRUE;
}

void on_leave(GtkWidget*, GdkDragContext*, guint, gpointer) {
  g_clear_object(&over);
  fl_method_channel_invoke_method(channel, "exit", nullptr, nullptr, nullptr,
                                  nullptr);
}

gboolean on_drop(GtkWidget* widget, GdkDragContext* context, gint, gint,
                 guint time, gpointer) {
  GdkAtom target = gtk_drag_dest_find_target(widget, context, nullptr);
  if (target == GDK_NONE || !takes_files) {
    return FALSE;
  }
  gtk_drag_get_data(widget, context, target, time);  // then on_files
  return TRUE;
}

void on_files(GtkWidget*, GdkDragContext* context, gint, gint,
              GtkSelectionData* data, guint, guint time, gpointer) {
  g_autoptr(FlValue) paths = fl_value_new_list();
  g_auto(GStrv) uris = gtk_selection_data_get_uris(data);
  for (gchar** uri = uris; uri != nullptr && *uri != nullptr; uri++) {
    // Null for what isn't a file here, a link say.
    g_autofree gchar* path = g_filename_from_uri(*uri, nullptr, nullptr);
    if (path != nullptr && g_utf8_validate(path, -1, nullptr)) {
      fl_value_append_take(paths, fl_value_new_string(path));
    }
  }
  fl_method_channel_invoke_method(channel, "drop", paths, nullptr, nullptr,
                                  nullptr);
  gtk_drag_finish(context, fl_value_get_length(paths) > 0, FALSE, time);
}

// The view is a place to drop files only while a screen takes them.
void on_call(FlMethodChannel*, FlMethodCall* call, gpointer view) {
  const gchar* method = fl_method_call_get_name(call);
  if (g_strcmp0(method, "start") == 0) {
    GtkTargetEntry files = {const_cast<gchar*>("text/uri-list"), 0, 0};
    gtk_drag_dest_set(GTK_WIDGET(view), static_cast<GtkDestDefaults>(0), &files,
                      1, GDK_ACTION_COPY);
  } else if (g_strcmp0(method, "stop") == 0) {
    gtk_drag_dest_unset(GTK_WIDGET(view));
    g_clear_object(&over);
  } else {
    fl_method_call_respond_not_implemented(call, nullptr);
    return;
  }
  fl_method_call_respond_success(call, nullptr, nullptr);
}

}  // namespace

void file_drop_init(FlView* view) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      "zml_lab/file_drop", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, on_call, view, nullptr);
  g_signal_connect(view, "drag-motion", G_CALLBACK(on_motion), nullptr);
  g_signal_connect(view, "drag-leave", G_CALLBACK(on_leave), nullptr);
  g_signal_connect(view, "drag-drop", G_CALLBACK(on_drop), nullptr);
  g_signal_connect(view, "drag-data-received", G_CALLBACK(on_files), nullptr);
}
