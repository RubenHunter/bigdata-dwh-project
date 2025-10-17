# DP - MongoDB (minimal)
- Local only, no Atlas.
- Sharded cluster on 28xxx ports:
  - config RS: 28001, 28002, 28003
  - shard1 RS: 28101, 28102
  - shard2 RS: 28201, 28202
  - shard3 RS: 28301, 28302
  - mongos: 28017

Steps
1) Export nested JSON (SparkSQL):
   - `spark-submit --packages org.postgresql:postgresql:42.7.7 scripts/export_treasures_min.py`
   - Output: `mongo-min/export/treasures.json` (NDJSON)

2) Start cluster:
   - `powershell -ExecutionPolicy Bypass -File scripts/setup_cluster_28.ps1`

3) Initialize sharding, import, and demo queries:
   - `powershell -ExecutionPolicy Bypass -File scripts/mongo_import.ps1`

Shard key and chunks
- Key: `{ "country.code": 1, "geoCell": 1, "_id": 1 }`
- Rationale: location-driven queries route by country + coarse geo cell; `_id` ensures uniqueness and avoids jumbo chunks.
- Chunk size set to 1 MB for more, smaller chunks.

Validate (run in `mongosh --port 28017`)
- `sh.status()`
- `use catchem; db.treasures.getShardDistribution()`
- `use config; db.chunks.aggregate([{ $match: { ns: "catchem.treasures" } }, { $group: { _id: "$shard", chunks: { $sum: 1 } } }, { $sort: { chunks: -1 } }]).toArray()`
- Targeted explain: `use catchem; db.treasures.find({ "country.code": "FR", geoCell: "48_2" }).limit(1).explain("executionStats")`

Troubleshooting
- If elections aren’t done yet, wait 10–20s and retry.
- If Spark can’t find the Postgres driver, ensure the `--packages` flag is present.
