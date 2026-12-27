#pragma once
// Nomes dos executáveis do projeto. O Gerenciador de Tarefas mostra a
// descrição e o ícone de cada um (recursos gerados por tools\recursos.ps1 no build.cmd).
// Os nomes antigos (Shell.exe, Arquivos.exe, WacOS...) só aparecem onde é preciso reconhecer processos velhos.
#define EXE_SHELL        L"TejOSShell.exe"            // antes Shell.exe / WacOSShell.exe
#define EXE_FINDER       L"TejOSFinder.exe"           // antes Arquivos.exe
#define EXE_SETTINGS     L"TejOSSettings.exe"         // antes Ajustes.exe
#define EXE_MONITOR      L"TejOSActivityMonitor.exe"  // antes MonitorAtividade.exe
#define EXE_TERMINAL     L"TejOSTerminal.exe"         // antes Terminal.exe
#define EXE_CALCULATOR   L"TejOSCalculator.exe"       // antes Calculadora.exe
#define EXE_NOTES        L"TejOSNotes.exe"            // antes Notas.exe
#define EXE_SCREENSHOT   L"TejOSScreenshot.exe"       // Captura de Tela (Win+Shift+3/4/5)
#define EXE_PREVIEW      L"TejOSPreview.exe"          // Pré-Visualização (imagens e PDF)
#define EXE_REMINDERS    L"TejOSReminders.exe"        // Lembretes
#define EXE_CALENDAR     L"TejOSCalendar.exe"         // Calendário
#define EXE_TEXTEDIT     L"TejOSTextEdit.exe"         // TextEdit
#define EXE_CLOCK        L"TejOSClock.exe"            // Relógio
#define EXE_WEATHER      L"TejOSWeather.exe"          // Clima
#define EXE_CONTACTS     L"TejOSContacts.exe"         // Contatos
#define EXE_PHOTOS       L"TejOSPhotos.exe"           // Fotos
#define EXE_TIMEMACHINE  L"TejOSTimeMachine.exe"      // Time Machine
#define EXE_MUSIC        L"TejOSMusic.exe"            // Música
#define EXE_QUICKTIME    L"TejOSQuickTime.exe"        // QuickTime Player
#define EXE_FORCEQUIT    L"TejOSForceQuit.exe"        // Forçar Encerrar Aplicativos (Ctrl+Alt+Esc)
#define EXE_TITLEBARS    L"TejOSTitleBars.exe"         // só as barras de título do Mac, sem o Shell (src\titulos)
#define DLL_WINDOW       L"TejOSWindow.dll"          // antes MacJanela.dll / WacOSWindow.dll
#define DLL_WINDOW32     L"TejOSWindow32.dll"         // antes MacJanela32.dll / WacOSWindow32.dll
#define DLL_GANCHO       L"TejOSGancho.dll"           // a carregadora fixa do gancho (src\janelas\gancho.cpp)
#define DLL_GANCHO32     L"TejOSGancho32.dll"
// (WacOSWindow32Host.exe saiu no build-12: o hospedeiro de 32 bits agora é o rundll32 do Windows)
