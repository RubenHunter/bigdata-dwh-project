# Analyse - lendert-ruben

## ERD (stermodel)

![ERD](images/ERD_V2.jpg)

## Analyse – lendert (S1)

**S1-dimensies:**

- DimDate
- DimSeason
- DimRain

## Analyse – Ruben (S2)

**S2-dimensies:**
- DimUser
- DimTreasureType

---

## Attribuut Mapping

### DimDate

| Column     | Source                                    | SCD Type |
|------------|-------------------------------------------|----------|
| DateSurKey | row_number() OVER (ORDER BY Date)         | 1        |
| DateKey    | Afgeleid: `date_format(Date, 'yyyyMMdd')` | 1        |
| Date       | Date                                      | 1        |
| Year       | year(Date)                                | 1        |
| Month      | month(Date)                               | 1        |
| Day        | dayofmonth(Date)                          | 1        |

---

### DimRain

| Column       | Source                            | SCD Type |
|--------------|-----------------------------------|----------|
| RainSurKey   | Surrogaatsleutel (Delta identity) | 1        |
| RainId       | 1, 2, 3                           | 1        |
| Category     | "Rain", "No Rain", "Unknown"      | 1        |
| WeatherCodes | "200-699", "others", "null"       | 1        |

---

### DimSeason

| Column       | Source                            | SCD Type |
|--------------|-----------------------------------|----------|
| SeasonSurKey | Surrogaatsleutel (Delta identity) | 1        |
| SeasonId     | 1-8                               | 1        |
| SeasonName   | Spring, summer, fall, winter      | 1        |
| Hemisphere   | Northern, Southern                | 1        |
| StartMonth   | Handmatig gedefinieerde mapping   | 1        |
| EndMonth     | Handmatig gedefinieerde mapping   | 1        |

---

### DimUser

| Column           | Source                               | SCD Type |
|------------------|--------------------------------------|----------|
| UserSurKey       | Surrogaatsleutel (Delta identity)    | 1        |
| userKey          | user_table.id                        | 1        |
| first_name       | user_table.first_name                | 1        |
| last_name        | user_table.last_name                 | 1        |
| mail             | user_table.mail                      | 1        |
| city             | FK tbl city.city_id                  | 1        |
| country          |                                      | 1        |
| experience_level | Aantal "found" logs geplaatst        | 1        |
| dedicator        | Beheert een Cache (treasure.ownerId) | 1        |
| scd_start        | SCD2 logic (job runtime)             | 2        |
| scd_end          | SCD2 logic (default/end date)        | 2        |
| current          | SCD2 logic (True/False)              | 2        |

---

### DimTreasureType

| Column             | Source                                                                                 | SCD Type |
|--------------------|----------------------------------------------------------------------------------------|----------|
| TreasureTypeSurKey | Surrogaatsleutel (Delta identity)                                                      | 1        |
| TreasureTypeKey    | treasure.id                                                                            | 1        |
| difficulty         | treasure.difficulty                                                                    | 1        |
| size               | aantal stages binnen treasure (SUM in treasure_stages where treasure_id = treasure.id) | 1        |
| terrain            | treasure.terrain                                                                       | 1        |

---



### FactTreasureFound

| Column       | Source                                                      | SCD Type |
|--------------|-------------------------------------------------------------|----------|
| DateSurKey   | FK → DimDate.DateSurKey                                     | 1        |
| RainSurKey   | FK → DimRain.RainSurKey                                     | 1        |
| SeasonSurKey | FK → DimSeason.SeasonSurKey                                 | 1        |
| Value        | Altijd waarde 1                                             | 1        |
| CreatedAt    | Huidig tijdstip                                             | 1        |
| md5          | Afgeleid: md5(concat(DateSurKey, RainSurKey, SeasonSurKey)) | 1        |

---