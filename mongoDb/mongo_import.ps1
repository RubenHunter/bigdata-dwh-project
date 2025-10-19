param(
  [string]$MongoBin = "C:\Program Files\MongoDB\Server\8.2\bin",
  [string]$ToolsBin = "C:\Program Files\MongoDB\Tools\100\bin",
  [string]$Base = ".\mongo-min"
)

$ErrorActionPreference = "Stop"
$Mongosh = Join-Path $MongoBin "mongosh.exe"
$MongoImport = Join-Path $ToolsBin "mongoimport.exe"
$JSON = Join-Path $Base "export\treasures.json"
$InitJs = Join-Path (Get-Location) "mongoDb\js\init_sharding_min.js"
$DemoJs = Join-Path (Get-Location) "mongoDb\js\demo_queries_min.js"

if (-not (Test-Path $Mongosh))     { throw "mongosh.exe not found in $MongoBin" }
if (-not (Test-Path $MongoImport)) { throw "mongoimport.exe not found in $ToolsBin" }
if (-not (Test-Path $JSON))        { throw "JSON not found: $JSON" }
if (-not (Test-Path $InitJs))      { throw "init js not found: $InitJs" }
if (-not (Test-Path $DemoJs))      { throw "demo js not found: $DemoJs" }

# Wait for mongos
for ($i=0; $i -lt 20; $i++) {
  if ((Test-NetConnection 127.0.0.1 -Port 28017).TcpTestSucceeded) { break }
  Start-Sleep -Seconds 1
}
if (-not (Test-NetConnection 127.0.0.1 -Port 28017).TcpTestSucceeded) {
  throw "mongos not listening on 28017"
}

# Initialize sharding (idempotent)
& $Mongosh --port 28017 $InitJs

# Import data
& $MongoImport --uri "mongodb://localhost:28017/catchem" --collection "treasures" --file $JSON --numInsertionWorkers 4 --maintainInsertionOrder

# Demo queries
& $Mongosh --port 28017 $DemoJs

Write-Host "Import and validation done."