#ifndef RUNNER_BACKGROUND_H_
#define RUNNER_BACKGROUND_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <shellapi.h>

#include <memory>
#include <optional>
#include <string>

// Keeps the app running without its window (ADR 0054, D13): closing the
// window hides it, and an icon beside the clock opens it again or quits.
//
// The app asks for it over the channel one.halky.halkyon/background, off
// until then, so that a window whose app never came up closes as any.
class Background {
 public:
  // The argument the app is started with at sign-in: without its window.
  static constexpr char kHiddenArgument[] = "--hidden";

  Background(HWND window, flutter::BinaryMessenger* messenger);
  ~Background();

  // Shows the window of an app already running in the background; whether
  // there was one. For the second one started, before it does anything else.
  static bool ShowRunning();

  // Takes the window's |message| where it is about this; to be asked before
  // Flutter, which quits on WM_CLOSE by itself.
  std::optional<LRESULT> HandleMessage(UINT message, WPARAM wparam,
                                       LPARAM lparam);

 private:
  void HandleCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  // Stays from now on, if the icon shows; otherwise tries again for a
  // minute, as Explorer may be starting, and then shows the window rather than
  // leave it out of reach.
  void Stay();
  // Takes the icon being shown, or not, over, and tells the app of it.
  void SetStays(bool stays);

  // Shows the icon; whether the taskbar took it.
  bool AddIcon();
  void RemoveIcon();
  void ShowMenu();
  void ShowWindowAgain();
  void Quit();

  HWND window_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  NOTIFYICONDATAW icon_ = {};
  // What Explorer sends every window once its taskbar is there anew.
  UINT taskbar_created_;
  // What a second one started sends this one.
  UINT show_running_;
  std::wstring open_label_;
  std::wstring quit_label_;
  // Whether the app asked for it, and whether it is so, with an icon shown:
  // then closing hides.
  bool wanted_ = false;
  bool stays_ = false;
  int attempts_left_ = 0;
  bool quitting_ = false;
};

#endif  // RUNNER_BACKGROUND_H_
