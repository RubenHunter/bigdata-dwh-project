# Analyse - lendert-ruben

## ERD (stermodel)

![ERD](./images/ERD.jpg)

## Analyse – lendert (S1)

**S1-dimensies:**

- DimDate
- DimSeason
- DimRain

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