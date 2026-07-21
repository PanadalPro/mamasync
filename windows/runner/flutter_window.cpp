#include "flutter_window.h"

#include <shlobj.h>

#include <optional>
#include <utility>
#include <variant>

#include "flutter/generated_plugin_registrant.h"
#include "utils.h"

namespace {

constexpr char kDocumentChannelName[] = "ai.atendai.mamasync/documents";
constexpr ULONG_PTR kDocumentCopyDataId = 0x4D4D5301;

flutter::EncodableValue EncodePaths(const std::vector<std::string>& paths) {
  flutter::EncodableList encoded;
  encoded.reserve(paths.size());
  for (const auto& path : paths) {
    encoded.emplace_back(path);
  }
  return flutter::EncodableValue(encoded);
}

}  // namespace

FlutterWindow::FlutterWindow(
    const flutter::DartProject& project,
    std::vector<std::string> initial_document_paths)
    : project_(project),
      pending_document_paths_(std::move(initial_document_paths)) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());

  document_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), kDocumentChannelName,
          &flutter::StandardMethodCodec::GetInstance());
  document_channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        if (call.method_name() == "initializeDocumentOpening") {
          flutter_is_ready_ = true;
          auto paths = std::move(pending_document_paths_);
          pending_document_paths_.clear();
          result->Success(EncodePaths(paths));
          return;
        }

        if (call.method_name() == "refreshShellItem") {
          const auto* arguments = call.arguments();
          if (arguments == nullptr ||
              !std::holds_alternative<std::string>(*arguments)) {
            result->Error("INVALID_PATH", "A UTF-8 path is required.");
            return;
          }

          const auto path =
              Utf16FromUtf8(std::get<std::string>(*arguments));
          if (path.empty()) {
            result->Error("INVALID_PATH", "The path could not be decoded.");
            return;
          }

          ::SHChangeNotify(SHCNE_UPDATEITEM, SHCNF_PATHW, path.c_str(),
                           nullptr);
          result->Success();
          return;
        }

        result->NotImplemented();
      });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // The window stays hidden until Dart shows it (see MenuBarController). Auto
  // showing here would flash it briefly before Dart's window_manager hides
  // it, since Dart runs after this callback.
  return true;
}

void FlutterWindow::OnDestroy() {
  if (document_channel_) {
    document_channel_->SetMethodCallHandler(nullptr);
  }
  document_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_COPYDATA: {
      const auto* copy_data = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
      if (copy_data == nullptr || copy_data->dwData != kDocumentCopyDataId ||
          copy_data->lpData == nullptr || copy_data->cbData < sizeof(wchar_t) ||
          copy_data->cbData % sizeof(wchar_t) != 0) {
        return FALSE;
      }

      const auto* path = static_cast<const wchar_t*>(copy_data->lpData);
      const size_t character_count = copy_data->cbData / sizeof(wchar_t);
      if (path[character_count - 1] != L'\0') {
        return FALSE;
      }

      ReceiveDocumentPath(Utf8FromUtf16(path));
      return TRUE;
    }

    case WM_FONTCHANGE:
      if (flutter_controller_) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}

void FlutterWindow::ReceiveDocumentPath(std::string path) {
  if (path.empty()) {
    return;
  }

  if (!flutter_is_ready_ || !document_channel_) {
    pending_document_paths_.push_back(std::move(path));
    return;
  }

  document_channel_->InvokeMethod(
      "documentsOpened",
      std::make_unique<flutter::EncodableValue>(
          EncodePaths(std::vector<std::string>{std::move(path)})));
}
