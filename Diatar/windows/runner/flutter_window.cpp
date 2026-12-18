#include "flutter_window.h"

#include <algorithm>
#include <optional>
#include <vector>

#include <flutter/standard_method_codec.h>

#include "desktop_multi_window/desktop_multi_window_plugin.h"
#include "file_selector_windows/file_selector_windows.h"
#include "flutter/generated_plugin_registrant.h"
#include "screen_retriever_windows/screen_retriever_windows_plugin_c_api.h"
#include "url_launcher_windows/url_launcher_windows.h"
#include "window_manager/window_manager_plugin.h"
#include "pic_plc_worker.h"
#include "utils.h"

namespace {

std::wstring Utf16FromUtf8(const std::string& utf8) {
  if (utf8.empty()) {
    return L"";
  }
  const int length = MultiByteToWideChar(
      CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(),
      static_cast<int>(utf8.size()), nullptr, 0);
  if (length == 0) {
    return L"";
  }
  std::wstring utf16(length, L'\0');
  MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, utf8.data(),
                      static_cast<int>(utf8.size()), utf16.data(), length);
  return utf16;
}

bool SameDisplaySource(const DISPLAYCONFIG_PATH_INFO& first,
                       const DISPLAYCONFIG_PATH_INFO& second) {
  const auto& a = first.sourceInfo;
  const auto& b = second.sourceInfo;
  return a.id == b.id && a.adapterId.HighPart == b.adapterId.HighPart &&
         a.adapterId.LowPart == b.adapterId.LowPart;
}

struct MonitorSearch {
  const wchar_t* device_name;
  std::optional<RECT> bounds;
};

BOOL CALLBACK FindMonitor(HMONITOR monitor, HDC, LPRECT, LPARAM data) {
  auto& search = *reinterpret_cast<MonitorSearch*>(data);
  MONITORINFOEXW info{};
  info.cbSize = sizeof(info);
  if (!GetMonitorInfoW(monitor, &info) ||
      CompareStringOrdinal(info.szDevice, -1, search.device_name, -1, TRUE) !=
          CSTR_EQUAL) {
    return TRUE;
  }
  if (info.rcMonitor.right > info.rcMonitor.left &&
      info.rcMonitor.bottom > info.rcMonitor.top) {
    search.bounds = info.rcMonitor;
  }
  return FALSE;
}

std::optional<RECT> GetMonitorBounds(const wchar_t* device_name) {
  MonitorSearch search{device_name, std::nullopt};
  EnumDisplayMonitors(nullptr, nullptr, FindMonitor,
                      reinterpret_cast<LPARAM>(&search));
  return search.bounds;
}

std::optional<flutter::EncodableList> GetMiracastDisplays() {
  for (int attempt = 0; attempt < 3; ++attempt) {
    UINT32 path_count = 0;
    UINT32 mode_count = 0;
    if (GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS, &path_count,
                                    &mode_count) != ERROR_SUCCESS) {
      return std::nullopt;
    }
    if (path_count == 0 || mode_count == 0) {
      return flutter::EncodableList{};
    }

    std::vector<DISPLAYCONFIG_PATH_INFO> paths(path_count);
    std::vector<DISPLAYCONFIG_MODE_INFO> modes(mode_count);
    const LONG status = QueryDisplayConfig(
        QDC_ONLY_ACTIVE_PATHS, &path_count, paths.data(), &mode_count,
        modes.data(), nullptr);
    if (status == ERROR_INSUFFICIENT_BUFFER) {
      continue;
    }
    if (status != ERROR_SUCCESS) {
      return std::nullopt;
    }
    paths.resize(path_count);

    flutter::EncodableList displays;
    for (const auto& path : paths) {
      if (!path.targetInfo.targetAvailable) {
        continue;
      }

      // A receiver can report its downstream plug as HDMI. The base
      // technology still identifies the wireless hop as Miracast.
      DISPLAYCONFIG_TARGET_BASE_TYPE base_type{};
      base_type.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_BASE_TYPE;
      base_type.header.size = sizeof(base_type);
      base_type.header.adapterId = path.targetInfo.adapterId;
      base_type.header.id = path.targetInfo.id;
      const LONG base_status = DisplayConfigGetDeviceInfo(&base_type.header);
      const auto technology = base_status == ERROR_SUCCESS
                                  ? base_type.baseOutputTechnology
                                  : path.targetInfo.outputTechnology;
      if (technology != DISPLAYCONFIG_OUTPUT_TECHNOLOGY_MIRACAST) {
        continue;
      }

      DISPLAYCONFIG_SOURCE_DEVICE_NAME source{};
      source.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_SOURCE_NAME;
      source.header.size = sizeof(source);
      source.header.adapterId = path.sourceInfo.adapterId;
      source.header.id = path.sourceInfo.id;
      if (DisplayConfigGetDeviceInfo(&source.header) != ERROR_SUCCESS) {
        return std::nullopt;
      }

      DISPLAYCONFIG_TARGET_DEVICE_NAME target{};
      target.header.type = DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_NAME;
      target.header.size = sizeof(target);
      target.header.adapterId = path.targetInfo.adapterId;
      target.header.id = path.targetInfo.id;
      if (DisplayConfigGetDeviceInfo(&target.header) != ERROR_SUCCESS) {
        return std::nullopt;
      }
      std::string target_id = Utf8FromUtf16(target.monitorDevicePath);
      if (target_id.empty()) {
        target_id = std::to_string(path.targetInfo.adapterId.HighPart) + ":" +
                    std::to_string(path.targetInfo.adapterId.LowPart) + ":" +
                    std::to_string(path.targetInfo.id);
      }

      const auto same_source_count = std::count_if(
          paths.begin(), paths.end(), [&](const auto& other) {
            return SameDisplaySource(path, other);
          });
      const bool extended = paths.size() > 1 && same_source_count == 1;
      // The display path can appear before its desktop monitor is ready.
      const bool ready = extended && GetMonitorBounds(source.viewGdiDeviceName);
      displays.emplace_back(flutter::EncodableMap{
          {flutter::EncodableValue("id"), flutter::EncodableValue(target_id)},
          {flutter::EncodableValue("name"),
           ready ? flutter::EncodableValue(
                       Utf8FromUtf16(source.viewGdiDeviceName))
                 : flutter::EncodableValue()},
          {flutter::EncodableValue("extended"),
           flutter::EncodableValue(extended)},
      });
    }
    return displays;
  }
  return std::nullopt;
}

bool PlaceMiracastProjector(HWND flutter_view, const std::string& display_name) {
  const HWND window = GetAncestor(flutter_view, GA_ROOT);
  if (!window) {
    return false;
  }
  const auto display = Utf16FromUtf8(display_name);
  const auto bounds = GetMonitorBounds(display.c_str());
  if (!bounds) {
    ShowWindow(window, SW_HIDE);
    return false;
  }

  RECT current{};
  if (GetWindowRect(window, &current) && EqualRect(&current, &*bounds) &&
      IsWindowVisible(window) &&
      (GetWindowLongPtrW(window, GWL_EXSTYLE) & WS_EX_TOPMOST)) {
    return true;
  }
  // The already-frameless window covers the monitor in physical pixels.
  // Leave native fullscreen and focus unchanged during settings updates.
  return SetWindowPos(window, HWND_TOPMOST, bounds->left, bounds->top,
                      bounds->right - bounds->left,
                      bounds->bottom - bounds->top,
                      SWP_NOACTIVATE | SWP_NOOWNERZORDER | SWP_SHOWWINDOW) != 0;
}

void RegisterWirelessProjectorChannel(
    flutter::FlutterViewController* controller) {
  const HWND flutter_view = controller->view()->GetNativeWindow();
  flutter::MethodChannel<flutter::EncodableValue> channel(
      controller->engine()->messenger(), "diatar/windows_wireless_projector",
      &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler(
      [controller, flutter_view](const flutter::MethodCall<flutter::EncodableValue>& call,
                     std::unique_ptr<
                         flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() != "place") {
          result->NotImplemented();
          return;
        }
        const auto* name = call.arguments()
                               ? std::get_if<std::string>(call.arguments())
                               : nullptr;
        if (!name || name->empty()) {
          result->Error("invalid-argument", "A display name is required.");
          return;
        }
        const bool placed = PlaceMiracastProjector(flutter_view, *name);
        if (placed) {
          // A newly visible secondary surface may need an explicit frame.
          controller->ForceRedraw();
        }
        result->Success(flutter::EncodableValue(placed));
      });
}

// Secondary window engines are short-lived during projector toggle/restart.
// Excluding audioplayers there avoids native teardown crashes.
void RegisterSecondaryWindowPlugins(flutter::PluginRegistry* registry) {
  DesktopMultiWindowPluginRegisterWithRegistrar(
    registry->GetRegistrarForPlugin("DesktopMultiWindowPlugin"));
  FileSelectorWindowsRegisterWithRegistrar(
    registry->GetRegistrarForPlugin("FileSelectorWindows"));
  ScreenRetrieverWindowsPluginCApiRegisterWithRegistrar(
    registry->GetRegistrarForPlugin("ScreenRetrieverWindowsPluginCApi"));
  UrlLauncherWindowsRegisterWithRegistrar(
    registry->GetRegistrarForPlugin("UrlLauncherWindows"));
  WindowManagerPluginRegisterWithRegistrar(
    registry->GetRegistrarForPlugin("WindowManagerPlugin"));
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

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
  RegisterSystemShutdownChannel();
  RegisterPicPlcChannel();
  RegisterWirelessDisplayChannel();
  DesktopMultiWindowSetWindowCreatedCallback([](void *controller) {
    auto *flutter_view_controller =
        reinterpret_cast<flutter::FlutterViewController *>(controller);
    auto *registry = flutter_view_controller->engine();
    RegisterSecondaryWindowPlugins(registry);
    RegisterWirelessProjectorChannel(flutter_view_controller);
  });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::RegisterSystemShutdownChannel() {
  system_shutdown_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "diatar/system_shutdown",
          &flutter::StandardMethodCodec::GetInstance());
  system_shutdown_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<
                 flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() != "setExitCommand") {
          result->NotImplemented();
          return;
        }
        if (call.arguments() == nullptr) {
          result->Error("invalid-argument",
                        "The exit command must be a string.");
          return;
        }
        const auto* command = std::get_if<std::string>(&*call.arguments());
        if (command == nullptr) {
          result->Error("invalid-argument",
                        "The exit command must be a string.");
          return;
        }
        system_shutdown_command_ = Utf16FromUtf8(*command);
        result->Success();
      });
}

void FlutterWindow::RegisterPicPlcChannel() {
  pic_plc_worker_ = std::make_unique<PicPlcWorker>();
  pic_plc_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "diatar/pic_plc",
          &flutter::StandardMethodCodec::GetInstance());
  pic_plc_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<
                 flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "close") {
          pic_plc_worker_->Close();
          result->Success();
          return;
        }
        if (call.method_name() == "buttonMask") {
          result->Success(flutter::EncodableValue(
              pic_plc_worker_->button_mask()));
          return;
        }
        if (call.arguments() == nullptr) {
          result->Error("invalid-argument", "Arguments are required.");
          return;
        }
        const auto* arguments =
            std::get_if<flutter::EncodableMap>(&*call.arguments());
        if (arguments == nullptr) {
          result->Error("invalid-argument", "Arguments must be a map.");
          return;
        }
        if (call.method_name() == "open") {
          const auto iterator =
              arguments->find(flutter::EncodableValue("port"));
          if (iterator == arguments->end()) {
            result->Error("invalid-argument", "A serial port is required.");
            return;
          }
          const auto* port = std::get_if<std::string>(&iterator->second);
          if (port == nullptr || port->empty()) {
            result->Error("invalid-argument", "A serial port is required.");
            return;
          }
          std::string error;
          if (!pic_plc_worker_->Open(*port, &error)) {
            result->Error("serial-open-failed", error);
            return;
          }
          result->Success();
          return;
        }
        if (call.method_name() == "setLeds") {
          const auto led1 = arguments->find(flutter::EncodableValue("led1"));
          const auto led2 = arguments->find(flutter::EncodableValue("led2"));
          if (led1 == arguments->end() || led2 == arguments->end()) {
            result->Error("invalid-argument", "Both LED states are required.");
            return;
          }
          const auto* led1_value = std::get_if<bool>(&led1->second);
          const auto* led2_value = std::get_if<bool>(&led2->second);
          if (led1_value == nullptr || led2_value == nullptr) {
            result->Error("invalid-argument", "LED states must be booleans.");
            return;
          }
          pic_plc_worker_->SetLeds(*led1_value, *led2_value);
          result->Success();
          return;
        }
        result->NotImplemented();
      });
}

void FlutterWindow::RegisterWirelessDisplayChannel() {
  wireless_display_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "diatar/windows_wireless_display",
          &flutter::StandardMethodCodec::GetInstance());
  wireless_display_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "getMiracastDisplays") {
          const auto displays = GetMiracastDisplays();
          if (displays) {
            result->Success(flutter::EncodableValue(*displays));
          } else {
            result->Error("display-config-unavailable");
          }
        } else if (call.method_name() == "extendDesktop") {
          const LONG status = SetDisplayConfig(
              0, nullptr, 0, nullptr, SDC_APPLY | SDC_TOPOLOGY_EXTEND);
          result->Success(flutter::EncodableValue(status == ERROR_SUCCESS));
        } else {
          result->NotImplemented();
        }
      });
}

void FlutterWindow::RunSystemShutdownCommand() {
  if (system_shutdown_command_.empty()) {
    return;
  }

  std::wstring command_line = L"cmd.exe /d /s /c ";
  command_line += system_shutdown_command_;
  std::vector<wchar_t> mutable_command_line(command_line.begin(),
                                             command_line.end());
  mutable_command_line.push_back(L'\0');

  STARTUPINFOW startup_info{};
  startup_info.cb = sizeof(startup_info);
  PROCESS_INFORMATION process_info{};
  if (CreateProcessW(nullptr, mutable_command_line.data(), nullptr, nullptr,
                     FALSE, DETACHED_PROCESS | CREATE_NO_WINDOW, nullptr,
                     nullptr, &startup_info, &process_info)) {
    CloseHandle(process_info.hThread);
    CloseHandle(process_info.hProcess);
  }
}

void FlutterWindow::OnDestroy() {
  wireless_display_channel_.reset();
  pic_plc_channel_.reset();
  pic_plc_worker_.reset();
  system_shutdown_channel_.reset();
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_QUERYENDSESSION) {
    if (!session_ending_) {
      session_ending_ = true;
      RunSystemShutdownCommand();
    }
    return TRUE;
  }

  auto force_redraw = [&]() {
    if (flutter_controller_) {
      flutter_controller_->ForceRedraw();
    }
  };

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
    case WM_FONTCHANGE:
      if (flutter_controller_ && flutter_controller_->engine()) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
    case WM_WINDOWPOSCHANGED:
      // Win10 alatt az átlátszóság/fókusz váltás után előfordulhat, hogy
      // a surface képe nem frissül azonnal. Kényszerített redraw stabilizálja.
      force_redraw();
      break;
    case WM_SIZE:
    case WM_SHOWWINDOW:
    case WM_EXITSIZEMOVE:
      force_redraw();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
