# Требуется PowerShell 5.1. Минимальный Source RCON клиент: один запрос, полный ответ.
param(
    [Parameter(Mandatory = $true)][string]$Command,
    [string]$HostName = '127.0.0.1',
    [int]$Port = 27020,
    [string]$Password = $env:SCUM_RCON_PASSWORD,
    [int]$TimeoutMs = 8000
)

$ErrorActionPreference = 'Stop'

function Send-Packet {
    param($Stream, [int]$Id, [int]$Type, [string]$Body)
    $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($Body)
    $length = 4 + 4 + $bodyBytes.Length + 2
    $buffer = New-Object byte[] (4 + $length)
    $i = 0
    [Array]::Copy([BitConverter]::GetBytes([int]$length), 0, $buffer, $i, 4); $i += 4
    [Array]::Copy([BitConverter]::GetBytes([int]$Id), 0, $buffer, $i, 4); $i += 4
    [Array]::Copy([BitConverter]::GetBytes([int]$Type), 0, $buffer, $i, 4); $i += 4
    [Array]::Copy($bodyBytes, 0, $buffer, $i, $bodyBytes.Length); $i += $bodyBytes.Length
    $buffer[$i] = 0; $buffer[$i + 1] = 0
    $Stream.Write($buffer, 0, $buffer.Length)
    $Stream.Flush()
}

function Read-Packet {
    param($Stream, [int]$TimeoutMs)
    $stream = $Stream
    $sizeBuf = New-Object byte[] 4
    $read = 0
    while ($read -lt 4) {
        $n = $stream.Read($sizeBuf, $read, 4 - $read)
        if ($n -le 0) { throw 'connection closed while reading the packet size' }
        $read += $n
    }
    $size = [BitConverter]::ToInt32($sizeBuf, 0)
    if ($size -lt 10 -or $size -gt [int]1MB) { throw "implausible packet size $size" }
    $payload = New-Object byte[] $size
    $read = 0
    while ($read -lt $size) {
        $n = $stream.Read($payload, $read, $size - $read)
        if ($n -le 0) { throw 'connection closed while reading the packet body' }
        $read += $n
    }
    [pscustomobject]@{
        Id   = [BitConverter]::ToInt32($payload, 0)
        Type = [BitConverter]::ToInt32($payload, 4)
        Body = [System.Text.Encoding]::UTF8.GetString($payload, 8, $size - 10)
    }
}

if ([string]::IsNullOrEmpty($Password)) { throw 'password is empty: pass -Password or set SCUM_RCON_PASSWORD' }

$client = New-Object System.Net.Sockets.TcpClient
try {
    $async = $client.BeginConnect($HostName, $Port, $null, $null)
    if (-not $async.AsyncWaitHandle.WaitOne($TimeoutMs)) { throw "connect to ${HostName}:${Port} timed out" }
    $client.EndConnect($async)
    $stream = $client.GetStream()
    $stream.ReadTimeout = $TimeoutMs
    $stream.WriteTimeout = $TimeoutMs

    # Authenticate (SERVERDATA_AUTH = 3). The server answers with an empty
    # RESPONSE_VALUE and a SERVERDATA_AUTH_RESPONSE carrying the same id; id -1 means refuse.
    Send-Packet -Stream $stream -Id 1 -Type 3 -Body $Password
    $authOk = $false
    for ($i = 0; $i -lt 2; $i++) {
        $p = Read-Packet -Stream $stream -TimeoutMs $TimeoutMs
        if ($p.Type -eq 2) { $authOk = ($p.Id -eq 1); break }
    }
    if (-not $authOk) { throw 'authentication failed (wrong password or refused connection)' }

    # ExecCommand (SERVERDATA_EXECCOMMAND = 2). The reply is one or more
    # RESPONSE_VALUE packets terminated by an empty one.
    Send-Packet -Stream $stream -Id 2 -Type 2 -Body $Command
    $sb = New-Object System.Text.StringBuilder
    while ($true) {
        $p = Read-Packet -Stream $stream -TimeoutMs $TimeoutMs
        if ($p.Id -ne 2) { continue }
        if ($p.Body.Length -eq 0) { break }
        [void]$sb.Append($p.Body)
    }
    $sb.ToString()
}
finally {
    $client.Close()
}
