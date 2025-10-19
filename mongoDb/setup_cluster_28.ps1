param(
  [string]$MongoBin = "C:\Program Files\MongoDB\Server\8.2\bin",
  [string]$Base = ".\mongo-min"
)

$ErrorActionPreference = "Stop"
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

foreach ($n in $nodes) {
  $dbp = "$Base\data\$($n.name)"
  New-Item -Force -ItemType Directory -Path $dbp | Out-Null
  $log = "$Base\logs\$($n.name).log"
  Start-Process -FilePath "$MongoBin\mongod.exe" -ArgumentList @("--port",$n.port,"--bind_ip","127.0.0.1",$n.role,"--replSet",$n.rs,"--dbpath",$dbp,"--logpath",$log,"--logappend") -WindowStyle Minimized
}
Start-Sleep -Seconds 8

# Initiate replica sets
& "$MongoBin\mongosh.exe" --port 28001 --eval 'rs.initiate({_id:"cfgRS",configsvr:true,members:[{_id:0,host:"localhost:28001"},{_id:1,host:"localhost:28002"},{_id:2,host:"localhost:28003"}]})' | Out-Null
& "$MongoBin\mongosh.exe" --port 28101 --eval 'rs.initiate({_id:"sh1RS",members:[{_id:0,host:"localhost:28101"},{_id:1,host:"localhost:28102"}]})' | Out-Null
& "$MongoBin\mongosh.exe" --port 28201 --eval 'rs.initiate({_id:"sh2RS",members:[{_id:0,host:"localhost:28201"},{_id:1,host:"localhost:28202"}]})' | Out-Null
& "$MongoBin\mongosh.exe" --port 28301 --eval 'rs.initiate({_id:"sh3RS",members:[{_id:0,host:"localhost:28301"},{_id:1,host:"localhost:28302"}]})' | Out-Null
Start-Sleep -Seconds 10

# Start mongos
Start-Process -FilePath "$MongoBin\mongos.exe" -ArgumentList @("--configdb","cfgRS/localhost:28001,localhost:28002,localhost:28003","--port","28017","--logpath","$Base\logs\mongos.log","--logappend") -WindowStyle Minimized
Start-Sleep -Seconds 5

Write-Host "Cluster ready on mongos: 28017"