// JavaScript (mongosh)
const app = db.getSiblingDB('catchem');
const cfg = db.getSiblingDB('config');
const NS = 'catchem.treasures';

// 1) Show current chunk size setting (in MB)
print('\n== chunksize setting ==');
printjson(cfg.settings.findOne({ _id: 'chunksize' }));

// 2) Resolve collection UUID and count chunks per shard and total
print('\n== Chunks per shard and total ==');
const meta = cfg.collections.findOne({ _id: NS });
if (!meta || !meta.uuid) {
  print('No UUID found for', NS);
} else {
  const perShard = cfg.chunks.aggregate([
    { $match: { uuid: meta.uuid } },
    { $group: { _id: '$shard', chunks: { $sum: 1 } } },
    { $sort: { _id: 1 } }
  ]).toArray();
  const total = perShard.reduce((a, c) => a + c.chunks, 0);
  printjson({ perShard, total });
}

// 3) Balancer view for this collection (is it considered balanced?)
print('\n== balancerCollectionStatus ==');
try {
  printjson(sh.balancerCollectionStatus(NS));
} catch (e) {
  print('balancerCollectionStatus error:', e.message);
}

// 4) Sanity: total docs vs per-shard docs
print('\n== Doc counts (mongos + per-shard) ==');
const st = app.runCommand({ collStats: 'treasures', verbose: true });
const shardDocs = st.shards ? Object.values(st.shards).reduce((a, s) => a + (s.count || 0), 0) : null;
printjson({ count_mongos: app.treasures.estimatedDocumentCount(), sum_shard_docs: shardDocs });
