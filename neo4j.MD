### Uitlezen data DB
Voor alle data uit te lezen uit de databank en te importeren naar een csv bestand.
Moet je de notebook: 'S1_neo4j_export.ipynb' uitvoeren.

### CSV laden in neo4j
Verplaats (en hernoem) de uitgelezen bestanden uit de folder output en verplaats deze naar in de import file van je neo4j project.

#### Constraints
Eerst maken we constrainst aan voor de primairy keys.

`CREATE CONSTRAINT hunter_id IF NOT EXISTS FOR (h:Hunter) REQUIRE h.id IS UNIQUE;
CREATE CONSTRAINT treasure_id IF NOT EXISTS FOR (t:Treasure) REQUIRE t.id IS UNIQUE;
CREATE CONSTRAINT city_id IF NOT EXISTS FOR (c:City) REQUIRE c.id IS UNIQUE;`

#### Cities
Hier laden we het csv bestand van alle cities in en zetten we alle tabellen correct.
De 'CALL' zorgt ervoor dat de query in subquery's word vereeld en 'IN TRANSACTION' zodat deze in transacties gedaan worden.
Dit doen we omdat als we heel het csv bestand uitlezen dit te groot is voor neo4j om in 1 keer uit te voeren.

`
LOAD CSV WITH HEADERS FROM 'file:///cities.csv' AS row
CALL {
    WITH row
    MERGE (c:City {id: row.city_id})
    SET 
        c.name = row.city_name,
        c.latitude = toFloat(row.latitude),
        c.longitude = toFloat(row.longitude),
        c.postal_code = row.postal_code,
        c.country_code = row.country_code
} IN TRANSACTIONS;`

#### Users
Hier laden we het csv bestand van alle users(hunters) in en zetten we alle tabellen correct.
Er word ook een relatie aangemaakt ':LIVES IN'.
We gebruiken hier ook 'CALL' en 'IN TRANSACTIONS' voor het zelfde probleem.

`LOAD CSV WITH HEADERS FROM 'file:///users.csv' AS row
CALL {
    WITH row
    MERGE (h:Hunter {id: row.id})
    SET 
        h.first_name = row.first_name,
        h.last_name = row.last_name,
        h.mail = row.mail,
        h.number = row.number,
        h.street = row.street
    WITH h, row
    MATCH (c:City {id: row.city_city_id})
    MERGE (h)-[:LIVES_IN]->(c)
} IN TRANSACTIONS;`


#### treasures
Hier laden we het csv bestand van alle treasures in en zetten we alle tabellen correct.
De relatie ':LOCATED_IN' koppelt de treasures aan hun bijhorende city.
We gebruiken hier ook 'CALL' en 'IN TRANSACTIONS' voor het zelfde probleem.

`LOAD CSV WITH HEADERS FROM 'file:///treasures.csv' AS row
CALL {
    WITH row
    MERGE (t:Treasure {id: row.id})
    SET 
        t.difficulty = toInteger(row.difficulty),
        t.terrain = row.terrain
    WITH t, row
    MATCH (c:City {id: row.city_city_id})
    MERGE (t)-[:LOCATED_IN]->(c)
    WITH t, row
    OPTIONAL MATCH (h:Hunter {id: row.owner_id})
    MERGE (h)-[:OWNS]->(t)
} IN TRANSACTIONS;`

#### Found
Hier laden we het csv bestand waar in staat hoeveel minuten een bepaalde user of hunter heeft gedaan over 1 treasure en zetten we alle tabellen correct.
Ten slot word de laatste relate ':SEARCHED' hierin gemaakt, deze geeft weer welke hunter hoelang deed over het vinden van een treasure.
We gebruiken hier ook 'CALL' en 'IN TRANSACTIONS' voor het zelfde probleem.

`LOAD CSV WITH HEADERS FROM 'file:///found.csv' AS row
CALL {
    WITH row
    MATCH (h:Hunter {id: row.hunterId}), (t:Treasure {id: row.treasureId})
    MERGE (h)-[:SEARCHED {duration: toInteger(row.durationInMinutes)}]->(t)
} IN TRANSACTIONS;
`

### Queries

#### Fast hunt
Deze query zoekt alle “fast hunts” (hunts korter dan 30 minuten), telt per stad hoeveel er daarvan zijn en hoeveel unieke hunters daar wonen,
en toont vervolgens de top 10 steden met de meeste snelle hunts.
##### Query
`MATCH (h:Hunter)-[f:SEARCHED]->(t:Treasure)-[:LOCATED_IN]->(c:City)
WHERE f.duration < 30
WITH c, count(f) AS fastHunts, count(DISTINCT h) AS hunters
RETURN c.name AS city, fastHunts, hunters
ORDER BY fastHunts DESC
LIMIT 10;`

##### Uitkomst
![FAST HUNT](images/neo4j/fast_hunts.jpg)

#### Fellow Hunters
Deze query vergelijkt telkens twee hunters en telt hoeveel treasures ze allebei gezocht hebben, 
om zo de 10 meest op elkaar lijkende hunters te tonen op basis van gedeelde treasure hunts.
##### Query
`MATCH (h1:Hunter)
CALL {
    WITH h1
    MATCH (h1)-[:SEARCHED]->(t:Treasure)<-[:SEARCHED]-(h2:Hunter)
    WHERE id(h1) < id(h2)
    RETURN h2, count(t) AS sharedTreasures
} 
RETURN h1.first_name + ' ' + h1.last_name AS hunter1,
       h2.first_name + ' ' + h2.last_name AS hunter2,
       sharedTreasures
ORDER BY sharedTreasures DESC
LIMIT 10;
`

##### Uitkomst
![FELLOW HUNTER](images/neo4j/fellow_hunters.jpg)

#### Connected cities
Deze query bekijkt naar welke andere steden hunters reizen om treasures te zoeken,
telt per stadscombinatie hoeveel hunters die verbinding maken 
en toont de 10 sterkst verbonden stedenparen op basis van dat aantal.
##### Query
`MATCH (h:Hunter)-[:LIVES_IN]->(c1:City),
      (h)-[:SEARCHED]->(:Treasure)-[:LOCATED_IN]->(c2:City)
WHERE c1 <> c2
WITH c1, c2, count(DISTINCT h) AS connections
RETURN c1.name AS fromCity, c2.name AS toCity, connections
ORDER BY connections DESC
LIMIT 10;
`

##### Uitkomst
![CONNECTED CITIES](images/neo4j/connected_cities.jpg)


#### Shortest Path
Deze query zoekt het kortste pad in de graph tussen de hunters Tod Larson en Sarah Gerard, 
en geeft dat pad samen met het aantal relaties (stappen) dat hen met elkaar verbindt.
##### Query
`MATCH (start:Hunter), (end:Hunter)
WHERE start.first_name + ' ' + start.last_name = 'Tod Larson'
  AND end.first_name + ' ' + end.last_name = 'Sarah Gerard'
MATCH p = shortestPath((start)-[*]-(end))
RETURN p, length(p) AS numberOfNodes;
`

##### Uitkomst
![SHORTEST PATH](images/neo4j/shortest_path.jpg)


#### Treasure Recommendation
Deze query zoekt treasures die andere hunters hebben gevonden die ook dezelfde treasures als Sarah Gerard hebben gezocht, 
maar die Sarah zelf nog niet heeft gedaan, 
en toont de top 10 aanbevolen treasures op basis van hoeveel van die gelijkaardige hunters ze hebben gezocht.
##### Query
`MATCH 
  (sarah:Hunter {id:'008778be2ce04b96b31254584d038178'})-[:SEARCHED]->(t:Treasure)<-[:SEARCHED]-(other:Hunter)-[:SEARCHED]->(rec:Treasure)
WHERE sarah <> other AND NOT (sarah)-[:SEARCHED]->(rec)
RETURN rec.id AS recommendedTreasure, COUNT(DISTINCT other) AS score
ORDER BY score DESC
LIMIT 10;
`

##### Uitkomst
| recommendedTreasure                | score |
|------------------------------------|:-----:|
| "ede4577808584067ba4d97c052753d5b" |   2   |
| "16c0cc2c015b412fb765ecd24143380a" |   1   |
| "6a684ed90f924ddba47e1f4f8721b950" |   1   |
| "3bfd5d9666384c0fa7b4973f8e087f28" |   1   |
| "4e35f1cef60d44c08c48b9fc2c7315db" |   1   |
| "5703d3f1e52d444e930b5e7c1f34260c" |   1   |
| "3b85410a4f6a446b905c8a19df260933" |   1   |
| "9351cfb6af224462a11619764c516699" |   1   |
| "93e6e343bc9e448ebfab24e59191f398" |   1   |
| "043246135b004fbd968a0bf95d4c31d0" |   1   |

#### Treasure Recommendation 2
Deze query bepaalt welke treasures aan Sarah Gerard kunnen worden aanbevolen door te kijken naar andere hunters die dezelfde treasures als zij hebben gezocht, 
en toont de top 10 treasures die zij nog niet heeft gezocht, 
gesorteerd op hoeveel van die hunters ze wel hebben gedaan.
##### Query
`MATCH (sarah:Hunter {id:'008778be2ce04b96b31254584d038178'})-[:SEARCHED]->(t0:Treasure)
WITH sarah, max(t0.difficulty) AS sarahMaxDiff
MATCH (sarah)-[:SEARCHED]->(t:Treasure)<-[:SEARCHED]-(other:Hunter)-[s:SEARCHED]->(rec:Treasure)
WHERE NOT (sarah)-[:SEARCHED]->(rec)
  AND rec.difficulty >= sarahMaxDiff
  AND rec.difficulty <= sarahMaxDiff + 1
WITH rec, COUNT(DISTINCT other) AS score, avg(s.duration) AS avgDuration
RETURN rec.id AS recommendedTreasure, rec.difficulty AS difficulty, avgDuration, score
ORDER BY score DESC, avgDuration ASC
LIMIT 10;
`

##### Uitkomst
| recommendedTreasure              | difficulty | avgDuration | score |
|----------------------------------|:----------:|------------:|:-----:|
| 110cab28207e47b4b77d3e804fd19189 |     4      |         1.0 |   1   |
| 48d46cde8d5a4b3c9bfd246c32a1180a |     3      |         1.0 |   1   |
| 9b0d0b412a18445d8941219afe94f558 |     4      |        1.50 |   1   |
| c3abfee04df8408196e3863726cc39ae |     3      |        4.00 |   1   |
| ab44b1ab99e747d68a841d149896179e |     4      |        5.00 |   1   |
| ef5abd41cc62497eb95e8e026d449f65 |     4      |       11.00 |   1   |
| b9ba7ddc3644402aaf1be68180c4a1e3 |     3      |       17.00 |   1   |
| aab0235e291c4d4eaadc1c47f2839b71 |     4      |       22.00 |   1   |
| 4cc66e7ea1b04342a4af2e4d832d0981 |     3      |       25.00 |   1   |
| a09873f973924fa9be14323c351ff664 |     4      |       28.00 |   1   |
