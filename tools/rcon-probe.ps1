# Minimal Source RCON probe used for acceptance checks inside the test container.
# PowerShell 5.1 compatible; no external dependencies.
param(
    [string]$Server = '127.0.0.1',
    [int]$Port = 27020,
    [Parameter(Mandatory = $true)][string]$Password,
    [string[]]$Commands = @('ServerHealth')
)

$ErrorActionPreference = 'Stop'

function New-Packet {
    param([int]$Id, [int]$Type, [string]$Body)
    $bodyBytes = [System.Text.Encoding]::UTF8.GetBytes($Body)
    $size = 4 + 4 + $bodyBytes.Length + 2
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([int]$size)
    $bw.Write([int]$Id)
    $bw.Write([int]$Type)
    $bw.Write($bodyBytes)
    $bw.Write([byte]0)
    $bw.Write([byte]0)
    $bw.Flush()
    return $ms.ToArray()
}

function Read-Packet {
    param([System.IO.Stream]$Stream)
    $header = New-Object byte[] 4
    $read = 0
    while ($read -lt 4) {
        $n = $Stream.Read($header, $read, 4 - $read)
        if ($n -le 0) { throw 'connection closed while reading header' }
        $read += $n
    }
    $size = [BitConverter]::ToInt32($header, 0)
    if ($size -lt 10 -or $size -gt 4096) { throw "invalid frame size $size" }
    $payload = New-Object byte[] $size
    $read = 0
    while ($read -lt $size) {
        $n = $Stream.Read($payload, $read, $size - $read)
        if ($n -le 0) { throw 'connection closed while reading payload' }
        $read += $n
    }
    $id = [BitConverter]::ToInt32($payload, 0)
    $type = [BitConverter]::ToInt32($payload, 4)
    $bodyLen = $size - 10
    $body = if ($bodyLen -gt 0) {
        [System.Text.Encoding]::UTF8.GetString($payload, 8, $bodyLen)
    } else { '' }
    return [pscustomobject]@{ Id = $id; Type = $type; Body = $body }
}

$client = New-Object System.Net.Sockets.TcpClient
$client.Connect($Server, $Port)
$client.ReceiveTimeout = 15000
$stream = $client.GetStream()

# Authenticate.
$auth = New-Packet -Id 1 -Type 3 -Body $Password
$stream.Write($auth, 0, $auth.Length)
$stream.Flush()

$authReply = Read-Packet -Stream $stream
if ($authReply.Id -eq -1) {
    Write-Output 'AUTH FAILED'
    $client.Close()
    exit 2
}
# Drain the trailing empty RESPONSE_VALUE frame that precedes/follows the auth reply.
if ($authReply.Type -eq 0) {
    [void](Read-Packet -Stream $stream)
}
Write-Output ("AUTH OK (id={0} type={1})" -f $authReply.Id, $authReply.Type)

$requestId = 100
foreach ($command in $Commands) {
    $requestId++
    $packet = New-Packet -Id $requestId -Type 2 -Body $command
    $stream.Write($packet, 0, $packet.Length)
    $stream.Flush()

    $output = New-Object System.Text.StringBuilder
    $frames = 0
    while ($true) {
        $response = Read-Packet -Stream $stream
        $frames++
        if ($response.Body.Length -eq 0) { break }
        [void]$output.Append($response.Body)
        if ($frames -gt 512) { throw 'response did not terminate' }
    }

    Write-Output ("===== {0} =====" -f $command)
    Write-Output ($output.ToString().TrimEnd())
}

$stream.Close()
$client.Close()
