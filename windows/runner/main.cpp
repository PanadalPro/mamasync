#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>
#include <cwctype>
#include <string>
#include <vector>

#include "flutter_window.h"
#include "utils.h"

namespace {

constexpr wchar_t kInstanceMutexName[] = L"Local\\ai.atendai.mamasync";
constexpr wchar_t kWindowClassName[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
constexpr ULONG_PTR kDocumentCopyDataId = 0x4D4D5301;

bool IsMmsPath(const std::wstring& value) {
  if (value.size() < 4) {
    return false;
  }

  std::wstring suffix = value.substr(value.size() - 4);
  std::transform(suffix.begin(), suffix.end(), suffix.begin(),
                 [](wchar_t character) {
                   return static_cast<wchar_t>(std::towlower(character));
                 });
  return suffix == L".mms";
}

std::vector<std::wstring> DocumentArguments() {
  std::vector<std::wstring> documents;
  for (const auto& argument : GetCommandLineArgumentsWide()) {
    if (IsMmsPath(argument)) {
      documents.push_back(argument);
    }
  }
  return documents;
}

bool ForwardDocumentsToRunningInstance(
    const std::vector<std::wstring>& documents) {
  HWND window = nullptr;
  for (int attempt = 0; attempt < 50 && window == nullptr; ++attempt) {
    window = ::FindWindowW(kWindowClassName, nullptr);
    if (window == nullptr) {
      ::Sleep(100);
    }
  }
  if (window == nullptr) {
    return false;
  }

  for (const auto& document : documents) {
    COPYDATASTRUCT copy_data{};
    copy_data.dwData = kDocumentCopyDataId;
    copy_data.cbData =
        static_cast<DWORD>((document.size() + 1) * sizeof(wchar_t));
    copy_data.lpData = const_cast<wchar_t*>(document.c_str());

    DWORD_PTR result = 0;
    if (!::SendMessageTimeoutW(window, WM_COPYDATA, 0,
                               reinterpret_cast<LPARAM>(&copy_data),
                               SMTO_ABORTIFHUNG, 5000, &result) || result == 0) {
      return false;
    }
  }
  return true;
}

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
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  const auto document_arguments = DocumentArguments();
  HANDLE instance_mutex = ::CreateMutexW(nullptr, TRUE, kInstanceMutexName);
  if (instance_mutex == nullptr) {
    ::CoUninitialize();
    return EXIT_FAILURE;
  }

  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    if (ForwardDocumentsToRunningInstance(document_arguments)) {
      ::CloseHandle(instance_mutex);
      ::CoUninitialize();
      return EXIT_SUCCESS;
    }

    const DWORD wait_result = ::WaitForSingleObject(instance_mutex, 5000);
    if (wait_result != WAIT_OBJECT_0 && wait_result != WAIT_ABANDONED) {
      ::CloseHandle(instance_mutex);
      ::CoUninitialize();
      return EXIT_FAILURE;
    }
  }

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  std::vector<std::string> initial_document_paths;
  initial_document_paths.reserve(document_arguments.size());
  for (const auto& path : document_arguments) {
    initial_document_paths.push_back(Utf8FromUtf16(path.c_str()));
  }

  FlutterWindow window(project, std::move(initial_document_paths));
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"mamasync", origin, size)) {
    ::ReleaseMutex(instance_mutex);
    ::CloseHandle(instance_mutex);
    ::CoUninitialize();
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::ReleaseMutex(instance_mutex);
  ::CloseHandle(instance_mutex);
  ::CoUninitialize();
  return EXIT_SUCCESS;
}
