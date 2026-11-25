#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <filesystem>
#include <string>

#include "flutter_window.h"
#include "utils.h"

namespace {
// COM must outlive the Flutter window and plugins that may use it.
struct ComCleanup {
  ~ComCleanup() { ::CoUninitialize(); }
};
}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  if (FAILED(::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED))) {
    return EXIT_FAILURE;
  }
  [[maybe_unused]] const ComCleanup com_cleanup{};

  // Store activation and shortcuts need not start in the install directory.
  std::wstring executable(32768, L'\0');
  const DWORD capacity = static_cast<DWORD>(executable.size());
  const DWORD length = GetModuleFileNameW(nullptr, executable.data(), capacity);
  if (length == 0 || length >= capacity) {
    return EXIT_FAILURE;
  }
  executable.resize(length);
  const auto data_path = std::filesystem::path(executable).parent_path() / L"data";
  flutter::DartProject project(data_path.wstring());

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"Mikiosk", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  BOOL status;
  while ((status = ::GetMessage(&msg, nullptr, 0, 0)) > 0) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  return status == -1 ? EXIT_FAILURE : EXIT_SUCCESS;
}
