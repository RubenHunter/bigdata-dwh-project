param(
  [string]$MongoBin = "C:\Program Files\MongoDB\Server\8.2\bin",
  [string]$Base = ".\mongo-min"
)

$ErrorActionPreference = "Stop"
$Mongosh = "$MongoBin\mongosh.exe"
$MongoImport = "$MongoBin\mongoimport.exe"
$JSON = Join-Path $Base "export\treasures.json"

if (-not (Test-Path $JSON)) { throw "JSON not found: $JSON" }

# Initialize sharding (small chunks, add shards, enable sharding)
& $Mongosh --port 28017 ".\js\init_sharding_min.js"

# Import data through mongos
& $MongoImport --uri "mongodb://localhost:28017/catchem" --collection "treasures" --file $JSON

# Run demo queries
& $Mongosh --port 28017 ".\js\demo_queries_min.js"

Write-Host "Import and validation done."