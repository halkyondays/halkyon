#include "background.h"

#include <flutter/standard_method_codec.h>

#include <vector>

#include "resource.h"

namespace {

constexpr UINT kIconMessage = WM_APP + 1;
constexpr UINT kIconId = 1;
constexpr UINT_PTR kRetryTimer = 0x484B;
constexpr UINT kRetryMilliseconds = 2000;
constexpr int kAttempts = 30;
constexpr UINT kOpen = 1;
constexpr UINT kQuit = 2;

// Marks the window of an app running in the background, for the next one
// started to find.
constexpr wchar_t kMark[] = L"one.halky.halkyon.background";

// The apps started as the person signs in to Windows, theirs alone.
constexpr wchar_t kRunKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
constexpr wchar_t kRunName[] = L"Halkyon";

std::wstring Utf16(const std::string& text) {
  if (text.empty()) {
    return std::wstring();
  }
  const int size = static_cast<int>(text.size());
  const int length =
      MultiByteToWideChar(CP_UTF8, 0, text.data(), size, nullptr, 0);
  std::wstring wide(length, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, text.data(), size, wide.data(), length);
  return wide;
}

std::wstring ExecutablePath() {
  std::wstring path(MAX_PATH, L'\0');
  while (true) {
    const DWORD length = GetModuleFileNameW(nullptr, path.data(),
                                            static_cast<DWORD>(path.size()));
    if (length < path.size()) {
      path.resize(length);
      return path;
    }
    path.resize(path.size() * 2);
  }
}

// How Windows starts this app at sign-in.
std::wstring SignInCommand() {
  return L"\"" + ExecutablePath() + L"\" " +
         Utf16(Background::kHiddenArgument);
}

// Whether it is this app that starts at sign-in, not another copy of it.
bool StartsAtLogin() {
  DWORD size = 0;
  if (RegGetValueW(HKEY_CURRENT_USER, kRunKey, kRunName, RRF_RT_REG_SZ,
                   nullptr, nullptr, &size) != ERROR_SUCCESS) {
    return false;
  }
  std::wstring command(size / sizeof(wchar_t), L'\0');
  if (RegGetValueW(HKEY_CURRENT_USER, kRunKey, kRunName, RRF_RT_REG_SZ,
                   nullptr, command.data(), &size) != ERROR_SUCCESS) {
    return false;
  }
  command.resize(wcslen(command.c_str()));
  return command == SignInCommand();
}

bool StartAtLogin(bool starts) {
  if (!starts) {
    const LSTATUS status =
        RegDeleteKeyValueW(HKEY_CURRENT_USER, kRunKey, kRunName);
    return status == ERROR_SUCCESS || status == ERROR_FILE_NOT_FOUND;
  }
  const std::wstring command = SignInCommand();
  return RegSetKeyValueW(
             HKEY_CURRENT_USER, kRunKey, kRunName, REG_SZ, command.c_str(),
             static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t))) ==
         ERROR_SUCCESS;
}

BOOL CALLBACK FindMarked(HWND window, LPARAM found) {
  if (GetPropW(window, kMark) == nullptr) {
    return TRUE;
  }
  *reinterpret_cast<HWND*>(found) = window;
  return FALSE;
}

}  // namespace

Background::Background(HWND window, flutter::BinaryMessenger* messenger)
    : window_(window),
      taskbar_created_(RegisterWindowMessageW(L"TaskbarCreated")),
      show_running_(RegisterWindowMessageW(kMark)) {
  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "one.halky.halkyon/background",
      &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        HandleCall(call, std::move(result));
      });
}

Background::~Background() {
  KillTimer(window_, kRetryTimer);
  RemoveIcon();
  RemovePropW(window_, kMark);
}

bool Background::ShowRunning() {
  HWND window = nullptr;
  EnumWindows(FindMarked, reinterpret_cast<LPARAM>(&window));
  if (window == nullptr) {
    return false;
  }
  // Only the app the person just started may bring a window to the front, so
  // it hands that on.
  DWORD process = 0;
  GetWindowThreadProcessId(window, &process);
  AllowSetForegroundWindow(process);
  return PostMessageW(window, RegisterWindowMessageW(kMark), 0, 0) != 0;
}

std::optional<LRESULT> Background::HandleMessage(UINT message, WPARAM wparam,
                                                 LPARAM lparam) {
  if (message == taskbar_created_) {
    if (wanted_) {
      Stay();
    }
    return std::nullopt;
  }
  if (message == show_running_) {
    ShowWindowAgain();
    return 0;
  }
  switch (message) {
    case WM_TIMER:
      if (wparam != kRetryTimer) {
        return std::nullopt;
      }
      if (AddIcon()) {
        KillTimer(window_, kRetryTimer);
        SetStays(true);
      } else if (--attempts_left_ <= 0) {
        KillTimer(window_, kRetryTimer);
        if (!IsWindowVisible(window_)) {
          ShowWindowAgain();
        }
        SetStays(false);
      }
      return 0;
    case WM_CLOSE:
      if (stays_ && !quitting_) {
        ShowWindow(window_, SW_HIDE);
        return 0;
      }
      return std::nullopt;
    case kIconMessage:
      switch (LOWORD(lparam)) {
        case NIN_SELECT:
        case NIN_KEYSELECT:
          ShowWindowAgain();
          break;
        case WM_CONTEXTMENU:
          ShowMenu();
          break;
      }
      return 0;
  }
  return std::nullopt;
}

void Background::HandleCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto* arguments =
      std::get_if<flutter::EncodableMap>(call.arguments());
  const auto text = [arguments](const char* key) {
    if (arguments) {
      const auto found = arguments->find(flutter::EncodableValue(key));
      if (found != arguments->end()) {
        if (const auto* value = std::get_if<std::string>(&found->second)) {
          return Utf16(*value);
        }
      }
    }
    return std::wstring();
  };
  if (call.method_name() == "stay") {
    open_label_ = text("open");
    quit_label_ = text("quit");
    wanted_ = true;
    Stay();
    result->Success(flutter::EncodableValue(stays_));
  } else if (call.method_name() == "leave") {
    wanted_ = false;
    KillTimer(window_, kRetryTimer);
    RemoveIcon();
    SetStays(false);
    result->Success();
  } else if (call.method_name() == "open") {
    ShowWindowAgain();
    result->Success();
  } else if (call.method_name() == "startsAtLogin") {
    result->Success(flutter::EncodableValue(StartsAtLogin()));
  } else if (call.method_name() == "startAtLogin") {
    const auto* starts = std::get_if<bool>(call.arguments());
    result->Success(
        flutter::EncodableValue(StartAtLogin(starts && *starts)));
  } else {
    result->NotImplemented();
  }
}

void Background::Stay() {
  const bool shows = AddIcon();
  if (shows) {
    KillTimer(window_, kRetryTimer);
  } else {
    attempts_left_ = kAttempts;
    SetTimer(window_, kRetryTimer, kRetryMilliseconds, nullptr);
  }
  SetStays(shows);
}

void Background::SetStays(bool stays) {
  // A hidden one is found by the next one started also without its icon.
  if (stays || !IsWindowVisible(window_)) {
    SetPropW(window_, kMark, reinterpret_cast<HANDLE>(1));
  } else {
    RemovePropW(window_, kMark);
  }
  if (stays_ != stays) {
    stays_ = stays;
    channel_->InvokeMethod(
        "icon", std::make_unique<flutter::EncodableValue>(stays));
  }
}

bool Background::AddIcon() {
  RemoveIcon();
  icon_ = {};
  icon_.cbSize = sizeof(icon_);
  icon_.hWnd = window_;
  icon_.uID = kIconId;
  icon_.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP | NIF_SHOWTIP;
  icon_.uCallbackMessage = kIconMessage;
  icon_.uVersion = NOTIFYICON_VERSION_4;
  icon_.hIcon = static_cast<HICON>(LoadImageW(
      GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON),
      LR_SHARED));
  wcscpy_s(icon_.szTip, L"Halkyon");
  if (!Shell_NotifyIconW(NIM_ADD, &icon_)) {
    icon_ = {};
    return false;
  }
  Shell_NotifyIconW(NIM_SETVERSION, &icon_);
  return true;
}

void Background::RemoveIcon() {
  if (icon_.cbSize != 0) {
    Shell_NotifyIconW(NIM_DELETE, &icon_);
    icon_ = {};
  }
}

void Background::ShowMenu() {
  const HMENU menu = CreatePopupMenu();
  if (menu == nullptr) {
    return;
  }
  AppendMenuW(menu, MF_STRING, kOpen, open_label_.c_str());
  AppendMenuW(menu, MF_STRING, kQuit, quit_label_.c_str());
  SetMenuDefaultItem(menu, kOpen, FALSE);
  POINT cursor;
  GetCursorPos(&cursor);
  // Without the foreground the menu would stay as the person clicks
  // elsewhere, and without a message after it the next one would close at
  // once (TrackPopupMenu's remarks).
  SetForegroundWindow(window_);
  const UINT chosen = TrackPopupMenu(
      menu, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON, cursor.x, cursor.y,
      0, window_, nullptr);
  PostMessageW(window_, WM_NULL, 0, 0);
  DestroyMenu(menu);
  if (chosen == kOpen) {
    ShowWindowAgain();
  } else if (chosen == kQuit) {
    Quit();
  }
}

void Background::ShowWindowAgain() {
  ShowWindow(window_, IsIconic(window_) ? SW_RESTORE : SW_SHOW);
  SetForegroundWindow(window_);
}

void Background::Quit() {
  // As closing does without this, so that the app hears of it.
  quitting_ = true;
  PostMessageW(window_, WM_CLOSE, 0, 0);
}
