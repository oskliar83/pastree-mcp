unit PasMcp.HookPipe;

{
  The channel between the grep hook (PasMcp.Hook) and the session's running
  server (PasMcp.Server): a named pipe per project directory.

  Why: the hook's note named the call that answers a search, and the agent
  made it in 27% of the notes (usage audit 2026-12-11); the rest repeated the
  grep or read the file. The hook cannot answer by itself - loading the index
  takes seconds on a real group - but the server of the session holds it
  loaded. So the hook asks the server, and the agent gets the answer in
  place of the grep's, with no decision to make.

  The pipe's name is the project's directory, hashed: the hook knows the
  session's directory, not the server's process. Several servers of one
  directory (sessions sharing a checkout) each listen on an instance of the
  same name, and any of them answers alike - they read the same files.

  One request per connection: a JSON object on one line from the hook, its
  `calls` an array of objects with `tool` and `arguments`, its `timeout_ms`
  how long the hook waits - the first call that answers without an error is
  the answer, the next one is tried after an error (`references` of an
  ambiguous name, then `find`). The server writes an object of `ok`, `call`
  (the index of the call that answered) and `text`, and closes its end; the
  hook reads until the pipe breaks. A request the server cannot start within
  its timeout - the load not done, a call ahead of it running long - is
  answered `ok: false` and the hook gives its note instead.

  Only the reading tools are served (cHookTools): anything that writes,
  builds or runs a process stays the agent's call. The pipe rejects remote
  clients, and its default security gives write access to the user and the
  administrators alone.
}

interface

uses
  System.SysUtils;

const
  // Tools a hook may ask for: they read the index and nothing else.
  cHookTools: array[0..6] of string = ('source', 'find', 'references',
    'callers', 'outline', 'definition', 'members');

// The pipe's name for a project directory - the one the server's project file
// is in, the one the hook finds from the session's directory.
function HookPipeName(const ADir: string): string;

// The hook's side: sends ARequest (one JSON object, no line break) to the
// server of ADir and reads its answer. False when no server listens there or
// none answered within ATimeoutMs - the hook gives its note then.
function AskHookServer(const ADir, ARequest: string; ATimeoutMs: Cardinal;
  out AResponse: string): Boolean;

type
  // The server's side: a request read from a connection, and how to answer
  // it - AnswerProc writes the response and closes the connection; call it
  // once, from any thread.
  THookAnswer = reference to procedure(const AResponse: string);
  THookRequest = reference to procedure(const ARequest: string;
    const AAnswer: THookAnswer);

// Listens on the pipe of ADir on a thread of its own for the life of the
// process; each request goes to AOnRequest on the thread that read it.
procedure StartHookListener(const ADir: string; const AOnRequest: THookRequest);

implementation

uses
  System.Classes,
  Winapi.Windows,
  PasMcp.Log;

const
  PIPE_REJECT_REMOTE_CLIENTS = $00000008;
  cMaxRequest = 64 * 1024;
  // Big enough that the server's write of an answer never waits on a hook
  // that has stopped reading.
  cOutBuffer = 1024 * 1024;

function HookPipeName(const ADir: string): string;
var
  LHash: UInt64;
  LKey: string;
begin
  // FNV-1a over the directory as Windows compares it: case and a trailing
  // separator do not make another project.
  LKey := AnsiUpperCase(ExcludeTrailingPathDelimiter(ExpandFileName(
    ADir.Replace('/', '\'))));
  LHash := 14695981039346656037;
  for var LC in LKey do
  begin
    LHash := LHash xor UInt64(Ord(LC));
    LHash := LHash * UInt64(1099511628211);
  end;
  Result := '\\.\pipe\pastree-mcp-hook-' + IntToHex(LHash, 16);
end;

function AskHookServer(const ADir, ARequest: string; ATimeoutMs: Cardinal;
  out AResponse: string): Boolean;
var
  LName: string;
  LPipe: THandle;
  LStart: UInt64;
  LBytes, LBuf: TBytes;
  LWritten, LAvail, LRead: DWORD;
  LGot: TBytesStream;

  function Elapsed: UInt64;
  begin
    Result := GetTickCount64 - LStart;
  end;

begin
  Result := False;
  AResponse := '';
  LStart := GetTickCount64;
  LName := HookPipeName(ADir);
  repeat
    LPipe := CreateFile(PChar(LName), GENERIC_READ or GENERIC_WRITE, 0, nil,
      OPEN_EXISTING, 0, 0);
    if LPipe <> INVALID_HANDLE_VALUE then
      Break;
    // No pipe: no server of this directory - at once, not after a wait.
    if GetLastError <> ERROR_PIPE_BUSY then
      Exit;
    WaitNamedPipe(PChar(LName), 100);
  until Elapsed >= ATimeoutMs;
  if LPipe = INVALID_HANDLE_VALUE then
    Exit;
  LGot := TBytesStream.Create;
  try
    LBytes := TEncoding.UTF8.GetBytes(ARequest + #10);
    if not WriteFile(LPipe, LBytes[0], Length(LBytes), LWritten, nil) then
      Exit;
    SetLength(LBuf, 65536);
    // Polled, not a blocking read: a read waits for the server however long
    // it takes, and the hook holds the agent's call up meanwhile.
    repeat
      if not PeekNamedPipe(LPipe, nil, 0, nil, @LAvail, nil) then
        // The server closed its end: the answer is all here.
        Break;
      if LAvail > 0 then
      begin
        if not ReadFile(LPipe, LBuf[0], Length(LBuf), LRead, nil) then
          Break;
        LGot.WriteBuffer(LBuf[0], LRead);
        Continue;
      end;
      if Elapsed >= ATimeoutMs then
        Exit;
      Sleep(10);
    until False;
    if LGot.Size = 0 then
      Exit;
    AResponse := TEncoding.UTF8.GetString(LGot.Bytes, 0, LGot.Size);
    Result := True;
  finally
    LGot.Free;
    CloseHandle(LPipe);
  end;
end;

// One connection: its request line read, handed on. The answer may come from
// another thread later (the server's executor), so the handle is the answer
// procedure's to close.
procedure Serve(APipe: THandle; const AOnRequest: THookRequest);
var
  LBuf: TBytes;
  LGot: TBytesStream;
  LRead: DWORD;
  LRequest: string;
  LNl: Integer;
begin
  LGot := TBytesStream.Create;
  try
    SetLength(LBuf, 4096);
    repeat
      if not ReadFile(APipe, LBuf[0], Length(LBuf), LRead, nil) or
         (LRead = 0) then
        Break;
      LGot.WriteBuffer(LBuf[0], LRead);
      LRequest := TEncoding.UTF8.GetString(LGot.Bytes, 0, LGot.Size);
      LNl := LRequest.IndexOf(#10);
      if LNl >= 0 then
      begin
        LRequest := LRequest.Substring(0, LNl);
        AOnRequest(LRequest,
          procedure(const AResponse: string)
          var
            LOut: TBytes;
            LWritten: DWORD;
          begin
            LOut := TEncoding.UTF8.GetBytes(AResponse);
            // A hook that gave up has closed its end: the write fails, and
            // that is all.
            if Length(LOut) > 0 then
              WriteFile(APipe, LOut[0], Length(LOut), LWritten, nil);
            // Closed, not disconnected: DisconnectNamedPipe drops what the
            // hook has not read yet.
            CloseHandle(APipe);
          end);
        Exit;
      end;
    until LGot.Size > cMaxRequest;
    CloseHandle(APipe);
  finally
    LGot.Free;
  end;
end;

// A procedure of its own, so each thread captures its own handle: an inline
// variable of the listener's loop is one capture for every iteration.
procedure StartServe(APipe: THandle; const AOnRequest: THookRequest);
begin
  TThread.CreateAnonymousThread(
    procedure
    begin
      try
        Serve(APipe, AOnRequest);
      except
        on E: Exception do
          Log('grep hook: %s: %s', [E.ClassName, E.Message]);
      end;
    end).Start;
end;

procedure StartHookListener(const ADir: string; const AOnRequest: THookRequest);
var
  LName: string;
begin
  LName := HookPipeName(ADir);
  TThread.CreateAnonymousThread(
    procedure
    var
      LPipe: THandle;
    begin
      Log('grep hook: answering on %s (%s)', [LName, ExcludeTrailingPathDelimiter(
        ADir)]);
      repeat
        LPipe := CreateNamedPipe(PChar(LName), PIPE_ACCESS_DUPLEX,
          PIPE_TYPE_BYTE or PIPE_READMODE_BYTE or PIPE_WAIT or
          PIPE_REJECT_REMOTE_CLIENTS, PIPE_UNLIMITED_INSTANCES, cOutBuffer,
          cMaxRequest, 0, nil);
        if LPipe = INVALID_HANDLE_VALUE then
        begin
          Log('grep hook: no pipe (%s) - the hook gives its notes alone',
            [SysErrorMessage(GetLastError)]);
          Exit;
        end;
        if not ConnectNamedPipe(LPipe, nil) and
           (GetLastError <> ERROR_PIPE_CONNECTED) then
        begin
          CloseHandle(LPipe);
          Continue;
        end;
        // Read on a thread of its own: a client that connects and sends
        // nothing must not hold the next one.
        StartServe(LPipe, AOnRequest);
      until False;
    end).Start;
end;

end.
