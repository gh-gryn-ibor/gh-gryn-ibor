@echo off
setlocal
set "SSH_ASKPASS=%~dp0ssh-askpass-organization-01.cmd"
set "SSH_ASKPASS_REQUIRE=force"
set "DISPLAY=gh-gryn-ibor-local"
ssh-keygen.exe %*
exit /b %ERRORLEVEL%
