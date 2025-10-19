param(
  [string]$MongoBin = "C:\Program Files\MongoDB\Server\8.2\bin",
  [string]$Base = ".\mongo-min"
)

$ErrorActionPreference = "Stop"

function Test-Port([int]$Port){
  try{ (Test-NetConnection 127.0.0.1 -Port $Port -WarningAction SilentlyContinue).TcpTestSucceeded }catch{ $false }
}

New-Item -Force -ItemType Directory -Path $Base | Out-Null
New-Item -Force -ItemType Directory -Path "$Base\data" | Out-Null
New-Item -Force -ItemType Directory -Path "$Base\logs" | Out-Null

$nodes = @(
  @{ name="cfg1"; port=28001; role="--configsvr"; rs="cfgRS" },
  @{ name="cfg2"; port=28002; role="--configsvr"; rs="cfgRS" },
  @{ name="cfg3"; port=28003; role="--configsvr"; rs="cfgRS" },
  @{ name="s1n1"; port=28101; role="--shardsvr"; rs="sh1RS" },
  @{ name="s1n2"; port=28102; role="--shardsvr"; rs="sh1RS" },
  @{ name="s2n1"; port=28201; role="--shardsvr"; rs="sh2RS" },
  @{ name="s2n2"; port=28202; role="--shardsvr"; rs="sh2RS" },
  @{ name="s3n1"; port=28301; role="--shardsvr"; rs="sh3RS" },
  @{ name="s3n2"; port=28302; role="--shardsvr"; rs="sh3RS" }
)

# Start mongod nodes if not already listening
foreach ($n in $nodes) {
  $dbp = "$Base\data\$($n.name)"
  $log = "$Base\logs\$($n.name).log"
  New-Item -Force -ItemType Directory -Path $dbp | Out-Null
  if (-not (Test-Port $n.port)) {
    Start-Process -FilePath (Join-Path $MongoBin "mongod.exe") `
      -ArgumentList @("--port",$n.port,"--bind_ip","127.0.0.1",$n.role,"--replSet",$n.rs,"--dbpath",$dbp,"--logpath",$log,"--logappend") `
      -WindowStyle Minimized | Out-Null
  }
}

Start-Sleep -Seconds 8

# Idempotent RS initiation helper
function Ensure-RsInitiated([int]$Port, [string]$RsId, [string]$MembersJson) {
  $mongosh = Join-Path $MongoBin "mongosh.exe"
  $js = "let st; try{ st=rs.status() }catch(e){ st={ok:0} } if(!st || !st.ok){ rs.initiate({_id:'$RsId',$MembersJson}) }"
  & $mongosh @('--port',"$Port",'--quiet','--eval', $js) | Out-Null
}

# Wait for PRIMARY on RS
function Wait-RsPrimary([int]$Port, [string]$Name, [int]$TimeoutSec = 45) {
  $mongosh = Join-Path $MongoBin "mongosh.exe"
  $deadline = (Get-Date).AddSeconds($TimeoutSec)
  while ((Get-Date) -lt $deadline) {
    $out = & $mongosh @('--port',"$Port",'--quiet','--eval',"var h=(db.hello?db.hello():db.isMaster()); print((h.isWritablePrimary||h.ismaster)?1:0)")
    if ($LASTEXITCODE -eq 0 -and "$out".Trim() -eq "1") { return }
    Start-Sleep -Seconds 1
  }
  throw "No PRIMARY elected on $Name \($Port\) after $TimeoutSec s"
}

# Initiate replica sets safely
Ensure-RsInitiated -Port 28001 -RsId 'cfgRS' -MembersJson "configsvr:true,members:[{_id:0,host:'localhost:28001'},{_id:1,host:'localhost:28002'},{_id:2,host:'localhost:28003'}]"
Ensure-RsInitiated -Port 28101 -RsId 'sh1RS' -MembersJson "members:[{_id:0,host:'localhost:28101'},{_id:1,host:'localhost:28102'}]"
Ensure-RsInitiated -Port 28201 -RsId 'sh2RS' -MembersJson "members:[{_id:0,host:'localhost:28201'},{_id:1,host:'localhost:28202'}]"
Ensure-RsInitiated -Port 28301 -RsId 'sh3RS' -MembersJson "members:[{_id:0,host:'localhost:28301'},{_id:1,host:'localhost:28302'}]"

# Ensure primaries before router
Wait-RsPrimary -Port 28001 -Name 'cfgRS' -TimeoutSec 60
# Optional, steadier imports:
Wait-RsPrimary -Port 28101 -Name 'sh1RS' -TimeoutSec 60
Wait-RsPrimary -Port 28201 -Name 'sh2RS' -TimeoutSec 60
Wait-RsPrimary -Port 28301 -Name 'sh3RS' -TimeoutSec 60

# Start fresh mongos with explicit args and log
Get-Process mongos -ErrorAction SilentlyContinue | Stop-Process -Force
$mongosLog = "$Base\logs\mongos.log"
Remove-Item -Force $mongosLog -ErrorAction SilentlyContinue

Start-Process -FilePath (Join-Path $MongoBin "mongos.exe") `
  -ArgumentList @(
    "--configdb","cfgRS/localhost:28001,localhost:28002,localhost:28003",
    "--port","28017","--bind_ip","127.0.0.1",
    "--logpath",$mongosLog,"--logappend"
  ) -WindowStyle Minimized | Out-Null

# Wait for mongos to bind, otherwise show last log lines and fail
$tries = 0
while ($tries -lt 30 -and -not (Test-Port 28017)) { Start-Sleep -Seconds 1; $tries++ }
if (-not (Test-Port 28017)) {
  if (Test-Path $mongosLog) { Get-Content $mongosLog -Tail 200 | Write-Host }
  throw "mongos not listening on 28017"
}

Write-Host "Cluster ready on mongos: 28017"