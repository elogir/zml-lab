// The zml-lab command on Linux: lib/main_cli.dart on a Flutter engine without
// a window, as Launch in macos/Runner/AppDelegate.swift starts it on macOS.
//
// It's on Flutter's embedder library (native/README.md), not on the GTK one
// `flutter build linux` apps use: that one wants a display and loads the GPU's
// driver, and the command runs on servers, beside the benchmarked one. This
// needs neither, nor anything installed; pictures are drawn on the CPU.
//
// Built by tool/linux_cli.sh.

#include <fcntl.h>
#include <limits.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#include <chrono>
#include <condition_variable>
#include <mutex>
#include <queue>
#include <string>
#include <thread>
#include <vector>

#include "flutter_embedder.h"

namespace {

// The engine's platform tasks, run by the main thread at their time.
class Tasks {
 public:
  void Post(FlutterTask task, uint64_t at) {
    {
      std::lock_guard<std::mutex> lock(mutex_);
      tasks_.push({at, order_++, task});
    }
    posted_.notify_one();
  }

  [[noreturn]] void Run(FlutterEngine engine) {
    std::unique_lock<std::mutex> lock(mutex_);
    while (true) {
      if (tasks_.empty()) {
        posted_.wait(lock);
        continue;
      }
      const Task next = tasks_.top();
      const uint64_t now = FlutterEngineGetCurrentTime();
      if (next.at > now) {
        posted_.wait_for(lock, std::chrono::nanoseconds(next.at - now));
        continue;
      }
      tasks_.pop();
      lock.unlock();
      FlutterEngineRunTask(engine, &next.task);
      lock.lock();
    }
  }

 private:
  struct Task {
    uint64_t at;
    uint64_t order;
    FlutterTask task;
    bool operator<(const Task& other) const {
      return at != other.at ? at > other.at : order > other.order;
    }
  };

  std::mutex mutex_;
  std::condition_variable posted_;
  std::priority_queue<Task> tasks_;
  uint64_t order_ = 0;
};

// Where the command's files are: it may be run through a symlink.
std::string Folder() {
  char path[PATH_MAX];
  const ssize_t length = readlink("/proc/self/exe", path, sizeof(path));
  if (length <= 0) return ".";
  const std::string exe(path, length);
  return exe.substr(0, exe.rfind('/'));
}

}  // namespace

int main(int argc, char** argv) {
  // The engine logs to stderr. It starts with stderr closed off; Dart puts it
  // back (the copy's number is its first argument).
  const int stderr_copy = dup(STDERR_FILENO);
  const int null = open("/dev/null", O_WRONLY);
  dup2(null, STDERR_FILENO);
  close(null);
  const auto fail = [&](const char* why) {
    dup2(stderr_copy, STDERR_FILENO);
    fprintf(stderr, "zml-lab: %s\n", why);
    return 70;
  };
  // `zml-lab ls | head`: Dart sees the write fail instead.
  signal(SIGPIPE, SIG_IGN);

  const std::string folder = Folder();
  const std::string assets = folder + "/data/flutter_assets";
  const std::string icu = folder + "/data/icudtl.dat";
  const std::string app = folder + "/lib/libapp.so";

  const std::string copy = std::to_string(stderr_copy);
  std::vector<const char*> arguments = {copy.c_str()};
  for (int i = 1; i < argc; i++) arguments.push_back(argv[i]);

  static Tasks tasks;
  static const std::thread::id main_thread = std::this_thread::get_id();

  FlutterTaskRunnerDescription platform = {};
  platform.struct_size = sizeof(platform);
  platform.identifier = 1;
  platform.runs_task_on_current_thread_callback = [](void*) {
    return std::this_thread::get_id() == main_thread;
  };
  platform.post_task_callback = [](FlutterTask task, uint64_t at, void*) {
    tasks.Post(task, at);
  };
  FlutterCustomTaskRunners runners = {};
  runners.struct_size = sizeof(runners);
  runners.platform_task_runner = &platform;

  // There's no view to draw to: what's drawn is Dart's own pictures.
  FlutterRendererConfig renderer = {};
  renderer.type = kSoftware;
  renderer.software.struct_size = sizeof(renderer.software);
  renderer.software.surface_present_callback = [](void*, const void*, size_t,
                                                  size_t) { return true; };

  FlutterProjectArgs project = {};
  project.struct_size = sizeof(project);
  project.assets_path = assets.c_str();
  project.icu_data_path = icu.c_str();
  project.custom_task_runners = &runners;
  project.dart_entrypoint_argc = static_cast<int>(arguments.size());
  project.dart_entrypoint_argv = arguments.data();
  // No plugin has a native half here: whatever asks is told so.
  project.platform_message_callback = [](const FlutterPlatformMessage* message,
                                         void* engine) {
    if (message->response_handle != nullptr) {
      FlutterEngineSendPlatformMessageResponse(
          *static_cast<FlutterEngine*>(engine), message->response_handle,
          nullptr, 0);
    }
  };

  if (FlutterEngineRunsAOTCompiledDartCode()) {
    FlutterEngineAOTDataSource source = {};
    source.type = kFlutterEngineAOTDataSourceTypeElfPath;
    source.elf_path = app.c_str();
    if (FlutterEngineCreateAOTData(&source, &project.aot_data) != kSuccess) {
      return fail("its files are incomplete: install it again");
    }
  }

  static FlutterEngine engine = nullptr;
  if (FlutterEngineInitialize(FLUTTER_ENGINE_VERSION, &renderer, &project,
                              &engine, &engine) != kSuccess ||
      FlutterEngineRunInitialized(engine) != kSuccess) {
    return fail("the Flutter engine didn't start");
  }
  // Until Dart exits.
  tasks.Run(engine);
}
