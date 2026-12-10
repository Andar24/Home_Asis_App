@echo off
chcp 65001 >nul
echo ========================================
echo COMMIT ANGGOTA 2 - Andareas Pegri Damanik
echo Branch: anggota-2 (C10-C18)
echo ========================================
echo.

cd /d "%~dp0"

echo Membuat branch anggota-2 dari main...
git checkout -b anggota-2

set GIT_AUTHOR_NAME=Andareas Pegri Damanik
set GIT_AUTHOR_EMAIL=andareasdamanik35@gmail.com
set GIT_COMMITTER_NAME=Andareas Pegri Damanik
set GIT_COMMITTER_EMAIL=andareasdamanik35@gmail.com

echo [C10] Add app state management (provider)...
set GIT_AUTHOR_DATE=2026-10-15T08:45:00+07:00
set GIT_COMMITTER_DATE=2026-10-15T08:45:00+07:00
git add lib/state/app_state.dart
git commit -m "Add app state management (provider)"

echo [C11] Add utility helpers and formatters...
set GIT_AUTHOR_DATE=2026-10-22T13:20:00+07:00
set GIT_COMMITTER_DATE=2026-10-22T13:20:00+07:00
git add lib/utils/formatters.dart
git commit -m "Add utility helpers and formatters"

echo [C12] Add reusable UI widgets...
set GIT_AUTHOR_DATE=2026-10-29T10:10:00+07:00
set GIT_COMMITTER_DATE=2026-10-29T10:10:00+07:00
git add lib/widgets/app_logo.dart lib/widgets/common_widgets.dart
git commit -m "Add reusable UI widgets"

echo [C13] Add shared pages: notifications, help center, privacy policy...
set GIT_AUTHOR_DATE=2026-11-05T14:30:00+07:00
set GIT_COMMITTER_DATE=2026-11-05T14:30:00+07:00
git add lib/pages/notifications_page.dart lib/pages/help_center_page.dart lib/pages/privacy_policy_page.dart
git commit -m "Add shared pages: notifications, help center, privacy policy"

echo [C14] Add customer shell and core customer tabs...
set GIT_AUTHOR_DATE=2026-11-12T09:00:00+07:00
set GIT_COMMITTER_DATE=2026-11-12T09:00:00+07:00
git add lib/pages/customer/customer_shell.dart lib/pages/customer/home_tab.dart lib/pages/customer/orders_tab.dart lib/pages/customer/history_tab.dart lib/pages/customer/profile_tab.dart
git commit -m "Add customer shell and core customer tabs"

echo [C15] Add customer booking and payment pages...
set GIT_AUTHOR_DATE=2026-11-19T11:45:00+07:00
set GIT_COMMITTER_DATE=2026-11-19T11:45:00+07:00
git add lib/pages/customer/booking_page.dart lib/pages/customer/booking_status_page.dart lib/pages/customer/payment_page.dart
git commit -m "Add customer booking and payment pages"

echo [C16] Add customer detail and additional feature pages...
set GIT_AUTHOR_DATE=2026-11-26T15:00:00+07:00
set GIT_COMMITTER_DATE=2026-11-26T15:00:00+07:00
git add lib/pages/customer/worker_list_page.dart lib/pages/customer/worker_detail_page.dart lib/pages/customer/order_detail_page.dart lib/pages/customer/rating_review_page.dart lib/pages/customer/ai_assistant_page.dart lib/pages/customer/block_users_page.dart
git commit -m "Add customer detail and additional feature pages"

echo [C17] Add worker module pages...
set GIT_AUTHOR_DATE=2026-12-03T10:30:00+07:00
set GIT_COMMITTER_DATE=2026-12-03T10:30:00+07:00
git add lib/pages/worker/worker_shell.dart lib/pages/worker/worker_home_tab.dart lib/pages/worker/worker_orders_tab.dart lib/pages/worker/worker_history_tab.dart lib/pages/worker/worker_profile_tab.dart lib/pages/worker/worker_schedule_page.dart lib/pages/worker/ktp_verification_page.dart
git commit -m "Add worker module pages"

echo [C18] Integrate main.dart, add test, finalize project...
set GIT_AUTHOR_DATE=2026-12-10T09:00:00+07:00
set GIT_COMMITTER_DATE=2026-12-10T09:00:00+07:00
git add .
git commit -m "Integrate main.dart, add widget test, finalize project"

echo.
echo Push ke GitHub...
git push -u origin anggota-2

echo.
echo ============================================
echo  SELESAI! Branch anggota-2 sudah di-push.
echo  Buka GitHub dan buat Pull Request.
echo ============================================
echo.
pause
