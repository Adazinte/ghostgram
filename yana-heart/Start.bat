@echo off
chcp 65001 >nul
title Yana
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Yana.ps1"
