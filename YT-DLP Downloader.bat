@echo off
setlocal

REM --- Script folder ---
set "basefolder=%~dp0"
if "%basefolder:~-1%"=="\" set "basefolder=%basefolder:~0,-1%"

REM --- Startup: Check yt-dlp, FFmpeg, Python, Node ---
call :check_yt_dlp_startup
call :check_ffmpeg
call :check_python_and_script
call :check_node

REM Initialize session variables
set "cookies_prompted="
set "use_cookies="
set "browser_name="

:mainmenu
cls
echo Select an option:
echo 1. Download Audio/Video
echo 2. Update yt-dlp.exe
echo 3. Update FFmpeg tools
echo 4. Python / Node Setup
echo 5. Update this script from GitHub
echo 6. Exit
set /p choice="> "

if "%choice%"=="1" goto download
if "%choice%"=="2" call :update_yt_dlp & goto mainmenu
if "%choice%"=="3" call :check_ffmpeg & goto mainmenu
if "%choice%"=="4" call :python_node_menu & goto mainmenu
if "%choice%"=="5" call :update_script & goto mainmenu
if "%choice%"=="6" goto end
echo Invalid choice.
pause
goto mainmenu

:download
REM --- Download folder setup ---
cls
echo Enter name of subfolder to download into (leave blank for current folder):
set /p folder="> "

if "%folder%"=="" (
    set "targetfolder=%basefolder%"
) else (
    set "targetfolder=%basefolder%\%folder%"
)

if not exist "%targetfolder%" (
    echo Creating folder: "%targetfolder%"
    mkdir "%targetfolder%"
)

REM --- Archive file setup ---
set "archive_file=%targetfolder%\downloaded.txt"
if not exist "%archive_file%" (
    echo Creating archive file: %archive_file%
    type nul > "%archive_file%"
)

REM --- Download type selection ---
:menu
cls
echo Select download type:
echo 1. Audio-only (mp3)
echo 2. Video + Audio (mp4)
set /p choice="> "

if "%choice%"=="1" (
    set "mode=audio"
) else if "%choice%"=="2" (
    set "mode=video"
) else (
    echo Invalid choice, try again.
    pause
    goto menu
)

REM --- Browser cookies option (only prompt once per session) ---
if not defined cookies_prompted (
    set "cookies_prompted=1"

    :cookie_prompt
    cls
    echo Include browser cookies?
    echo 1. Yes
    echo 2. No
    set /p choice="> "

    if "%choice%"=="1" (
        set "use_cookies=1"
        goto browser_select
    ) else if "%choice%"=="2" (
        set "use_cookies=0"
        goto inputloop
    ) else (
        echo Invalid choice, try again.
        pause
        goto cookie_prompt
    )

    :browser_select
    cls

    REM --- Check for saved browser ---
    set "browser_file=%basefolder%\last_browser.txt"
    set "saved_browser="
    if exist "%browser_file%" set /p saved_browser=<"%browser_file%"

    if defined saved_browser (
        echo Last used browser: %saved_browser%
        echo Press Enter to use it or type 0 to choose another.
        set /p bchoice="> "
        if "%bchoice%"=="" set "browser_name=%saved_browser%" & goto inputloop
        if "%bchoice%"=="0" goto choose_browser
        echo Invalid choice. Using saved browser: %saved_browser%
        set "browser_name=%saved_browser%"
        goto inputloop
    ) else (
        goto choose_browser
    )

    :choose_browser
    cls
    echo Select your browser:
    echo 1. Chrome
    echo 2. Firefox
    echo 3. Opera
    echo 4. Other
    set /p bchoice="> "

    if "%bchoice%"=="1" set "browser_name=chrome" 
    if "%bchoice%"=="2" set "browser_name=firefox" 
    if "%bchoice%"=="3" set "browser_name=opera" 
    if "%bchoice%"=="4" (
        set /p browser_name="Type your browser name: "
    )
    REM Save choice
    echo %browser_name% > "%browser_file%"
) else (
    REM Already prompted, just use last saved browser if cookies are enabled
    if "%use_cookies%"=="1" (
        if exist "%basefolder%\last_browser.txt" set /p browser_name=<"%basefolder%\last_browser.txt"
    )
)

REM --- Input loop ---
:inputloop
cls
echo Download folder: %targetfolder%
echo.
echo Enter YT URL (playlist or single video), or type 'exit' to quit:
set /p input="> "

if /i "%input%"=="exit" goto mainmenu

REM --- Build cookie argument ---
set "cookie_arg="
if "%use_cookies%"=="1" set "cookie_arg=--cookies-from-browser %browser_name%"

if "%mode%"=="audio" (
    yt-dlp.exe -x --audio-format mp3 -P "%targetfolder%" --download-archive "%archive_file%" %cookie_arg% %input% --js-runtimes node
) else (
    yt-dlp.exe -f bestvideo+bestaudio --merge-output-format mp4 -o "%targetfolder%\%%(title)s.%%(ext)s" --download-archive "%archive_file%" %cookie_arg% %input% --js-runtimes node
)

echo.
echo Download Complete!
pause
goto inputloop

REM --- Functions ---

:check_yt_dlp_startup
cls
echo Checking yt-dlp.exe...
if not exist "%basefolder%\yt-dlp.exe" (
    echo yt-dlp.exe missing. Downloading latest release...
    powershell -Command "Invoke-WebRequest -Uri 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe' -OutFile '%basefolder%\yt-dlp.exe' -UseBasicParsing"
    if %errorlevel%==0 (
        echo yt-dlp.exe downloaded successfully!
    ) else (
        echo Failed to download yt-dlp.exe. Check internet connection.
        pause
    )
) else (
    echo yt-dlp.exe is present.
)
goto :eof

:update_yt_dlp
cls
echo Updating yt-dlp.exe...
powershell -Command "Invoke-WebRequest -Uri 'https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe' -OutFile '%basefolder%\yt-dlp.exe' -UseBasicParsing"
if %errorlevel%==0 (
    echo yt-dlp.exe updated successfully!
) else (
    echo Failed to update yt-dlp.exe. Check internet connection.
)
pause
goto :eof

:check_ffmpeg
cls
echo Checking FFmpeg tools...

if exist "%basefolder%\ffmpeg.exe" if exist "%basefolder%\ffplay.exe" if exist "%basefolder%\ffprobe.exe" (
    echo All FFmpeg tools are present.
    pause
    goto :eof
)

REM --- Check 7za.exe ---
set "sevenzip=%basefolder%\7za.exe"
if not exist "%sevenzip%" (
    echo 7za.exe missing. Downloading standalone 7-Zip CLI...
    powershell -Command "Invoke-WebRequest -Uri 'https://www.7-zip.org/a/7za920.zip' -OutFile '%basefolder%\7za.zip' -UseBasicParsing"
    powershell -Command "Expand-Archive -Path '%basefolder%\7za.zip' -DestinationPath '%basefolder%'"
    copy /Y "%basefolder%\7za920\7za.exe" "%sevenzip%"
    rd /s /q "%basefolder%\7za920"
    del /q "%basefolder%\7za.zip"
)

REM --- Download FFmpeg ---
echo One or more FFmpeg tools are missing. Downloading latest build...
set "ffmpeg_url=https://www.gyan.dev/ffmpeg/builds/ffmpeg-git-essentials.7z"
set "ffmpeg_archive=%basefolder%\ffmpeg.7z"
set "ffmpeg_temp=%basefolder%\ffmpeg_temp"

powershell -Command "Invoke-WebRequest -Uri '%ffmpeg_url%' -OutFile '%ffmpeg_archive%' -UseBasicParsing"
if %errorlevel% neq 0 (
    echo Failed to download FFmpeg. Check your internet connection.
    pause
    goto :eof
)

echo Extracting FFmpeg...
mkdir "%ffmpeg_temp%"
"%sevenzip%" x "%ffmpeg_archive%" -o"%ffmpeg_temp%" -y >nul

REM Move the executables to base folder
for %%f in (ffmpeg.exe ffplay.exe ffprobe.exe) do (
    for /R "%ffmpeg_temp%" %%x in (%%f) do (
        copy /Y "%%x" "%basefolder%\"
    )
)

REM Clean up
rd /s /q "%ffmpeg_temp%"
del /q "%ffmpeg_archive%"

echo FFmpeg tools are ready!
pause
goto :eof

REM --- Python + Script Install ---
:check_python_and_script
cls
echo Checking Python installation...

python --version >nul 2>&1
if %errorlevel%==0 (
    echo Python detected, skipping installation.
) else (
    echo Python not found. Downloading and installing...
    set "py_url=https://www.python.org/ftp/python/3.12.2/python-3.12.2-amd64.exe"
    set "py_installer=%basefolder%\python_installer.exe"

    powershell -Command "Invoke-WebRequest -Uri '%py_url%' -OutFile '%py_installer%' -UseBasicParsing"
    "%py_installer%" /quiet InstallAllUsers=1 PrependPath=1 Include_test=0
    del "%py_installer%"
    echo Python installed.
)

REM --- Upgrade pip and install yt-dlp-ejs (always ensures latest) ---
echo Installing/Updating required Python script...
python -m pip install --upgrade pip
python -m pip install -U yt-dlp-ejs

echo Python and required scripts ready!
pause
goto :eof

REM --- Node.js Installer ---
:check_node
cls
echo Checking Node.js installation...

node --version >nul 2>&1
if %errorlevel%==0 (
    echo Node.js detected.
    goto :eof
)

echo Node.js not found. Downloading and installing...
set "node_url=https://nodejs.org/dist/v20.9.0/node-v20.9.0-x64.msi"
set "node_installer=%basefolder%\node_installer.msi"

powershell -Command "Invoke-WebRequest -Uri '%node_url%' -OutFile '%node_installer%' -UseBasicParsing"
msiexec /i "%node_installer%" /quiet /qn /norestart
del "%node_installer%"

echo Node.js installed.
pause
goto :eof

:update_script
cls
echo Updating batch script from GitHub...

set "script_url=https://raw.githubusercontent.com/BluPenDragon/YT-DLP-bat-script/main/YT-DLP Downloader.bat"
set "temp_file=%basefolder%\yt-dlp-script-new.bat"

powershell -Command "Invoke-WebRequest -Uri '%script_url%' -OutFile '%temp_file%' -UseBasicParsing"

if exist "%temp_file%" (
    echo Update downloaded.
    echo Backing up current script as yt-dlp-script-old.bat
    copy /Y "%~f0" "%basefolder%\yt-dlp-script-old.bat"
    move /Y "%temp_file%" "%~f0"
    echo Update applied! Please restart the script.
) else (
    echo Failed to download update. Check internet connection.
)

pause
goto :eof

REM --- Python/Node Menu ---
:python_node_menu
cls
echo Environment Options:
echo 1. Update Python + yt-dlp-ejs
echo 2. Update Node.js
echo 3. Back
set /p pchoice="> "

if "%pchoice%"=="1" call :check_python_and_script
if "%pchoice%"=="2" call :check_node
goto :eof

:end
echo Goodbye!
pause