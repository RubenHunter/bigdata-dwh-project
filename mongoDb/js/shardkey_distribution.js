// javascript
// file: mongoDb/js/shardkey_distribution.js
const app = db.getSiblingDB('catchem');
const cfg = db.getSiblingDB('config');

function pct(v, tot) { return tot ? Math.round((v * 1000) / tot) / 10 : 0; }
function mb(b) { return Math.round((b || 0) / (1024 * 1024)); }

// 1) Per-shard docs/size from collStats
print('\n== Per-shard doc/size % (from collStats) ==');
const st = app.runCommand({ collStats: 'treasures', scale: 1, verbose: true });
if (st.ok && st.shards) {
  let totalDocs = 0, totalSize = 0;
  for (const [, s] of Object.entries(st.shards)) {
    totalDocs += s.count || 0;
    totalSize += s.size || 0;
  }
  const rows = Object.entries(st.shards).map(([sh, s]) => ({
    shard: sh,
    docs: s.count || 0,
    docsPct: pct(s.count || 0, totalDocs),
    sizeMB: mb(s.size),
    sizePct: pct(s.size || 0, totalSize)
  }));
  printjson(rows);
} else {
  print('collStats did not expose per-shard breakdown on mongos; falling back to chunk counts...');
}

// 2) Chunk % by shard (proxy)
print('\n== Chunk % by shard (proxy for distribution) ==');
const collMeta = cfg.collections.findOne({ _id: 'catchem.treasures' });
if (collMeta && collMeta.uuid) {
  const chunks = cfg.chunks.aggregate([
    { $match: { uuid: collMeta.uuid } },
    { $group: { _id: '$shard', chunks: { $sum: 1 } } },
    { $sort: { chunks: -1 } }
  ]).toArray();
  const totalChunks = chunks.reduce((a, c) => a + c.chunks, 0);
  printjson(chunks.map(c => ({
    shard: c._id,
    chunks: c.chunks,
    pct: pct(c.chunks, totalChunks)
  })));
} else {
  print('Unable to resolve collection UUID in config.collections.');
}

// 3) Built-in text summary
print('\n== getShardDistribution() (text summary) ==');
try {
  app.treasures.getShardDistribution(); // prints formatted text
  print('(above: built-in summary)');
} catch (e) {
  print('getShardDistribution() unavailable: ' + e.message);
}

// 4) Shards listing (no sh.getShards())
print('\n== Shards (from config.shards) ==');
const shardDocs = cfg.shards.find().toArray().map(s => ({ name: s._id, host: s.host }));
printjson(shardDocs);

// 5) Replica set membership (probe one node per RS + config RS)
print('\n== Replica set membership ==');
function rsStatus(host) {
  try {
    const conn = new Mongo(host);
    const st = conn.getDB('admin').runCommand({ replSetGetStatus: 1 });
    const members = (st.members || []).map(m => ({ host: m.name, state: m.stateStr }));
    return { set: st.set, members };
  } catch (e) {
    return { host, error: e.message };
  }
}
// Seed with first member from each shard RS and cfgRS primary port
const shardSeeds = shardDocs
  .map(s => s.host.includes('/') ? s.host.split('/')[1] : s.host)       // after rsName/
  .map(h => h.split(',')[0]);                                           // first host
const rsReports = shardSeeds.map(rsStatus);
const cfgReport = rsStatus('localhost:28001');
printjson(rsReports.concat([cfgReport]));

// 6) Summary
print(`\nSummary: shards=${shardDocs.length}; replicaSetReports=${rsReports.filter(r=>r.set && !r.error).length + (cfgReport.set && !cfgReport.error ? 1 : 0)}`);
