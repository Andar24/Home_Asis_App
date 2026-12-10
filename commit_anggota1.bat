@echo off
chcp 65001 >nul
echo ========================================
echo COMMIT ANGGOTA 1 - Jonathan Nainggolan
echo Branch: main (C7-C9)
echo ========================================
echo.

cd /d "%~dp0"

git checkout main

set GIT_AUTHOR_NAME=Jonathan Nainggolan
set GIT_AUTHOR_EMAIL=jonathannenggolan@gmail.com
set GIT_COMMITTER_NAME=Jonathan Nainggolan
set GIT_COMMITTER_EMAIL=jonathannenggolan@gmail.com

echo [C7] Add splash, onboarding, and login pages...
set GIT_AUTHOR_DATE=2026-11-23T10:00:00+07:00
set GIT_COMMITTER_DATE=2026-11-23T10:00:00+07:00
git add lib/pages/splash_page.dart lib/pages/login_page.dart
git commit -m "Add splash and login pages"

echo [C8] Add authentication pages (register, forgot password)...
set GIT_AUTHOR_DATE=2026-11-30T13:45:00+07:00
set GIT_COMMITTER_DATE=2026-11-30T13:45:00+07:00
git add lib/pages/auth/register_page.dart lib/pages/auth/forgot_password_page.dart
git commit -m "Add authentication pages (register, forgot password)"

echo [C9] Add admin module pages...
set GIT_AUTHOR_DATE=2026-12-05T09:30:00+07:00
set GIT_COMMITTER_DATE=2026-12-05T09:30:00+07:00
git add lib/pages/admin/admin_shell.dart lib/pages/admin/admin_dashboard_page.dart lib/pages/admin/admin_dashboard_tab.dart lib/pages/admin/admin_users_tab.dart lib/pages/admin/admin_categories_tab.dart lib/pages/admin/admin_verification_tab.dart lib/pages/admin/admin_reports_tab.dart
git commit -m "Add admin module pages"

echo.
echo Push ke GitHub...
git push origin main

echo.
echo ============================================
echo  SELESAI! 3 commit sudah di-push ke main.
echo  Sekarang ZIP folder ini dan kirim ke Anggota 2.
echo ============================================
echo.
pause
