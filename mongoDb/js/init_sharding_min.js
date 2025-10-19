print("Init sharding...");
// config DB
db = db.getSiblingDB("config");
db.settings.updateOne({_id:"chunksize"}, {$set:{value:1}}, {upsert:true}); // 1 MB chunks

sh.addShard("sh1RS/localhost:28101,localhost:28102");
sh.addShard("sh2RS/localhost:28201,localhost:28202");
sh.addShard("sh3RS/localhost:28301,localhost:28302");

sh.enableSharding("catchem");

// app DB
db = db.getSiblingDB("catchem");
db.treasures.createIndex({location:"2dsphere"});
db.treasures.createIndex({"country.code":1, geoCell:1});
sh.shardCollection("catchem.treasures", {"country.code":1, geoCell:1, _id:1});

print("Sharding configured. Status:");
printjson(sh.status());
