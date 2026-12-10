@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo =====================================================
echo  RESET REPO - Jalankan ini SEKALI sebelum
echo  commit_anggota1.bat
echo =====================================================
echo.

echo [1/5] Pindah ke main...
git checkout main 2>nul || git checkout -b main 2>nul

echo [2/5] Hapus branch lokal lama...
git branch -D anggota-2 2>nul
git branch -D 2 2>nul

echo [3/5] Buat branch orphan bersih...
git checkout --orphan temp_clean
git rm -rf --cached . >nul 2>&1

echo [4/5] Empty commit sebagai base...
set "GIT_AUTHOR_NAME=Jonathan Nainggolan"
set "GIT_AUTHOR_EMAIL=jonathannenggolan@gmail.com"
set "GIT_COMMITTER_NAME=Jonathan Nainggolan"
set "GIT_COMMITTER_EMAIL=jonathannenggolan@gmail.com"
set "GIT_AUTHOR_DATE=2026-10-11T08:00:00+07:00"
set "GIT_COMMITTER_DATE=2026-10-11T08:00:00+07:00"
git commit --allow-empty -m "chore: init"

echo [5/5] Rename ke main dan force push...
git branch -M main
git push origin main --force
git push origin --delete anggota-2 2>nul

echo.
echo =====================================================
echo  Selesai! Sekarang jalankan commit_anggota1.bat
echo =====================================================
pause
