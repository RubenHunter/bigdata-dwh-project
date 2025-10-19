param(
  [string]$MongoBin = "C:\Program Files\MongoDB\Server\8.2\bin",
  [string]$ToolsBin = "C:\Program Files\MongoDB\Tools\100\bin"
)

$ErrorActionPreference = "Stop"
powershell -ExecutionPolicy Bypass -File 'mongoDb\setup_cluster_28.ps1' -MongoBin $MongoBin
powershell -ExecutionPolicy Bypass -File 'mongoDb\mongo_import.ps1' -MongoBin $MongoBin -ToolsBin $ToolsBin
Write-Host "Cluster + import done."