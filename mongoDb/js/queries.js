// file: mongoDb/js/queries.js
const app = db.getSiblingDB("catchem");

print("\n== Count ==");
printjson({ n: app.treasures.countDocuments() });

print("\n== Sample ==");
printjson(
  app.treasures
    .find({}, { _id: 1, "country.code": 1, geoCell: 1 })
    .limit(5)
    .toArray()
);

print("\n== Targeted by shard key (US, 35_-86) ==");
printjson(
  app.treasures
    .find({ "country.code": "US", geoCell: "35_-86" })
    .limit(5)
    .toArray()
);

print("\n== Nearby (2dsphere, 5km) ==");
printjson(
  app.treasures
    .find({
      location: {
        $near: {
          $geometry: { type: "Point", coordinates: [-85.26, 35.28] },
          $maxDistance: 5000
        }
      }
    })
    .limit(3)
    .toArray()
);

print("\n== Aggregate by country ==");
printjson(
  app.treasures
    .aggregate([
      { $group: { _id: "$country.code", n: { $sum: 1 } } },
      { $sort: { n: -1 } }
    ])
    .toArray()
);
