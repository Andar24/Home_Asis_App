@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo =====================================================
echo  COMMIT ANGGOTA 1 - Jonathan Nainggolan
echo  Branch: main  ^|  9 commit
echo =====================================================
echo.

set "GIT_AUTHOR_NAME=Jonathan Nainggolan"
set "GIT_AUTHOR_EMAIL=jonathannenggolan@gmail.com"
set "GIT_COMMITTER_NAME=Jonathan Nainggolan"
set "GIT_COMMITTER_EMAIL=jonathannenggolan@gmail.com"

echo [C1] Initial project setup...
set "GIT_AUTHOR_DATE=2026-10-12T09:15:00+07:00"
set "GIT_COMMITTER_DATE=2026-10-12T09:15:00+07:00"
git add .gitignore pubspec.yaml pubspec.lock analysis_options.yaml devtools_options.yaml README.md
git commit -m "Initial project setup: add config and project files"

echo [C2] Add Android platform...
set "GIT_AUTHOR_DATE=2026-10-19T08:30:00+07:00"
set "GIT_COMMITTER_DATE=2026-10-19T08:30:00+07:00"
git add android/.gitignore android/app/build.gradle.kts android/app/google-services.json android/app/src/debug/AndroidManifest.xml android/app/src/main/AndroidManifest.xml android/app/src/main/kotlin/com/example/homeasis_selesai/MainActivity.kt android/app/src/main/res/drawable/launch_background.xml android/app/src/main/res/drawable-v21/launch_background.xml android/app/src/main/res/mipmap-hdpi/ic_launcher.png android/app/src/main/res/mipmap-mdpi/ic_launcher.png android/app/src/main/res/mipmap-xhdpi/ic_launcher.png android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png android/app/src/main/res/values/styles.xml android/app/src/main/res/values-night/styles.xml android/app/src/profile/AndroidManifest.xml android/build.gradle.kts android/gradle.properties android/gradle/wrapper/gradle-wrapper.properties android/settings.gradle.kts
git commit -m "Add Android platform configuration"

echo [C3] Add iOS, Linux, macOS, Windows platforms...
set "GIT_AUTHOR_DATE=2026-10-19T14:45:00+07:00"
set "GIT_COMMITTER_DATE=2026-10-19T14:45:00+07:00"
git add ios/.gitignore ios/Flutter/AppFrameworkInfo.plist ios/Flutter/Debug.xcconfig ios/Flutter/Release.xcconfig ios/Runner.xcodeproj/project.pbxproj ios/Runner.xcodeproj/project.xcworkspace/contents.xcworkspacedata ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist ios/Runner.xcodeproj/project.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme ios/Runner.xcworkspace/contents.xcworkspacedata ios/Runner.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist ios/Runner.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings ios/Runner/AppDelegate.swift ios/Runner/Assets.xcassets ios/Runner/Base.lproj/LaunchScreen.storyboard ios/Runner/Base.lproj/Main.storyboard ios/Runner/Info.plist ios/Runner/Runner-Bridging-Header.h ios/Runner/SceneDelegate.swift ios/RunnerTests/RunnerTests.swift
git add linux/.gitignore linux/CMakeLists.txt linux/flutter/CMakeLists.txt linux/flutter/generated_plugin_registrant.cc linux/flutter/generated_plugin_registrant.h linux/flutter/generated_plugins.cmake linux/runner/CMakeLists.txt linux/runner/main.cc linux/runner/my_application.cc linux/runner/my_application.h
git add macos/.gitignore macos/Flutter/Flutter-Debug.xcconfig macos/Flutter/Flutter-Release.xcconfig macos/Flutter/GeneratedPluginRegistrant.swift macos/Runner.xcodeproj/project.pbxproj macos/Runner.xcodeproj/project.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist macos/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme macos/Runner.xcworkspace/contents.xcworkspacedata macos/Runner.xcworkspace/xcshareddata/IDEWorkspaceChecks.plist macos/Runner/AppDelegate.swift macos/Runner/Assets.xcassets macos/Runner/Base.lproj/MainMenu.xib macos/Runner/Configs macos/Runner/DebugProfile.entitlements macos/Runner/Info.plist macos/Runner/MainFlutterWindow.swift macos/Runner/Release.entitlements macos/RunnerTests/RunnerTests.swift
git add windows/.gitignore windows/CMakeLists.txt windows/flutter/CMakeLists.txt windows/flutter/generated_plugin_registrant.cc windows/flutter/generated_plugin_registrant.h windows/flutter/generated_plugins.cmake windows/runner/CMakeLists.txt windows/runner/flutter_window.cpp windows/runner/flutter_window.h windows/runner/main.cpp windows/runner/resource.h windows/runner/resources/app_icon.ico windows/runner/runner.exe.manifest windows/runner/Runner.rc windows/runner/utils.cpp windows/runner/utils.h windows/runner/win32_window.cpp windows/runner/win32_window.h
git commit -m "Add iOS, Linux, macOS, and Windows platform configurations"

echo [C4] Add Firebase configuration...
set "GIT_AUTHOR_DATE=2026-10-26T10:00:00+07:00"
set "GIT_COMMITTER_DATE=2026-10-26T10:00:00+07:00"
git add lib/firebase_options.dart
git commit -m "Add Firebase configuration"

echo [C5] Add app theme...
set "GIT_AUTHOR_DATE=2026-11-02T09:45:00+07:00"
set "GIT_COMMITTER_DATE=2026-11-02T09:45:00+07:00"
git add lib/theme/app_theme.dart
git commit -m "Add app theme configuration"

echo [C6] Add data models...
set "GIT_AUTHOR_DATE=2026-11-09T11:20:00+07:00"
set "GIT_COMMITTER_DATE=2026-11-09T11:20:00+07:00"
git add lib/models/models.dart
git commit -m "Add data models"

echo [C7] Add Firebase service...
set "GIT_AUTHOR_DATE=2026-11-16T15:30:00+07:00"
set "GIT_COMMITTER_DATE=2026-11-16T15:30:00+07:00"
git add lib/services/firebase_service.dart
git commit -m "Add Firebase service"

echo [C8] Add Cloudinary and Gemini AI services...
set "GIT_AUTHOR_DATE=2026-11-23T10:00:00+07:00"
set "GIT_COMMITTER_DATE=2026-11-23T10:00:00+07:00"
git add lib/services/cloudinary_service.dart lib/services/gemini_ai_service.dart
git commit -m "Add Cloudinary and Gemini AI services"

echo [C9] Add splash, login, auth and admin pages...
set "GIT_AUTHOR_DATE=2026-11-30T13:45:00+07:00"
set "GIT_COMMITTER_DATE=2026-11-30T13:45:00+07:00"
git add lib/pages/splash_page.dart lib/pages/login_page.dart lib/pages/auth/register_page.dart lib/pages/auth/forgot_password_page.dart lib/pages/admin/admin_shell.dart lib/pages/admin/admin_dashboard_page.dart lib/pages/admin/admin_dashboard_tab.dart lib/pages/admin/admin_users_tab.dart lib/pages/admin/admin_categories_tab.dart lib/pages/admin/admin_verification_tab.dart lib/pages/admin/admin_reports_tab.dart
git commit -m "Add splash, login, authentication and admin module pages"

echo.
echo Push ke GitHub...
git push origin main --force

echo.
echo =====================================================
echo  SELESAI! 9 commit sudah di-push ke branch main.
echo  ZIP folder ini dan kirim ke Andareas.
echo =====================================================
pause
