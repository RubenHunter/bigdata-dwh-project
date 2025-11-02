# DP - MongoDB

Prerequisites
- Install MongoDB Server 8\.2 at `C:\Program Files\MongoDB\Server\8.2\bin`
- Install MongoDB Database Tools 100 at `C:\Program Files\MongoDB\Tools\100\bin`
- Docker postgres and jupiterserver running (for Spark export)
- Run all commands from the project root (PyCharm built\-in terminal is fine).
- Ensure ports are free: 28001\-28003, 28101\-28102, 28201\-28202, 28301\-28302, 28017\.

Architecture
- Shards: 3 replica sets
  - `sh1RS`: 28101, 28102
  - `sh2RS`: 28201, 28202
  - `sh3RS`: 28301, 28302
- Config RS `cfgRS`: 28001, 28002, 28003
- Router `mongos`: 28017

Shard key and indexes
- Shard key: `{"country.code": 1, "geoCell": 1, "_id": 1}`
  - `country.code` routes by country.
  - `geoCell` \= `floor(lat)_floor(lon)` narrows to a tile near the point.
  - `_id` ensures unique ordering, balanced chunk splitting, and avoids jumbo chunks.
- Indexes:
  - `{location: "2dsphere"}`
  - `{"country.code": 1, "geoCell": 1}`

### Step 1 \- Export NDJSON with Spark
- Open `S2_MongoDB_export.ipynb` and run all cells.
- Verify output exists at `mongo-min\export\treasures.json`. (make sure to press 'reload from disk')

### Step 2 \- Start cluster, init sharding, import, and run demos
Paste this one\-liner in the terminal (project root):

```powershell
$bin='C:\Program Files\MongoDB\Server\8.2\bin'; $tools='C:\Program Files\MongoDB\Tools\100\bin'; powershell -ExecutionPolicy Bypass -File 'mongoDb\start_all.ps1' -MongoBin $bin -ToolsBin $tools
```

# Run Queries
```powershell
& 'C:\Program Files\MongoDB\Server\8.2\bin\mongosh.exe' --port 28017 '.\mongoDb\js\queries.js'
```
- bewijs shard distribution
```powershell
& 'C:\Program Files\MongoDB\Server\8.2\bin\mongosh.exe' --port 28017 '.\mongoDb\js\shardkey_distribution.js'
```

# Troubleshooting
### Check router
Test-NetConnection 127.0.0.1 -Port 28017

### Tail mongos log
Get-Content '.\mongo-min\logs\mongos.log' -Tail 120

### Stop all and wipe working dir
Get-Process mongos,mongod -ErrorAction SilentlyContinue | Stop-Process -Force
Remove-Item -Recurse -Force '.\mongo-min'
- troubleshoot script (customizable)
```powershell
& 'C:\Program Files\MongoDB\Server\8.2\bin\mongosh.exe' --port 28017 '.\mongoDb\js\troubleshoot.js'
```

## Why this shard key works
- Selectivity and routing: Most reads include a country and often a rough area; `country.code`+`geoCell` lets `mongos` route directly to a single shard for those queries.
- Even distribution: Many countries and many cells produce high cardinality, distributing inserts and splits.
- Write safety: `_id` completes the key to avoid jumbo chunks and ensures unique ordering.
- Geo compatibility: `$near` uses the `2dsphere` index. If the query skips the shard key, `mongos` broadcasts, which is acceptable for small datasets and demo purposes. For targeted geo reads, add `country.code` and the matching `geoCell`.

All scripts used
- `mongoDb\setup_cluster_28.ps1` \- start 3 shard RS \+ config RS \+ `mongos`.
- `mongoDb\mongo_import.ps1` \- init sharding, `mongoimport` from `mongo-min\export\treasures.json`, run demo queries.
- `mongoDb\js\init_sharding_min.js` \- add shards, create indexes, shard the collection.
- `mongoDb\js\demo_queries_min.js` \- sample queries and targeted `explain`.


