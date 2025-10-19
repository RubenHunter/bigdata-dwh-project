// Minimal sharding summary using UUID-based chunk lookup (MongoDB 6+)

const app = db.getSiblingDB("catchem");
const cfg = db.getSiblingDB("config");
const NS = "catchem.treasures";

function cell(lat, lon){ return `${Math.floor(lat)}_${Math.floor(lon)}`; }
function printHeader(s){ print("\n== " + s + " =="); }

function explainSummary(exp){
  const qp = exp.queryPlanner || {};
  const wp = qp.winningPlan || {};
  const top = wp.stage || (qp.winningPlan && qp.winningPlan.stage) || "n/a";
  const shards = (wp.shards || []).map(s => s.shardName);
  // try to surface the index used if present
  let indexName = "n/a";
  const shardPlan = (wp.shards && wp.shards[0] && wp.shards[0].winningPlan) || wp;
  function findIx(n){ if(!n) return; if(n.indexName){ indexName = n.indexName; return; } if(n.inputStage) findIx(n.inputStage); if(n.inputStages) n.inputStages.forEach(findIx); }
  findIx(shardPlan);
  return { topStage: top, shards, indexName };
}

printHeader("Balancer status");
print("enabled:", sh.getBalancerState(), "running:", sh.isBalancerRunning());

printHeader("Collection stats (sharding + UUID)");
const stats = app.runCommand({ collStats: "treasures" });
printjson({ sharded: stats.sharded, count: stats.count, uuid: stats.uuid });

printHeader("Chunk counts per shard (by UUID)");
const chunkCounts = cfg.chunks.aggregate([
  { $match: { uuid: stats.uuid } },
  { $group: { _id: "$shard", chunks: { $sum: 1 } } },
  { $sort: { chunks: -1 } }
]).toArray();
printjson(chunkCounts);

printHeader("Top 5 countries (sanity check)");
printjson(
  app.treasures.aggregate([
    { $group: { _id: "$country.code", n: { $sum: 1 } } },
    { $sort: { n: -1 } },
    { $limit: 5 }
  ]).toArray()
);

printHeader("Explain targeted (country + geoCell)");
const expTarget = app.treasures.find({ "country.code":"FR", geoCell:"48_2" }).limit(1).explain("executionStats");
printjson(explainSummary(expTarget));

printHeader("Explain scatter (no shard key)");
const expScatter = app.treasures.find({ "city.name": "Paris" }).limit(1).explain("executionStats");
printjson(explainSummary(expScatter));

// Optional: prove routed write, then clean up
const lat = 48.86, lon = 2.35;
const demoId = "demo:" + Date.now();
const demoDoc = {
  _id: demoId,
  difficulty: 1, terrain: 1,
  city: { id: 0, name: "DEMO", postal_code: null },
  country: { code: "FR", name: null },
  location: { type: "Point", coordinates: [lon, lat] },
  geoCell: cell(lat, lon),
  stages: []
};
printHeader("Insert demo doc");
printjson(app.treasures.insertOne(demoDoc));

printHeader("Explain fetch of demo doc (targeted)");
const expDemo = app.treasures.find({ "country.code":"FR", geoCell: demoDoc.geoCell, _id: demoId }).limit(1).explain("executionStats");
printjson(explainSummary(expDemo));

app.treasures.deleteOne({ _id: demoId });
printHeader("Cleanup done");
